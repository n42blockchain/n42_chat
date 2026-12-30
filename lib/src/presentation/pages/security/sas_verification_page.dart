import '../../../core/services/chat_quality.dart';

import 'package:flutter/material.dart';
import 'package:matrix/encryption/utils/key_verification.dart' as kv;

import '../../../core/encryption/e2ee_manager.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/settings/settings_hub_widgets.dart';
import '../../../../l10n/app_localizations.dart';
import 'emoji_verification_widget.dart';
import '../../../core/utils/debug_log.dart';
import '../../../core/theme/app_dimensions.dart';

/// SAS 验证状态
enum SasVerificationStep {
  /// 等待对方接受
  waitingForAccept,

  /// 显示 emoji/数字，等待用户确认
  showingSas,

  /// 等待对方确认
  waitingForPartner,

  /// 验证成功
  verified,

  /// 验证失败/取消
  failed,
}

/// SAS 安全码验证页面
///
/// 支持两种验证方式：
/// 1. Emoji 对比 - 显示 7 个 emoji 符号
/// 2. 数字对比 - 显示 3 组数字（当 emoji 不可用时）
class SasVerificationPage extends StatefulWidget {
  final E2EEManager e2eeManager;

  /// 验证目标用户 ID
  final String userId;

  /// 验证目标设备 ID（为 null 时验证整个用户）
  final String? deviceId;

  /// 设备显示名称
  final String? deviceName;

  /// 已有的验证对象（用于处理传入的验证请求）
  final kv.KeyVerification? incomingVerification;

  const SasVerificationPage({
    super.key,
    required this.e2eeManager,
    required this.userId,
    this.deviceId,
    this.deviceName,
    this.incomingVerification,
  });

  @override
  State<SasVerificationPage> createState() => _SasVerificationPageState();
}

class _SasVerificationPageState extends State<SasVerificationPage> {
  SasVerificationStep _step = SasVerificationStep.waitingForAccept;
  late void Function(ChatOutcome) _finishVerification;
  kv.KeyVerification? _verification;

  List<kv.KeyVerificationEmoji>? _emojis;
  List<int>? _numbers;
  String? _errorMessage;

  /// True while a "they don't match" answer is being sent.
  bool _responding = false;

  @override
  void initState() {
    super.initState();
    if (widget.incomingVerification != null) {
      _finishVerification = ChatQuality.start(ChatMetric.deviceVerify);
      _verification = widget.incomingVerification;
      _acceptIncomingVerification();
    } else {
      _startVerification();
    }
  }

  @override
  void dispose() {
    _finishVerification(ChatOutcome.cancelled);
    _verification?.onUpdate = null;
    super.dispose();
  }

  /// 发起验证请求
  Future<void> _startVerification() async {
    _finishVerification = ChatQuality.start(ChatMetric.deviceVerify);
    try {
      final deviceId = widget.deviceId;
      if (deviceId == null) {
        setState(() {
          _finishVerification(ChatOutcome.failed);
          _step = SasVerificationStep.failed;
          _errorMessage =
              S.of(context)?.securityDeviceIdRequired ??
              'Device ID is required';
        });
        return;
      }

      _verification = await widget.e2eeManager.startSasVerification(
        widget.userId,
        deviceId,
      );
      if (!mounted) return;

      if (_verification == null) {
        setState(() {
          _finishVerification(ChatOutcome.failed);
          _step = SasVerificationStep.failed;
          _errorMessage =
              S.of(context)?.securityVerificationFailed ??
              'Failed to start verification';
        });
        return;
      }

      _listenToVerification();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _finishVerification(ChatOutcome.failed);
        _step = SasVerificationStep.failed;
        _errorMessage = e.toString();
      });
    }
  }

  /// 接受传入的验证请求
  Future<void> _acceptIncomingVerification() async {
    if (_verification == null) return;
    try {
      _listenToVerification();
      await widget.e2eeManager.acceptSasVerification(_verification!);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _finishVerification(ChatOutcome.failed);
        _step = SasVerificationStep.failed;
        _errorMessage = e.toString();
      });
    }
  }

  /// 监听验证状态变化
  void _listenToVerification() {
    if (_verification == null) return;

    _verification!.onUpdate = () {
      _handleVerificationUpdate();
    };

    // 处理当前状态
    _handleVerificationUpdate();
  }

  void _handleVerificationUpdate() {
    if (_verification == null || !mounted) return;

    final state = _verification!.state;

    switch (state) {
      case kv.KeyVerificationState.waitingAccept:
        setState(() => _step = SasVerificationStep.waitingForAccept);
        break;

      case kv.KeyVerificationState.askSas:
        // SAS 数据已就绪，可以展示
        final sasData = _verification!.sasEmojis;
        final sasNumbers = _verification!.sasNumbers;

        setState(() {
          _step = SasVerificationStep.showingSas;
          _emojis = sasData;
          _numbers = sasNumbers;
        });
        break;

      case kv.KeyVerificationState.waitingSas:
        setState(() => _step = SasVerificationStep.waitingForPartner);
        break;

      case kv.KeyVerificationState.done:
        _finishVerification(ChatOutcome.success);
        setState(() => _step = SasVerificationStep.verified);
        break;

      case kv.KeyVerificationState.error:
        setState(() {
          _finishVerification(ChatOutcome.failed);
          _step = SasVerificationStep.failed;
          _errorMessage =
              _verification!.canceledCode ??
              (S.of(context)?.securityVerificationFailed ??
                  'Verification failed');
        });
        break;

      default:
        break;
    }
  }

  /// 用户确认 SAS 匹配
  Future<void> _onConfirm() async {
    if (_verification == null || _responding) return;

    setState(() => _step = SasVerificationStep.waitingForPartner);

    try {
      await widget.e2eeManager.confirmSas(_verification!);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _finishVerification(ChatOutcome.failed);
        _step = SasVerificationStep.failed;
        _errorMessage = e.toString();
      });
    }
  }

  /// 用户拒绝 SAS（不匹配）
  Future<void> _onReject() async {
    if (_verification == null || _responding) return;

    // Single flight: both answer buttons stay disabled until the reject
    // request returns.
    setState(() => _responding = true);
    try {
      await widget.e2eeManager.rejectSas(_verification!);
    } catch (e) {
      // ignore
      debugLog('Error: $e');
    }
    if (!mounted) return;

    setState(() {
      _responding = false;
      _finishVerification(ChatOutcome.failed);
      _step = SasVerificationStep.failed;
      _errorMessage =
          S.of(context)?.securityEmojiMismatchRejected ??
          'Verification rejected - emoji did not match';
    });
  }

  /// 取消验证
  Future<void> _onCancel() async {
    _finishVerification(ChatOutcome.cancelled);
    if (_verification != null) {
      try {
        await widget.e2eeManager.cancelVerification(_verification!);
      } catch (e) {
        // ignore
        debugLog('Error: $e');
      }
    }
    if (mounted) Navigator.pop(context, false);
  }

  @override
  Widget build(BuildContext context) {
    switch (_step) {
      case SasVerificationStep.waitingForAccept:
        return _buildWaitingForAccept();
      case SasVerificationStep.showingSas:
        return _buildShowingSas();
      case SasVerificationStep.waitingForPartner:
        return _buildWaitingForPartner();
      case SasVerificationStep.verified:
        return _buildVerified();
      case SasVerificationStep.failed:
        return _buildFailed();
    }
  }

  Widget _buildWaitingForAccept() => _buildStatus(
    indicator: const SizedBox(
      width: 48,
      height: 48,
      child: CircularProgressIndicator(strokeWidth: 3),
    ),
    title:
        S.of(context)?.securityWaitingForDeviceAccept ??
        'Waiting for the other device to accept...',
    message: widget.deviceName ?? widget.deviceId,
    action: N42Button.secondary(
      text: S.of(context)?.commonCancel ?? 'Cancel',
      onPressed: _onCancel,
    ),
  );

  /// Shared layout of every step except the comparison itself.
  Widget _buildStatus({
    required Widget indicator,
    required String title,
    String? message,
    Widget? action,
  }) {
    return SettingsFormPage(
      title: S.of(context)?.securityVerifyDevice ?? 'Verify Device',
      onBackPressed: _onCancel,
      action: action,
      children: [
        const SizedBox(height: AppDimensions.spacingXXL * 3),
        Center(child: indicator),
        const SizedBox(height: AppDimensions.spacingXL),
        Semantics(
          liveRegion: true,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.headlineMedium.copyWith(
              color: context.textPrimary,
            ),
          ),
        ),
        if (message != null) ...[
          const SizedBox(height: AppDimensions.spacingS),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(
              color: context.textSecondary,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildResultIcon(IconData icon, Color color) => Container(
    width: 80,
    height: 80,
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      shape: BoxShape.circle,
    ),
    child: Icon(icon, color: color, size: 48),
  );

  Widget _buildShowingSas() {
    return SettingsFormPage(
      title: S.of(context)?.securityVerifyDevice ?? 'Verify Device',
      onBackPressed: _onCancel,
      action: Row(
        children: [
          // 不匹配按钮
          Expanded(
            child: OutlinedButton(
              onPressed: _responding ? null : _onReject,
              style: OutlinedButton.styleFrom(
                // Red shade that reads at 4.5:1 on the page background.
                foregroundColor: ChatContrast.onTint(
                  AppColors.error,
                  [context.pageBackground],
                  dark: context.isDarkMode,
                  alpha: 0,
                ),
                side: const BorderSide(color: AppColors.error),
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                ),
              ),
              child: Text(
                S.of(context)?.securityEmojiDontMatch ?? 'They don\'t match',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: AppFontSize.body,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppDimensions.spacing),
          // 匹配按钮
          Expanded(
            child: ElevatedButton(
              onPressed: _responding ? null : _onConfirm,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryFillOf(context),
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                ),
              ),
              child: Text(
                S.of(context)?.securityEmojiMatch ?? 'They match',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: AppFontSize.body,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
      children: [
        Text(
          _emojis?.isNotEmpty ?? false
              ? (S.of(context)?.securityConfirmEmojiMatch ??
                    'Confirm the emoji below are displayed on both devices, in the same order')
              : (S.of(context)?.securityCompareNumbers ??
                    'Compare the numbers on both devices'),
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyLarge.copyWith(color: context.textPrimary),
        ),
        const SizedBox(height: AppDimensions.spacingXL),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spacingS,
            vertical: AppDimensions.spacingXL,
          ),
          decoration: chatCardDecoration(context),
          child: _emojis != null && _emojis!.isNotEmpty
              ? EmojiVerificationWidget(emojis: _emojis!)
              : _numbers != null && _numbers!.isNotEmpty
              ? NumberVerificationWidget(numbers: _numbers!)
              : null,
        ),
      ],
    );
  }

  Widget _buildWaitingForPartner() => _buildStatus(
    indicator: const SizedBox(
      width: 48,
      height: 48,
      child: CircularProgressIndicator(strokeWidth: 3),
    ),
    title:
        S.of(context)?.securityWaitingForDeviceConfirm ??
        'Waiting for the other device to confirm...',
  );

  Widget _buildVerified() => _buildStatus(
    indicator: _buildResultIcon(Icons.verified, AppColors.success),
    title:
        S.of(context)?.securityVerificationSuccess ??
        'Verification successful!',
    message:
        S.of(context)?.securityDeviceVerifiedTrusted ??
        'This device is now verified and trusted.',
    action: N42Button.primary(
      text: S.of(context)?.commonDone ?? 'Done',
      onPressed: () => Navigator.pop(context, true),
    ),
  );

  Widget _buildFailed() => _buildStatus(
    indicator: _buildResultIcon(Icons.error_outline, AppColors.error),
    title: S.of(context)?.securityVerificationFailed ?? 'Verification failed',
    message: _errorMessage,
    action: Column(
      children: [
        N42Button.primary(
          text: S.of(context)?.commonTryAgain ?? 'Try Again',
          onPressed: () {
            setState(() {
              _step = SasVerificationStep.waitingForAccept;
              _errorMessage = null;
              _emojis = null;
              _numbers = null;
            });
            _verification?.onUpdate = null;
            _startVerification();
          },
        ),
        const SizedBox(height: AppDimensions.spacingS),
        N42Button.secondary(
          text: S.of(context)?.commonClose ?? 'Close',
          onPressed: () => Navigator.pop(context, false),
        ),
      ],
    ),
  );
}
