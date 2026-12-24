import 'dart:async';

import 'package:flutter/material.dart';
import 'package:matrix/matrix.dart' as matrix;

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/encryption/e2ee_manager.dart';
import '../../../core/encryption/key_backup_service.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/screenshot_protection_service.dart';
import '../../../core/services/username_service.dart';
import '../../../data/datasources/local/preferences_datasource.dart';
import '../../../data/datasources/matrix/matrix_auth_datasource.dart';
import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../../domain/entities/user_profile_entity.dart';
import '../../helpers/privacy_security_summary_helper.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/settings/settings_hub_widgets.dart';
import '../profile/set_username_page.dart';
import 'privacy_settings_page.dart';
import 'security_settings_page.dart';
import '../../../core/theme/app_dimensions.dart';

class PrivacySecurityPage extends StatefulWidget {
  final Future<void> Function()? onOpenPrivacySettings;
  final Future<void> Function()? onOpenSecuritySettings;

  const PrivacySecurityPage({
    super.key,
    this.onOpenPrivacySettings,
    this.onOpenSecuritySettings,
  });

  @override
  State<PrivacySecurityPage> createState() => _PrivacySecurityPageState();
}

class _PrivacySecurityPageState extends State<PrivacySecurityPage> {
  final PreferencesDataSource _preferences = getIt<PreferencesDataSource>();
  final UsernameService _usernameService = getIt<UsernameService>();
  final MatrixAuthDataSource _authDataSource = MatrixAuthDataSource();

  bool _isLoading = true;
  bool _loadedOnce = false;
  int _loadVersion = 0;
  bool _hasActiveSession = false;
  bool _screenshotProtection = false;

  /// Null when the device list could not be loaded.
  int? _deviceCount = 0;
  int _verifiedDeviceCount = 0;
  String? _username;
  String? _currentUserId;
  PrivacySettings _settings = const PrivacySettings();
  E2EEStatus _e2eeStatus = E2EEStatus.notInitialized;
  KeyBackupInfo? _backupInfo;

  @override
  void initState() {
    super.initState();
    unawaited(_loadSummary());
  }

  Future<void> _loadSummary() async {
    final loadVersion = ++_loadVersion;
    setState(() => _isLoading = true);

    final client = MatrixClientManager.instance.client;
    final results = await Future.wait<Object?>([
      _safeLoad(
        _preferences.getPrivacySettingsModel(),
        const PrivacySettings(),
      ),
      _safeLoad<String?>(_usernameService.getMyUsername(), null),
      _safeLoad(_loadScreenshotProtection(), false),
      _safeLoad(
        _loadSecuritySnapshot(client),
        const _SecuritySnapshot(
          hasActiveSession: false,
          e2eeStatus: E2EEStatus.notInitialized,
        ),
      ),
    ]);

    if (!mounted || loadVersion != _loadVersion) {
      return;
    }

    final snapshot = results[3] as _SecuritySnapshot;
    setState(() {
      _settings = results[0] as PrivacySettings;
      _username = results[1] as String?;
      _screenshotProtection = results[2] as bool;
      _hasActiveSession = snapshot.hasActiveSession;
      _currentUserId = snapshot.currentUserId;
      _e2eeStatus = snapshot.e2eeStatus;
      _backupInfo = snapshot.backupInfo;
      _deviceCount = snapshot.deviceCount;
      _verifiedDeviceCount = snapshot.verifiedDeviceCount;
      _isLoading = false;
      _loadedOnce = true;
    });
  }

  Future<T> _safeLoad<T>(Future<T> future, T fallback) async {
    try {
      return await future;
    } catch (_) {
      return fallback;
    }
  }

  Future<bool> _loadScreenshotProtection() async {
    await ScreenshotProtectionService.instance.initialize();
    return ScreenshotProtectionService.instance.isGlobalEnabled;
  }

  Future<_SecuritySnapshot> _loadSecuritySnapshot(matrix.Client? client) async {
    if (client == null || client.isLogged() != true) {
      return const _SecuritySnapshot(
        hasActiveSession: false,
        e2eeStatus: E2EEStatus.notInitialized,
      );
    }

    final e2eeManager = E2EEManager(client);
    final keyBackupService = KeyBackupService(client);
    final devices = await _safeLoad<List<matrix.Device>?>(
      _authDataSource.getDevices(),
      null,
    );
    final userId = client.userID;
    final verifiedDeviceCount = userId == null || devices == null
        ? 0
        : devices
              .where(
                (device) =>
                    e2eeManager.isDeviceVerified(userId, device.deviceId),
              )
              .length;

    return _SecuritySnapshot(
      hasActiveSession: true,
      currentUserId: userId,
      e2eeStatus: e2eeManager.status,
      backupInfo: await _safeLoad<KeyBackupInfo?>(
        keyBackupService.getBackupInfo(),
        null,
      ),
      deviceCount: devices?.length,
      verifiedDeviceCount: verifiedDeviceCount,
    );
  }

  Future<bool> _runExternalFlow(Future<void> Function()? action) async {
    if (action == null) {
      return false;
    }

    await action();
    if (!mounted) {
      return true;
    }
    await _loadSummary();
    return true;
  }

  Future<void> _openPrivacySettings() async {
    if (await _runExternalFlow(widget.onOpenPrivacySettings)) {
      return;
    }
    if (!mounted) {
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PrivacySettingsPage(
          settings: _settings,
          onSave: (settings) {
            if (!mounted) {
              return;
            }
            setState(() => _settings = settings);
          },
        ),
      ),
    );
    if (!mounted) {
      return;
    }
    await _loadSummary();
  }

  Future<void> _openSecuritySettings() async {
    if (await _runExternalFlow(widget.onOpenSecuritySettings)) {
      return;
    }
    if (!mounted) {
      return;
    }

    final client = MatrixClientManager.instance.client;
    if (client == null || client.isLogged() != true) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.ui3SecuritySessionRequired ??
                'Security settings require an active session',
          ),
        ),
      );
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SecuritySettingsPage(
          e2eeManager: E2EEManager(client),
          keyBackupService: KeyBackupService(client),
        ),
      ),
    );
    if (!mounted) {
      return;
    }
    await _loadSummary();
  }

  Future<void> _openUsername() async {
    if (!_hasActiveSession) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.ui3UsernameSessionRequired ??
                'Username requires an active session',
          ),
        ),
      );
      return;
    }

    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SetUsernamePage()));
    if (!mounted) {
      return;
    }
    await _loadSummary();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    final overviewTitle = _username?.trim().isNotEmpty == true
        ? '@${_username!.trim()}'
        : (_currentUserId?.split(':').first.replaceFirst('@', '') ??
              l10n?.settingsPrivacySecurity ??
              'Privacy & Security');
    // Defaults must not be shown as facts while the first load runs.
    String summary(String Function() text) =>
        _loadedOnce ? text() : (l10n?.commonLoading ?? 'Loading...');
    final encryption = summary(
      () => PrivacySecuritySummaryHelper.encryptionSummary(
        status: _e2eeStatus,
        backupInfo: _backupInfo,
        l10n: l10n,
      ),
    );

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: l10n?.settingsPrivacySecurity ?? 'Privacy & Security',
        showBackButton: true,
        onBackPressed: () => Navigator.of(context).pop(),
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _loadSummary,
            tooltip: l10n?.a11yRefresh ?? 'Refresh',
            icon: Icon(Icons.refresh, color: AppColors.primaryOf(context)),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadSummary,
        child: ListView(
          padding: settingsPagePadding(context),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SettingsHubOverviewCard(
              title: overviewTitle,
              subtitle: _hasActiveSession
                  ? encryption
                  : (l10n?.ui3PrivacySecurityOverview ??
                        'End-to-end encryption, screenshot protection, and proxy controls'),
              avatarName: overviewTitle,
              chips: _loadedOnce ? _buildOverviewChips() : const [],
            ),
            const SizedBox(height: AppDimensions.spacingXL),
            SettingsGroup(
              title: l10n?.settingsPrivacy ?? 'Privacy',
              children: [
                SettingsRow(
                  icon: Icons.privacy_tip_outlined,
                  title: l10n?.ui3ConversationPrivacy ?? 'Conversation Privacy',
                  subtitle: summary(
                    () => PrivacySecuritySummaryHelper.conversationSummary(
                      settings: _settings,
                      screenshotProtectionEnabled: _screenshotProtection,
                      l10n: l10n,
                    ),
                  ),
                  onTap: _isLoading ? null : _openPrivacySettings,
                ),
                SettingsRow(
                  icon: Icons.shield_outlined,
                  title: l10n?.ui3NetworkPrivacy ?? 'Network Privacy',
                  subtitle: summary(
                    () => PrivacySecuritySummaryHelper.networkSummary(
                      _settings,
                      l10n: l10n,
                    ),
                  ),
                  onTap: _isLoading ? null : _openPrivacySettings,
                ),
                SettingsRow(
                  icon: Icons.alternate_email_outlined,
                  title: l10n?.ui3IdentityPrivacy ?? 'Identity Privacy',
                  subtitle: summary(
                    () => PrivacySecuritySummaryHelper.identitySummary(
                      settings: _settings,
                      username: _username,
                      l10n: l10n,
                    ),
                  ),
                  onTap: _isLoading ? null : _openUsername,
                ),
              ],
            ),
            SettingsGroup(
              title: l10n?.settingsSecurityTitle ?? 'Security',
              children: [
                SettingsRow(
                  icon: Icons.face,
                  title: l10n?.settingsBiometricLogin ?? 'Biometric Login',
                  onTap: _openSecuritySettings,
                ),
                SettingsRow(
                  icon: Icons.enhanced_encryption_outlined,
                  title:
                      l10n?.ui3EncryptionKeyBackup ?? 'Encryption & Key Backup',
                  subtitle: encryption,
                  onTap: _isLoading ? null : _openSecuritySettings,
                ),
                SettingsRow(
                  icon: Icons.verified_user_outlined,
                  title:
                      l10n?.ui3DevicesVerification ?? 'Devices & Verification',
                  subtitle: summary(
                    () => _deviceCount == null
                        ? '— ${l10n?.commonLoadFailed ?? 'Failed to load'}'
                        : PrivacySecuritySummaryHelper.deviceVerificationSummary(
                            deviceCount: _deviceCount!,
                            verifiedDeviceCount: _verifiedDeviceCount,
                            l10n: l10n,
                          ),
                  ),
                  onTap: _isLoading ? null : _openSecuritySettings,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  List<String> _buildOverviewChips() {
    final l10n = S.of(context);
    final chips = <String>[];

    chips.add(
      _settings.defaultEncryptNewChats
          ? (l10n?.ui3ChipE2eeDefault ?? 'E2EE default')
          : (l10n?.ui3ChipManualE2ee ?? 'Manual E2EE'),
    );
    if (_settings.defaultSelfDestructSeconds != null &&
        _settings.defaultSelfDestructSeconds! > 0) {
      chips.add(l10n?.ui3ChipSelfDestruct ?? 'Self-destruct');
    }
    if (_screenshotProtection || _settings.privateChatMode) {
      chips.add(l10n?.ui3ChipScreenshotGuard ?? 'Screenshot guard');
    }
    if (_settings.protectIpAddress ||
        _settings.useTor ||
        _settings.proxyEnabled) {
      chips.add(l10n?.ui3ChipIpProxy ?? 'IP / proxy');
    }
    if (!_settings.showLinkPreviews) {
      chips.add(l10n?.ui3ChipLinkPreviewsOff ?? 'Link previews off');
    }
    if (_username?.trim().isNotEmpty == true) {
      chips.add(l10n?.ui3ChipPublicHandle ?? 'Public handle');
    }
    return chips;
  }
}

class _SecuritySnapshot {
  final bool hasActiveSession;
  final String? currentUserId;
  final E2EEStatus e2eeStatus;
  final KeyBackupInfo? backupInfo;
  final int? deviceCount;
  final int verifiedDeviceCount;

  const _SecuritySnapshot({
    required this.hasActiveSession,
    this.currentUserId,
    required this.e2eeStatus,
    this.backupInfo,
    this.deviceCount = 0,
    this.verifiedDeviceCount = 0,
  });
}
