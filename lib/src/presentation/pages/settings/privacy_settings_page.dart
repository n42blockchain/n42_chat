import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/services/screenshot_protection_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/debug_log.dart';
import '../../../data/datasources/local/preferences_datasource.dart';
import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../../domain/entities/user_profile_entity.dart';
import '../../blocs/conversation/conversation_bloc.dart';
import '../../helpers/privacy_security_summary_helper.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/settings/settings_hub_widgets.dart';
import 'hidden_chats_page.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';

/// 隐私设置页面
class PrivacySettingsPage extends StatefulWidget {
  final PrivacySettings settings;
  final void Function(PrivacySettings)? onSave;
  final void Function(dynamic conversation)? onConversationTap;

  const PrivacySettingsPage({
    super.key,
    required this.settings,
    this.onSave,
    this.onConversationTap,
  });

  @override
  State<PrivacySettingsPage> createState() => _PrivacySettingsPageState();
}

class _PrivacySettingsPageState extends State<PrivacySettingsPage> {
  late PrivacySettings _settings;
  bool _screenshotProtection = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _settings = widget.settings;
    _loadScreenshotProtection();
  }

  Future<void> _loadScreenshotProtection() async {
    await ScreenshotProtectionService.instance.initialize();
    if (mounted) {
      setState(() {
        _screenshotProtection =
            ScreenshotProtectionService.instance.isGlobalEnabled;
      });
    }
  }

  Future<void> _updateSettings(PrivacySettings newSettings) async {
    if (!mounted || _isSaving) {
      return;
    }

    final previousSettings = _settings;
    final messenger = ScaffoldMessenger.of(context);
    final saveFailedMessage = S.of(context)?.commonSaveFailed ?? 'Save failed';

    setState(() {
      _isSaving = true;
      _settings = newSettings;
    });
    widget.onSave?.call(newSettings);

    try {
      await _persistSettings(newSettings);
    } catch (e) {
      debugLog('PrivacySettingsPage: Failed to persist settings: $e');
      await _restoreSettings(previousSettings);
      if (!mounted) {
        return;
      }
      setState(() => _settings = previousSettings);
      widget.onSave?.call(previousSettings);
      messenger.showSnackBar(
        SnackBar(
          content: Text(saveFailedMessage),
          backgroundColor: AppColors.errorFill,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _persistSettings(PrivacySettings settings) async {
    await getIt<PreferencesDataSource>().savePrivacySettingsModel(settings);
    await MatrixClientManager.instance.updateNetworkPrivacy(settings);
  }

  Future<void> _restoreSettings(PrivacySettings settings) async {
    try {
      await getIt<PreferencesDataSource>().savePrivacySettingsModel(settings);
      await MatrixClientManager.instance.updateNetworkPrivacy(settings);
    } catch (e) {
      debugLog('PrivacySettingsPage: Failed to restore settings: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: l10n?.settingsPrivacy ?? 'Privacy',
        showBackButton: true,
        onBackPressed: () => Navigator.pop(context),
      ),
      body: Stack(
        children: [
          AbsorbPointer(
            absorbing: _isSaving,
            child: ListView(
              padding: settingsPagePadding(context),
              children: [
                SettingsGroup(
                  title: l10n?.settingsWhoCanSee ?? 'Who can see',
                  children: [
                    _buildVisibilityItem(
                      l10n?.profileAvatar ?? 'Avatar',
                      Icons.account_circle_outlined,
                      _settings.avatarVisibility,
                      (value) => _updateSettings(
                        _settings.copyWith(avatarVisibility: value),
                      ),
                    ),
                    _buildVisibilityItem(
                      l10n?.profileStatus ?? 'Status',
                      Icons.info_outline,
                      _settings.statusVisibility,
                      (value) => _updateSettings(
                        _settings.copyWith(statusVisibility: value),
                      ),
                    ),
                    _buildVisibilityItem(
                      l10n?.settingsLastSeen ?? 'Last Seen',
                      Icons.access_time,
                      _settings.lastSeenVisibility,
                      (value) => _updateSettings(
                        _settings.copyWith(lastSeenVisibility: value),
                      ),
                    ),
                  ],
                ),

                SettingsGroup(
                  title: l10n?.ui3PrivacyHardening ?? 'Privacy Hardening',
                  children: [
                    SettingsSwitchRow(
                      title: l10n?.ui3HidePhoneNumber ?? 'Hide Phone Number',
                      subtitle: l10n?.ui3HidePhoneNumberDesc ?? 'Mask any bound phone number in profile-level surfaces on this device',
                      icon: Icons.phone_disabled_outlined,
                      value: _settings.hidePhoneNumber,
                      onChanged: (value) => _updateSettings(
                        _settings.copyWith(hidePhoneNumber: value),
                      ),
                    ),
                    SettingsSwitchRow(
                      title:
                          l10n?.ui3EncryptNewChatsByDefault ??
                          'Encrypt New Chats By Default',
                      subtitle: l10n?.ui3EncryptNewChatsByDefaultDesc ?? 'Start new direct chats and private rooms with E2EE enabled',
                      icon: Icons.enhanced_encryption_outlined,
                      value: _settings.defaultEncryptNewChats,
                      onChanged: (value) => _updateSettings(
                        _settings.copyWith(defaultEncryptNewChats: value),
                      ),
                    ),
                    SettingsSwitchRow(
                      title: l10n?.ui3PrivateChatMode ?? 'Private Chat Mode',
                      subtitle: l10n?.ui3PrivateChatModeDesc ?? 'Temporarily enable screenshot blocking when viewing private or encrypted chats',
                      icon: Icons.lock_person_outlined,
                      value: _settings.privateChatMode,
                      onChanged: (value) => _updateSettings(
                        _settings.copyWith(privateChatMode: value),
                      ),
                    ),
                    SettingsRow(
                      title:
                          l10n?.ui3DefaultSelfDestructTimer ??
                          'Default Auto-Destruct Timer',
                      subtitle: l10n?.ui3DefaultSelfDestructTimerDesc ?? 'Apply a default self-destruct timer to newly sent messages',
                      icon: Icons.timer_outlined,
                      value: _formatSelfDestructDuration(
                        _settings.defaultSelfDestructSeconds,
                      ),
                      onTap: _pickDefaultSelfDestructDuration,
                    ),
                  ],
                ),

                SettingsGroup(
                  title: l10n?.ui3NetworkPrivacy ?? 'Network Privacy',
                  children: [
                    SettingsSwitchRow(
                      title: l10n?.ui3LinkPreviews ?? 'Link Previews',
                      subtitle: l10n?.ui3LinkPreviewsDesc ?? 'Fetch titles, descriptions, and thumbnails when messages contain URLs',
                      icon: Icons.link_outlined,
                      value: _settings.showLinkPreviews,
                      onChanged: (value) => _updateSettings(
                        _settings.copyWith(showLinkPreviews: value),
                      ),
                    ),
                    SettingsSwitchRow(
                      title:
                          l10n?.ui3IpAddressProtection ??
                          'IP Address Protection',
                      subtitle: l10n?.ui3IpAddressProtectionDesc ?? 'Route Matrix and link-preview requests through your configured HTTP privacy proxy when available',
                      icon: Icons.shield_outlined,
                      value: _settings.protectIpAddress,
                      onChanged: (value) => _updateSettings(
                        _settings.copyWith(protectIpAddress: value),
                      ),
                    ),
                    SettingsSwitchRow(
                      title:
                          l10n?.ui3UseTorProxy ??
                          'Use Tor / Privoxy HTTP Proxy',
                      subtitle: l10n?.ui3UseTorProxyDesc ?? 'Use a local HTTP proxy endpoint such as Privoxy on 127.0.0.1:8118. Native SOCKS5 Tor routing is not supported here.',
                      icon: Icons.travel_explore_outlined,
                      value: _settings.useTor,
                      onChanged: (value) => _updateSettings(
                        _settings.copyWith(
                          useTor: value,
                          proxyEnabled: value ? false : _settings.proxyEnabled,
                        ),
                      ),
                    ),
                    SettingsSwitchRow(
                      title: l10n?.ui3CustomProxy ?? 'Custom Proxy',
                      subtitle: l10n?.ui3CustomProxyDesc ?? 'Use a custom HTTP or HTTPS proxy for Matrix traffic and link previews',
                      icon: Icons.route_outlined,
                      value: _settings.proxyEnabled,
                      onChanged: (value) async {
                        await _handleCustomProxyToggle(value);
                      },
                    ),
                    if (_settings.proxyEnabled) ...[
                      SettingsRow(
                        title: l10n?.ui3ProxyEndpoint ?? 'Proxy Endpoint',
                        subtitle:
                            l10n?.ui3ProxyEndpointDesc ??
                            'HTTP/HTTPS proxy address (SOCKS not supported)',
                        icon: Icons.dns_outlined,
                        value: _settings.proxyUrl?.trim().isNotEmpty == true
                            ? (PrivacySecuritySummaryHelper.hasValidCustomProxy(
                                    _settings,
                                  )
                                  ? _settings.proxyUrl!.trim()
                                  : l10n?.ui3InvalidEndpoint ??
                                        'Invalid endpoint')
                            : l10n?.commonNotSet ?? 'Not set',
                        onTap: _editProxyUrl,
                      ),
                    ],
                  ],
                ),

                SettingsGroup(
                  title: l10n?.commonChat ?? 'Chat',
                  children: [
                    SettingsRow(
                      icon: Icons.visibility_off_outlined,
                      title: l10n?.settingsHiddenChats ?? 'Hidden Chats',
                      onTap: () => _navigateToHiddenChats(context),
                    ),
                  ],
                ),

                SettingsGroup(
                  title: l10n?.settingsMessagesLabel ?? 'Messages',
                  children: [
                    SettingsSwitchRow(
                      title:
                          l10n?.settingsAllowStrangerMessages ??
                          'Allow Stranger Messages',
                      subtitle:
                          l10n?.settingsReceiveMessagesFromNonContacts ??
                          'Receive messages from non-contacts',
                      icon: Icons.person_add_outlined,
                      value: _settings.allowStrangerMessage,
                      onChanged: (value) => _updateSettings(
                        _settings.copyWith(allowStrangerMessage: value),
                      ),
                    ),
                    SettingsSwitchRow(
                      title: l10n?.settingsReadReceipts ?? 'Read Receipts',
                      subtitle:
                          l10n?.settingsLetOthersKnowYouRead ??
                          'Let others know you read their messages',
                      icon: Icons.done_all,
                      value: _settings.showReadReceipts,
                      onChanged: (value) => _updateSettings(
                        _settings.copyWith(showReadReceipts: value),
                      ),
                    ),
                    SettingsSwitchRow(
                      title:
                          l10n?.settingsTypingIndicator ?? 'Typing Indicator',
                      subtitle:
                          l10n?.settingsLetOthersKnowYouTyping ??
                          'Let others know you are typing',
                      icon: Icons.keyboard,
                      value: _settings.showTypingIndicator,
                      onChanged: (value) => _updateSettings(
                        _settings.copyWith(showTypingIndicator: value),
                      ),
                    ),
                  ],
                ),

                if (Platform.isAndroid || Platform.isIOS)
                  SettingsGroup(
                    title: l10n?.settingsSecurity ?? 'Security',
                    children: [
                      SettingsSwitchRow(
                        title:
                            l10n?.settingsScreenshotProtection ??
                            'Screenshot Protection',
                        subtitle:
                            l10n?.settingsScreenshotProtectionDesc ??
                            'Prevent screenshots and screen recording',
                        icon: Icons.screenshot_monitor_outlined,
                        value: _screenshotProtection,
                        onChanged: (value) async {
                          await ScreenshotProtectionService.instance.setEnabled(
                            value,
                          );
                          if (mounted) {
                            setState(() => _screenshotProtection = value);
                          }
                        },
                      ),
                    ],
                  ),
              ],
            ),
          ),
          if (_isSaving)
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LinearProgressIndicator(minHeight: 2),
            ),
        ],
      ),
    );
  }

  Widget _buildVisibilityItem(
    String title,
    IconData icon,
    VisibilityLevel value,
    void Function(VisibilityLevel) onChanged,
  ) => SettingsRow(
    icon: icon,
    title: title,
    value: _getVisibilityLabel(context, value),
    onTap: () => _showVisibilityPicker(context, title, value, onChanged),
  );

  String _getVisibilityLabel(BuildContext context, VisibilityLevel level) {
    final l10n = S.of(context);
    switch (level) {
      case VisibilityLevel.everyone:
        return l10n?.settingsEveryone ?? 'Everyone';
      case VisibilityLevel.contacts:
        return l10n?.settingsContactsOnly ?? 'Contacts Only';
      case VisibilityLevel.nobody:
        return l10n?.settingsNobody ?? 'Nobody';
    }
  }

  void _navigateToHiddenChats(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (_) =>
              // HiddenChatsPage itself requests the list when it opens.
              getIt<ConversationBloc>(),
          child: HiddenChatsPage(
            onConversationTap: widget.onConversationTap != null
                ? (conversation) => widget.onConversationTap!(conversation)
                : null,
          ),
        ),
      ),
    );
  }

  Future<void> _showVisibilityPicker(
    BuildContext context,
    String title,
    VisibilityLevel currentValue,
    void Function(VisibilityLevel) onChanged,
  ) async {
    final result = await showModalBottomSheet<VisibilityLevel>(
      context: context,
      builder: (ctx) =>
          _VisibilityPickerSheet(title: title, currentValue: currentValue),
    );

    if (result != null) {
      onChanged(result);
    }
  }

  Future<void> _pickDefaultSelfDestructDuration() async {
    final durations = <int?>[null, 30, 300, 3600, 86400];
    final result = await showModalBottomSheet<Object?>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: durations
              .map(
                (seconds) => SettingsChoiceRow(
                  title: _formatSelfDestructDuration(seconds),
                  selected: _settings.defaultSelfDestructSeconds == seconds,
                  onTap: () => Navigator.pop(ctx, seconds ?? 'off'),
                ),
              )
              .toList(),
        ),
      ),
    );

    if (result == null) {
      return;
    }

    await _updateSettings(
      _settings.copyWith(
        defaultSelfDestructSeconds: result == 'off' ? null : result as int?,
      ),
    );
  }

  Future<void> _editProxyUrl() async {
    final value = await _showProxyUrlEditor(_settings.proxyUrl ?? '');
    if (value == null) {
      return;
    }
    await _saveProxyUrl(value, enableProxyAfterSave: _settings.proxyEnabled);
  }

  Future<void> _handleCustomProxyToggle(bool value) async {
    if (!value) {
      await _updateSettings(_settings.copyWith(proxyEnabled: false));
      return;
    }

    if (PrivacySecuritySummaryHelper.hasValidCustomProxy(_settings)) {
      await _updateSettings(
        _settings.copyWith(proxyEnabled: true, useTor: false),
      );
      return;
    }

    final valueFromDialog = await _showProxyUrlEditor(_settings.proxyUrl ?? '');
    if (valueFromDialog == null) {
      return;
    }
    await _saveProxyUrl(valueFromDialog, enableProxyAfterSave: true);
  }

  Future<String?> _showProxyUrlEditor(String initialValue) async {
    final controller = TextEditingController(text: initialValue);
    return showDialog<String>(
      context: context,
      builder: (ctx) => DialogControllerScope(
        controllers: [controller],
        child: AlertDialog(
          title: Text(S.of(context)?.ui3ProxyEndpoint ?? 'Proxy Endpoint'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              hintText: 'http://127.0.0.1:7890',
              border: InputBorder.none,
            ),
            keyboardType: TextInputType.url,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
            ),
            TextButton(
              onPressed: () {
                final text = controller.text.trim();
                Navigator.pop(ctx, text);
              },
              child: Text(S.of(context)?.commonSave ?? 'Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveProxyUrl(
    String value, {
    required bool enableProxyAfterSave,
  }) async {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      await _updateSettings(
        _settings.copyWith(
          proxyUrl: '',
          proxyEnabled: enableProxyAfterSave ? false : _settings.proxyEnabled,
        ),
      );
      if (enableProxyAfterSave && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              S.of(context)?.ui3CustomProxyStaysOff ??
                  'Custom proxy stays off until you set a valid endpoint',
            ),
          ),
        );
      }
      return;
    }

    final error = PrivacySecuritySummaryHelper.validateCustomProxyUrl(trimmed);
    if (error != null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(S.of(context)?.ui3InvalidEndpoint ?? error)),
        );
      }
      return;
    }

    await _updateSettings(
      _settings.copyWith(
        proxyUrl: trimmed,
        proxyEnabled: enableProxyAfterSave ? true : _settings.proxyEnabled,
        useTor: false,
      ),
    );
  }

  String _formatSelfDestructDuration(int? seconds) {
    if (seconds == null || seconds <= 0) {
      return S.of(context)?.chatTimerOff ?? 'Off';
    }
    if (seconds < 60) {
      return '${seconds}s';
    }
    if (seconds < 3600) {
      return '${seconds ~/ 60}m';
    }
    if (seconds < 86400) {
      return '${seconds ~/ 3600}h';
    }
    return '${seconds ~/ 86400}d';
  }
}

class _VisibilityPickerSheet extends StatelessWidget {
  final String title;
  final VisibilityLevel currentValue;

  const _VisibilityPickerSheet({
    required this.title,
    required this.currentValue,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);

    return Material(
      // Material (not a decorated Container) keeps the ListTile ink visible.
      color: context.surfaceColor,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppDimensions.dialogRadius),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppDimensions.spacing),
              child: Text(
                l10n?.settingsWhoCanSeeTitle(title) ?? 'Who can see $title',
                style: AppTextStyles.headlineSmall.copyWith(
                  color: context.textPrimary,
                ),
              ),
            ),
            ...VisibilityLevel.values.map(
              (level) => SettingsChoiceRow(
                title: _getLabel(context, level),
                selected: currentValue == level,
                onTap: () => Navigator.pop(context, level),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getLabel(BuildContext context, VisibilityLevel level) {
    final l10n = S.of(context);
    switch (level) {
      case VisibilityLevel.everyone:
        return l10n?.settingsEveryone ?? 'Everyone';
      case VisibilityLevel.contacts:
        return l10n?.settingsContactsOnly ?? 'Contacts Only';
      case VisibilityLevel.nobody:
        return l10n?.settingsNobody ?? 'Nobody';
    }
  }
}
