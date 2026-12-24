import 'account_switch_page.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/utils/privacy_redaction_utils.dart';
import '../../../data/datasources/local/preferences_datasource.dart';
import '../../../domain/entities/user_profile_entity.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/auth/auth_state.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/settings/settings_hub_widgets.dart';
import '../../../core/services/username_service.dart';
import '../../../domain/repositories/auth_repository.dart';
import 'settings_navigation.dart';
import 'chat_settings_page.dart';
import 'language_settings_page.dart';
import 'quick_replies_page.dart';
import 'translation_settings_page.dart';
import 'backup_restore_page.dart';
import 'storage_management_page.dart';
import 'auto_download_settings_page.dart';
import 'privacy_security_page.dart';
import 'system_accounts_page.dart';
import 'about_page.dart';

/// 设置页面
class SettingsPage extends StatelessWidget {
  final UserProfileEntity? profile;
  final VoidCallback? onEditProfile;
  final VoidCallback? onNotification;
  final VoidCallback? onPrivacy;
  final VoidCallback? onAppearance;
  final VoidCallback? onChat;
  final VoidCallback? onLanguage;
  final VoidCallback? onSecurity;
  final VoidCallback? onAccounts;
  final VoidCallback? onChangePassword;
  final VoidCallback? onChangeEmail;
  final VoidCallback? onAbout;
  final VoidCallback? onLogout;

  /// 生物识别登录相关
  final bool isBiometricAvailable;
  final bool isBiometricEnabled;
  final String? biometricTypeDescription;
  final ValueChanged<bool>? onBiometricToggle;

  const SettingsPage({
    super.key,
    this.profile,
    this.onEditProfile,
    this.onNotification,
    this.onPrivacy,
    this.onAppearance,
    this.onChat,
    this.onLanguage,
    this.onSecurity,
    this.onAccounts,
    this.onChangePassword,
    this.onChangeEmail,
    this.onAbout,
    this.onLogout,
    this.isBiometricAvailable = false,
    this.isBiometricEnabled = false,
    this.biometricTypeDescription,
    this.onBiometricToggle,
  });

  @override
  Widget build(BuildContext context) {
    final authBloc = SettingsNavigation.authBloc(context);
    if (authBloc != null) {
      return BlocBuilder<AuthBloc, AuthState>(
        bloc: authBloc,
        builder: (context, state) =>
            _buildPage(context, _profileForAuthUser(state)),
      );
    }
    return _buildPage(context, profile);
  }

  UserProfileEntity? _profileForAuthUser(AuthState state) {
    final user = state.user;
    if (user == null || user.userId == profile?.userId) return profile;
    return UserProfileEntity(
      userId: user.userId,
      displayName: user.displayName,
      avatarUrl: user.avatarUrl,
      statusMessage: user.statusMessage,
      avatarDecorationPreset: user.avatarDecorationPreset,
    );
  }

  Widget _buildPage(BuildContext context, UserProfileEntity? currentProfile) {
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: S.of(context)?.commonSettings ?? 'Settings',
        showBackButton: true,
        onBackPressed: () => Navigator.pop(context),
      ),
      body: ListView(
        padding: settingsPagePadding(context),
        children: [
          // 个人资料卡片
          if (currentProfile != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppDimensions.spacingXL),
              child: _buildProfileCard(context, currentProfile),
            ),

          // 设置组1：通知与隐私安全
          SettingsGroup(
            children: [
              SettingsRow(
                icon: Icons.notifications_outlined,
                title:
                    S.of(context)?.settingsNotificationSettings ??
                    'Notifications',
                onTap:
                    onNotification ??
                    () => SettingsNavigation.notifications(context),
              ),
              SettingsRow(
                icon: Icons.shield_moon_outlined,
                title:
                    S.of(context)?.settingsPrivacySecurity ??
                    'Privacy & Security',
                onTap: () => _navigateToPrivacySecurity(context),
              ),
            ],
          ),

          // 设置组2：外观、聊天与语言
          SettingsGroup(
            children: [
              SettingsRow(
                icon: Icons.palette_outlined,
                title: S.of(context)?.settingsAppearance ?? 'Appearance',
                onTap:
                    onAppearance ??
                    () => SettingsNavigation.appearance(context),
              ),
              SettingsRow(
                icon: Icons.chat_outlined,
                title: S.of(context)?.commonChat ?? 'Chat',
                onTap:
                    onChat ??
                    () => SettingsNavigation.page(
                      context,
                      const ChatSettingsPage(),
                    ),
              ),
              SettingsRow(
                icon: Icons.flash_on_outlined,
                title: S.of(context)?.settingsQuickReply ?? 'Quick Reply',
                onTap: () => _navigateToQuickReplies(context),
              ),
              SettingsRow(
                icon: Icons.language_outlined,
                title: S.of(context)?.settingsLanguage ?? 'Language',
                onTap:
                    onLanguage ??
                    () => SettingsNavigation.page(
                      context,
                      const LanguageSettingsPage(),
                      needsPreferences: true,
                    ),
              ),
              SettingsRow(
                icon: Icons.translate,
                title: S.of(context)?.settingsTranslation ?? 'Translation',
                onTap: () => _navigateToTranslation(context),
              ),
            ],
          ),

          // 设置组2.5：存储与下载
          SettingsGroup(
            children: [
              SettingsRow(
                icon: Icons.storage,
                title: S.of(context)?.storageManagement ?? 'Storage',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const StorageManagementPage(),
                    ),
                  );
                },
              ),
              SettingsRow(
                icon: Icons.download,
                title: S.of(context)?.autoDownload ?? 'Auto-Download',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AutoDownloadSettingsPage(),
                    ),
                  );
                },
              ),
              SettingsRow(
                icon: Icons.backup,
                title: S.of(context)?.backupRestore ?? 'Backup & Restore',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const BackupRestorePage(),
                    ),
                  );
                },
              ),
            ],
          ),

          // 设置组2.8：System & Accounts
          SettingsGroup(
            children: [
              SettingsRow(
                icon: Icons.settings_suggest_outlined,
                title:
                    S.of(context)?.settingsSystemAccounts ??
                    'System & Accounts',
                onTap: () => _navigateToSystemAccounts(context),
              ),
            ],
          ),

          // 设置组3：账号安全
          SettingsGroup(
            children: [
              if (isBiometricAvailable)
                SettingsSwitchRow(
                  icon: biometricTypeDescription?.contains('Face') == true
                      ? Icons.face
                      : Icons.fingerprint,
                  title:
                      S.of(context)?.settingsBiometricLogin ??
                      'Biometric Login',
                  subtitle: biometricTypeDescription,
                  value: isBiometricEnabled,
                  onChanged: onBiometricToggle,
                ),
              SettingsRow(
                icon: Icons.lock_outline,
                title:
                    S.of(context)?.settingsChangePassword ?? 'Change Password',
                onTap:
                    onChangePassword ??
                    () => SettingsNavigation.password(context),
              ),
              SettingsRow(
                icon: Icons.email_outlined,
                title: S.of(context)?.commonChangeEmail ?? 'Change Email',
                onTap: onChangeEmail ?? () => SettingsNavigation.email(context),
              ),
            ],
          ),

          // 设置组4：关于
          SettingsGroup(
            children: [
              SettingsRow(
                icon: Icons.info_outline,
                title: S.of(context)?.settingsAbout ?? 'About',
                onTap:
                    onAbout ??
                    () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (pageContext) => AboutPage(
                          onOpenSource: () =>
                              showLicensePage(context: pageContext),
                        ),
                      ),
                    ),
              ),
            ],
          ),

          if (onAccounts != null || getIt.isRegistered<IAuthRepository>()) ...[
            SettingsGroup(
              children: [
                SettingsRow(
                  icon: Icons.switch_account_outlined,
                  title:
                      S.of(context)?.settingsSwitchAccount ?? 'Switch Account',
                  onTap: () => _navigateToAccounts(context),
                ),
              ],
            ),
          ],

          // 退出登录按钮
          if (onLogout != null ||
              SettingsNavigation.authBloc(context)?.state.isAuthenticated ==
                  true)
            N42Button.danger(
              text: S.of(context)?.commonLogout ?? 'Log Out',
              onPressed: () => _showLogoutConfirmDialog(context),
            ),
        ],
      ),
    );
  }

  Widget _buildProfileCard(
    BuildContext context,
    UserProfileEntity currentProfile,
  ) {
    final secondaryColor = context.textSecondary;

    return Container(
      decoration: chatCardDecoration(context),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onEditProfile ?? () => SettingsNavigation.profile(context),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                N42Avatar(
                  imageUrl: currentProfile.avatarUrl,
                  name: currentProfile.effectiveDisplayName,
                  size: 64,
                  borderRadius: AppDimensions.cardRadius,
                  decorationPreset: currentProfile.avatarDecorationPreset,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: FutureBuilder<PrivacySettings>(
                    future: getIt.isRegistered<PreferencesDataSource>()
                        ? getIt<PreferencesDataSource>()
                              .getPrivacySettingsModel()
                        : Future.value(
                            const PrivacySettings(hidePhoneNumber: true),
                          ),
                    builder: (context, snapshot) {
                      final hidePhoneNumber =
                          snapshot.data?.hidePhoneNumber ?? true;
                      final phoneNumber = hidePhoneNumber
                          ? maskPhoneNumber(currentProfile.phoneNumber)
                          : currentProfile.phoneNumber?.trim();
                      final email = currentProfile.email?.trim();

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            currentProfile.effectiveDisplayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.headlineMedium.copyWith(
                              color: context.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            currentProfile.userId,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: secondaryColor,
                            ),
                          ),
                          if (phoneNumber != null &&
                              phoneNumber.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              phoneNumber,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: secondaryColor,
                              ),
                            ),
                          ],
                          if (email != null && email.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: secondaryColor,
                              ),
                            ),
                          ],
                          if (currentProfile.statusMessage != null &&
                              currentProfile.statusMessage!.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              currentProfile.statusMessage!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: secondaryColor,
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ),
                Icon(AppIcons.chevron, color: context.textSecondary, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _navigateToSystemAccounts(BuildContext context) {
    if (!getIt.isRegistered<IAuthRepository>() ||
        !getIt.isRegistered<UsernameService>()) {
      SettingsNavigation.unavailable(context);
      return;
    }
    SettingsNavigation.page(
      context,
      SystemAccountsPage(
        onOpenAccounts: onAccounts == null
            ? null
            : () async {
                onAccounts!.call();
              },
        onOpenSecuritySettings: onSecurity == null
            ? null
            : () async {
                onSecurity!.call();
              },
      ),
    );
  }

  void _navigateToPrivacySecurity(BuildContext context) {
    if (!getIt.isRegistered<PreferencesDataSource>() ||
        !getIt.isRegistered<UsernameService>()) {
      SettingsNavigation.unavailable(context);
      return;
    }
    SettingsNavigation.page(
      context,
      PrivacySecurityPage(
        onOpenPrivacySettings: onPrivacy == null
            ? null
            : () async {
                onPrivacy!.call();
              },
        onOpenSecuritySettings: onSecurity == null
            ? null
            : () async {
                onSecurity!.call();
              },
      ),
    );
  }

  void _navigateToTranslation(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const TranslationSettingsPage()),
    );
  }

  void _navigateToQuickReplies(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            QuickRepliesPage(storageDataSource: getIt<PreferencesDataSource>()),
      ),
    );
  }

  void _navigateToAccounts(BuildContext context) {
    if (onAccounts != null) {
      onAccounts!();
    } else if (getIt.isRegistered<IAuthRepository>()) {
      SettingsNavigation.page(context, const AccountSwitchPage());
    } else {
      SettingsNavigation.unavailable(context);
    }
  }

  void _showLogoutConfirmDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        backgroundColor: dialogContext.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
        ),
        title: Text(
          S.of(context)?.commonLogout ?? 'Log Out',
          style: TextStyle(color: AppColors.errorTextOf(dialogContext)),
        ),
        content: Text(
          '${S.of(context)!.chatSwitchForMessaging}'
          '\n\n${S.of(context)?.chatLogoutKeyWarning ?? 'Back up your encryption keys before logging out, or you may lose access to encrypted messages.'}',
        ),
        actions: [
          if (onAccounts != null || getIt.isRegistered<IAuthRepository>())
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryFillOf(dialogContext),
              ),
              onPressed: () {
                Navigator.pop(dialogContext);
                _navigateToAccounts(context);
              },
              child: Text(
                S.of(context)?.settingsSwitchAccount ?? 'Switch Account',
              ),
            ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              if (onSecurity != null) {
                onSecurity!();
              } else {
                SettingsNavigation.keyBackup(context);
              }
            },
            child: Text(
              S.of(context)?.settingsBackupEncryptionKeys ??
                  'Backup Encryption Keys',
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              if (onLogout != null) {
                onLogout!();
              } else {
                SettingsNavigation.logout(context);
              }
            },
            child: Text(
              S.of(context)?.commonLogout ?? 'Log Out',
              // System red is 3.55:1 on a white dialog; errorFill is 4.5:1.
              style: TextStyle(color: AppColors.errorTextOf(dialogContext)),
            ),
          ),
        ],
      ),
    );
  }
}
