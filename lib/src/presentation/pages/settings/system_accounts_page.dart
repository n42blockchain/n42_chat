import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/encryption/e2ee_manager.dart';
import '../../../core/encryption/key_backup_service.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/username_service.dart';
import '../../../data/datasources/matrix/matrix_auth_datasource.dart';
import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../../domain/entities/stored_account_entity.dart';
import '../../../domain/entities/user_profile_entity.dart';
import '../../../domain/repositories/auth_repository.dart';
import '../../../integration/bridge/bridge_manager.dart';
import '../../../n42_chat.dart';
import '../../helpers/system_account_summary_helper.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/settings/settings_hub_widgets.dart';
import '../bridge/bridge_list_page.dart';
import '../profile/set_username_page.dart';
import 'account_switch_page.dart';
import 'notification_settings_page.dart';
import 'settings_navigation.dart';
import 'security_settings_page.dart';
import '../../../core/theme/app_dimensions.dart';

class SystemAccountsPage extends StatefulWidget {
  final Future<void> Function()? onOpenAccounts;
  final Future<void> Function()? onOpenSecuritySettings;

  const SystemAccountsPage({
    super.key,
    this.onOpenAccounts,
    this.onOpenSecuritySettings,
  });

  @override
  State<SystemAccountsPage> createState() => _SystemAccountsPageState();
}

class _SystemAccountsPageState extends State<SystemAccountsPage> {
  final IAuthRepository _authRepository = getIt<IAuthRepository>();
  final UsernameService _usernameService = getIt<UsernameService>();
  final MatrixAuthDataSource _authDataSource = MatrixAuthDataSource();

  bool _isLoading = true;
  bool _loadedOnce = false;
  List<StoredAccountEntity> _accounts = const [];
  NotificationSettings _notificationSettings = const NotificationSettings();
  String? _username;
  String? _currentUserId;
  String? _currentHomeserver;
  String? _currentDeviceId;

  /// Null when the device list could not be loaded.
  int? _deviceCount = 0;
  int _loadVersion = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_loadSummary());
  }

  Future<void> _loadSummary() async {
    final loadVersion = ++_loadVersion;
    setState(() => _isLoading = true);

    final client = MatrixClientManager.instance.client;
    final currentUserId = client?.userID;
    final currentHomeserver = client?.homeserver?.host;
    final currentDeviceId = client?.deviceID;

    final results = await Future.wait<Object?>([
      _safeLoad(
        _authRepository.getStoredAccounts(),
        const <StoredAccountEntity>[],
      ),
      _safeLoad(
        N42Chat.getSavedNotificationSettings(),
        const NotificationSettings(),
      ),
      _safeLoad<String?>(_usernameService.getMyUsername(), null),
      _safeLoad<int?>(
        _loadDeviceCount(client != null && client.isLogged()),
        null,
      ),
    ]);

    if (!mounted || loadVersion != _loadVersion) {
      return;
    }

    setState(() {
      _accounts = results[0] as List<StoredAccountEntity>;
      _notificationSettings = results[1] as NotificationSettings;
      _username = results[2] as String?;
      _deviceCount = results[3] as int?;
      _currentUserId = currentUserId;
      _currentHomeserver = currentHomeserver;
      _currentDeviceId = currentDeviceId;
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

  Future<int> _loadDeviceCount(bool isLoggedIn) async =>
      isLoggedIn ? (await _authDataSource.getDevices()).length : 0;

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

  Future<void> _openAccounts() async {
    if (await _runExternalFlow(widget.onOpenAccounts)) {
      return;
    }
    if (!mounted) {
      return;
    }

    await SettingsNavigation.page(
      context,
      const AccountSwitchPage(),
      needsAuth: true,
    );
    if (!mounted) {
      return;
    }
    await _loadSummary();
  }

  Future<void> _openNotifications() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NotificationSettingsPage(
          settings: _notificationSettings,
          onSave: (settings) async {
            await N42Chat.applyNotificationSettings(settings);
            _notificationSettings = settings;
          },
        ),
      ),
    );
    if (!mounted) {
      return;
    }
    await _loadSummary();
  }

  Future<void> _openUsername() async {
    final client = MatrixClientManager.instance.client;
    if (client == null || client.isLogged() != true) {
      if (!mounted) {
        return;
      }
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

  Future<void> _openSecurity() async {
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

  Future<void> _openBridges() async {
    final client = MatrixClientManager.instance.client;
    if (client == null || client.isLogged() != true) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.ui3ConnectedAccountsSessionRequired ??
                'Connected accounts require an active session',
          ),
        ),
      );
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            BridgeListPage(bridgeManager: BridgeManager(client: client)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    // Defaults must not be shown as facts while the first load runs.
    String summary(String Function() text) =>
        _loadedOnce ? text() : (l10n?.commonLoading ?? 'Loading...');

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: l10n?.ui3SystemAccounts ?? 'System & Accounts',
        showBackButton: true,
        onBackPressed: () => Navigator.of(context).pop(),
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _loadSummary,
            icon: Icon(
              Icons.refresh_rounded,
              color: AppColors.primaryOf(context),
            ),
            tooltip: l10n?.a11yRefresh ?? 'Refresh',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadSummary,
        child: ListView(
          padding: settingsPagePadding(context),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            _buildOverviewCard(),
            const SizedBox(height: AppDimensions.spacingXL),
            SettingsGroup(
              title: l10n?.ui3AccountIdentity ?? 'Account & Identity',
              children: [
                SettingsRow(
                  icon: Icons.manage_accounts_outlined,
                  title: l10n?.ui3Accounts ?? 'Accounts',
                  subtitle: summary(
                    () => SystemAccountSummaryHelper.accountSummary(
                      _accounts,
                      l10n: l10n,
                    ),
                  ),
                  onTap: _isLoading ? null : _openAccounts,
                ),
                SettingsRow(
                  icon: Icons.devices_outlined,
                  title: l10n?.ui3DevicesSessions ?? 'Devices & Sessions',
                  subtitle: summary(
                    () => _deviceCount == null
                        ? '— ${l10n?.commonLoadFailed ?? 'Failed to load'}'
                        : SystemAccountSummaryHelper.deviceSummary(
                            deviceCount: _deviceCount!,
                            currentDeviceId: _currentDeviceId,
                            l10n: l10n,
                          ),
                  ),
                  onTap: _isLoading ? null : _openSecurity,
                ),
                SettingsRow(
                  icon: Icons.alternate_email,
                  title: l10n?.usernameTitle ?? 'Username',
                  subtitle: summary(
                    () => SystemAccountSummaryHelper.usernameSummary(
                      _username,
                      l10n: l10n,
                    ),
                  ),
                  onTap: _isLoading ? null : _openUsername,
                ),
              ],
            ),
            SettingsGroup(
              title: l10n?.settingsNotificationSettings ?? 'Notifications',
              children: [
                SettingsRow(
                  icon: Icons.notifications_outlined,
                  title:
                      l10n?.settingsMessageNotifications ??
                      'Message Notifications',
                  subtitle: summary(
                    () => SystemAccountSummaryHelper.notificationSummary(
                      _notificationSettings,
                      l10n: l10n,
                    ),
                  ),
                  onTap: _isLoading ? null : _openNotifications,
                ),
              ],
            ),
            SettingsGroup(
              title: l10n?.ui3Integrations ?? 'Integrations',
              children: [
                SettingsRow(
                  icon: Icons.hub_outlined,
                  title: l10n?.ui3ConnectedAccounts ?? 'Connected Accounts',
                  subtitle: l10n?.ui3ConnectedAccountsDesc ?? 'Telegram, WhatsApp, Discord, and API bridge integrations',
                  onTap: _isLoading ? null : _openBridges,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewCard() {
    final l10n = S.of(context);
    final currentAccount = _accounts.cast<StoredAccountEntity?>().firstWhere(
      (account) => account?.isCurrent == true,
      orElse: () => null,
    );

    return SettingsHubOverviewCard(
      avatarUrl: currentAccount?.avatarUrl,
      avatarName: currentAccount?.effectiveDisplayName ?? _currentUserId,
      title:
          currentAccount?.effectiveDisplayName ??
          (_currentUserId?.split(':').first.replaceFirst('@', '') ??
              l10n?.ui3SystemOverview ??
              'System overview'),
      subtitle: SystemAccountSummaryHelper.currentAccountLabel(
        userId: _currentUserId,
        homeserver: _currentHomeserver,
        l10n: l10n,
      ),
      chips: [
        if (_accounts.isNotEmpty)
          l10n?.ui3AccountCount(_accounts.length) ??
              '${_accounts.length} account${_accounts.length == 1 ? '' : 's'}',
        if ((_deviceCount ?? 0) > 0)
          l10n?.ui3DeviceCount(_deviceCount!) ??
              '$_deviceCount device${_deviceCount == 1 ? '' : 's'}',
        if ((_username?.trim().isNotEmpty ?? false)) '@${_username!.trim()}',
      ],
    );
  }
}
