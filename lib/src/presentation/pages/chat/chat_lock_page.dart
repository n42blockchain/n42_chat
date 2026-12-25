import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/services/chat_lock_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/chat_colors.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/me_style_widgets.dart';

/// 聊天锁验证页面
///
/// 进入已锁定的聊天前弹出此页面，用户需要通过生物识别或 PIN 码验证
class ChatLockPage extends StatefulWidget {
  final String roomId;
  final String chatName;

  const ChatLockPage({super.key, required this.roomId, required this.chatName});

  @override
  State<ChatLockPage> createState() => _ChatLockPageState();
}

class _ChatLockPageState extends State<ChatLockPage> {
  final ChatLockService _lockService = ChatLockService();
  final TextEditingController _pinController = TextEditingController();
  bool _showPinInput = false;
  bool _isBiometricAvailable = false;
  String? _errorMessage;
  bool _verifyingPin = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    final biometricAvailable = await _lockService.isBiometricAvailable();
    if (mounted) {
      setState(() => _isBiometricAvailable = biometricAvailable);
    }
    // Auto-trigger biometric if available
    if (biometricAvailable) {
      unawaited(_verifyBiometric());
    } else {
      if (mounted) setState(() => _showPinInput = true);
    }
  }

  Future<void> _verifyBiometric() async {
    final l10n = S.of(context);
    final success = await _lockService.verifyWithBiometric(
      reason: l10n?.chatLockVerifySubtitle ?? 'Verify to access this chat',
    );
    if (success && mounted) {
      Navigator.pop(context, true);
    } else if (mounted) {
      // Biometric failed, show PIN input as fallback
      final hasPin = await _lockService.hasPinSet(widget.roomId);
      if (!mounted) return;
      if (hasPin) {
        setState(() {
          _showPinInput = true;
          _errorMessage = l10n?.chatLockVerifyFailed ?? 'Verification failed';
        });
      }
    }
  }

  Future<void> _verifyPin() async {
    final pin = _pinController.text;
    // One verify at a time: a second success would pop the route below.
    if (pin.isEmpty || _verifyingPin) return;
    setState(() => _verifyingPin = true);

    final success = await _lockService.verifyPin(widget.roomId, pin);
    if (success && mounted) {
      Navigator.pop(context, true);
    } else if (mounted) {
      setState(() {
        _verifyingPin = false;
        _errorMessage =
            S.of(context)?.chatLockVerifyFailed ?? 'Verification failed';
        _pinController.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        showBackButton: false,
        leading: IconButton(
          icon: Icon(Icons.close, color: context.textPrimary),
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          onPressed: () => Navigator.pop(context, false),
        ),
      ),
      body: SafeArea(
        child: Center(
          // Scrolls so the PIN field and Confirm stay reachable with the
          // keyboard open.
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spacingXXL,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppColors.primaryOf(context).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(40),
                  ),
                  child: Icon(
                    Icons.lock,
                    size: 40,
                    color: AppColors.primaryOf(context),
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingXL),
                Text(
                  l10n?.chatLockVerifyTitle ?? 'Chat locked',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                    color: context.textPrimary,
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingS),
                Text(
                  widget.chatName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.3,
                    color: context.textSecondary,
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingS),
                Text(
                  l10n?.chatLockVerifySubtitle ?? 'Verify to access this chat',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.3,
                    color: context.textSecondary,
                  ),
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: AppDimensions.spacingM),
                  Text(
                    _errorMessage!,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.error,
                    ),
                  ),
                ],
                const SizedBox(height: AppDimensions.spacingXXL),
                if (_showPinInput) ...[
                  SizedBox(
                    width: 200,
                    child: meGroupCard(
                      context,
                      children: [
                        TextField(
                          controller: _pinController,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          obscureText: true,
                          maxLength: 6,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: InputDecoration(
                            hintText: l10n?.chatLockPinTitle ?? 'Enter PIN',
                            counterText: '',
                            filled: true,
                            fillColor: ChatColors.of(context).recessedFill,
                            border: InputBorder.none,
                          ),
                          onSubmitted: (_) => _verifyPin(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spacing),
                  SizedBox(
                    width: 200,
                    child: ElevatedButton(
                      onPressed: _verifyingPin ? null : _verifyPin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryFillOf(context),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          vertical: AppDimensions.spacingM,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppDimensions.radiusL,
                          ),
                        ),
                      ),
                      child: Text(l10n?.commonConfirm ?? 'Confirm'),
                    ),
                  ),
                ],
                if (_isBiometricAvailable && _showPinInput) ...[
                  const SizedBox(height: AppDimensions.spacing),
                  TextButton.icon(
                    onPressed: _verifyBiometric,
                    icon: const Icon(Icons.fingerprint),
                    label: Text(l10n?.chatLockUseBiometric ?? 'Use biometric'),
                  ),
                ],
                if (_isBiometricAvailable && !_showPinInput) ...[
                  ElevatedButton.icon(
                    onPressed: _verifyBiometric,
                    icon: const Icon(Icons.fingerprint),
                    label: Text(l10n?.chatLockUseBiometric ?? 'Use biometric'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryFillOf(context),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.spacingXL,
                        vertical: AppDimensions.spacingM,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusL,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
