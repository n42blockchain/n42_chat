import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/encryption/e2ee_manager.dart';
import '../../../core/encryption/key_backup_service.dart';
import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../pages/settings/security_settings_page.dart';
import '../../../core/utils/debug_log.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/chat_contrast.dart';
import '../common/common_widgets.dart';

/// 恢复密钥提醒 Banner
///
/// 登录后检测是否已创建恢复密钥（密钥备份）。
/// 若未备份，在首页底部显示提醒 Banner，引导用户立即创建。
///
/// 用法（在页面 body 底部叠加）：
/// ```dart
/// const RecoveryKeyReminderBanner()
/// ```
class RecoveryKeyReminderBanner extends StatefulWidget {
  const RecoveryKeyReminderBanner({
    super.key,
    this.keyBackupService,
    this.initialShouldShow,
  });

  /// 可选依赖注入，为 null 时从 getIt 获取（测试时传入 mock）。
  final KeyBackupService? keyBackupService;

  /// 仅供测试使用：直接指定 banner 显示状态，跳过异步检查。
  @visibleForTesting
  final bool? initialShouldShow;

  @override
  State<RecoveryKeyReminderBanner> createState() =>
      _RecoveryKeyReminderBannerState();
}

class _RecoveryKeyReminderBannerState extends State<RecoveryKeyReminderBanner> {
  static const _dismissedBase = 'recovery_key_reminder_dismissed_until';

  String _dismissedKey = _dismissedBase;
  String? _owner;

  bool _shouldShow = false;
  bool _checked = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialShouldShow != null) {
      // 测试专用：直接使用指定状态，跳过异步检查
      _shouldShow = widget.initialShouldShow!;
      _checked = true;
    } else {
      _checkBackupStatus();
    }
  }

  Future<void> _checkBackupStatus() async {
    final manager = getIt.isRegistered<MatrixClientManager>()
        ? getIt<MatrixClientManager>()
        : null;
    final client = manager?.client;
    final owner = client?.userID;
    if (widget.keyBackupService == null &&
        (client == null || !client.isLogged() || owner == null)) {
      return;
    }
    _owner = owner;
    if (owner != null) _dismissedKey = '${_dismissedBase}_$owner';
    // 检查是否在提醒静默期内
    final prefs = await SharedPreferences.getInstance();
    final dismissedUntil = prefs.getInt(_dismissedKey) ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (dismissedUntil > now) {
      if (mounted) setState(() => _checked = true);
      return;
    }

    bool current() =>
        mounted && identical(manager?.client, client) && client?.userID == owner;
    if (!current()) return;
    // 检查密钥备份状态
    try {
      final keyBackupService =
          widget.keyBackupService ?? KeyBackupService(client!);
      final backupInfo = await keyBackupService.getBackupInfo();
      if (current()) {
        setState(() {
          _shouldShow = backupInfo == null;
          _checked = true;
        });
      }
    } catch (e) {
      debugLog('RecoveryKeyReminderBanner: Failed to check backup: $e');
      if (mounted) setState(() => _checked = true);
    }
  }

  Future<void> _dismissFor7Days() async {
    final prefs = await SharedPreferences.getInstance();
    final until = DateTime.now()
        .add(const Duration(days: 7))
        .millisecondsSinceEpoch;
    await prefs.setInt(_dismissedKey, until);
    if (mounted) setState(() => _shouldShow = false);
  }

  void _openSecuritySettings(BuildContext context) {
    if (!getIt.isRegistered<MatrixClientManager>()) return;
    final client = getIt<MatrixClientManager>().client;
    if (client == null || !client.isLogged() || client.userID != _owner) return;
    final e2eeManager = E2EEManager(client);
    final keyBackupService = widget.keyBackupService ?? KeyBackupService(client);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SecuritySettingsPage(
          e2eeManager: e2eeManager,
          keyBackupService: keyBackupService,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_checked || !_shouldShow) return const SizedBox.shrink();

    final l10n = S.of(context);

    return Material(
      elevation: 4,
      color: Colors.transparent,
      child: Container(
        margin: const EdgeInsets.all(AppDimensions.spacingM),
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spacing,
          vertical: AppDimensions.spacingM,
        ),
        decoration: BoxDecoration(
          // Start stop darkened so white labels keep 4.5:1 across the
          // gradient (0xFF6C63FF measured 4.3:1).
          gradient: LinearGradient(
            colors: [
              ChatContrast.fillForWhiteText(const Color(0xFF6C63FF)),
              const Color(0xFF9B59B6),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(AppDimensions.radiusL),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF6C63FF).withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            const Icon(Icons.shield_outlined, color: Colors.white, size: 28),
            const SizedBox(width: AppDimensions.spacingM),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n?.recoveryKeyReminderTitle ?? 'Protect your messages',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n?.recoveryKeyReminderDesc ??
                        'Create a recovery key to sync encrypted messages across devices',
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppDimensions.spacingS),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => _openSecuritySettings(context),
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusM,
                      ),
                    ),
                    minimumSize: Size.zero,
                    // Padded: 48pt hit area around the unchanged pill.
                    tapTargetSize: MaterialTapTargetSize.padded,
                  ),
                  child: Text(
                    l10n?.recoveryKeySetupNow ?? 'Set up',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                N42TapArea(
                  onTap: _dismissFor7Days,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                  child: Text(
                    l10n?.recoveryKeyRemindLater ?? 'Later',
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
