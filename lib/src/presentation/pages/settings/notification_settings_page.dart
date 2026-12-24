import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../n42_chat.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../domain/entities/user_profile_entity.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/settings/settings_hub_widgets.dart';
import 'notification_filter_page.dart';

/// 通知设置页面
class NotificationSettingsPage extends StatefulWidget {
  final NotificationSettings settings;
  final FutureOr<void> Function(NotificationSettings)? onSave;

  const NotificationSettingsPage({
    super.key,
    required this.settings,
    this.onSave,
  });

  @override
  State<NotificationSettingsPage> createState() =>
      _NotificationSettingsPageState();
}

class _NotificationSettingsPageState extends State<NotificationSettingsPage> {
  late NotificationSettings _settings;
  late NotificationSettings _savedSettings;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _settings = widget.settings;
    _savedSettings = widget.settings;
  }

  Future<void> _updateSettings(NotificationSettings newSettings) async {
    if (!mounted || _isSaving) return;
    setState(() {
      _settings = newSettings;
      _isSaving = true;
    });
    try {
      if (widget.onSave != null) {
        await widget.onSave!(newSettings);
      } else {
        await N42Chat.applyNotificationSettings(newSettings);
      }
      _savedSettings = newSettings;
    } catch (_) {
      if (mounted) {
        setState(() => _settings = _savedSettings);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(S.of(context)?.commonSaveFailed ?? 'Failed to save'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String _privacyModeLabel(NotificationPrivacyMode mode) {
    final l10n = S.of(context);
    switch (mode) {
      case NotificationPrivacyMode.full:
        return l10n?.settingsShowMessagePreview ?? 'Show sender and message';
      case NotificationPrivacyMode.senderOnly:
        return l10n?.settingsSenderOnly ?? 'Show sender only';
      case NotificationPrivacyMode.hidden:
        return l10n?.settingsHiddenNotification ?? 'Hide sender and message';
    }
  }

  Future<void> _selectPrivacyMode() async {
    final selected = await showModalBottomSheet<NotificationPrivacyMode>(
      context: context,
      backgroundColor: context.surfaceColor,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: NotificationPrivacyMode.values.map((mode) {
              return SettingsChoiceRow(
                title: _privacyModeLabel(mode),
                selected: mode == _settings.privacyMode,
                onTap: () => Navigator.pop(ctx, mode),
              );
            }).toList(),
          ),
        );
      },
    );

    if (selected != null) {
      await _updateSettings(_settings.copyWith(privacyMode: selected));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: l10n?.settingsMessageNotifications ?? 'Message Notifications',
        showBackButton: true,
        onBackPressed: () => Navigator.pop(context),
      ),
      body: AbsorbPointer(
        absorbing: _isSaving,
        child: ListView(
          padding: settingsPagePadding(context),
          children: [
            // 通知开关
            SettingsGroup(
              children: [
                SettingsSwitchRow(
                  title:
                      l10n?.settingsMessageNotifications ??
                      'Message Notifications',
                  subtitle:
                      l10n?.settingsReceiveNewMessageNotifications ??
                      'Receive new message notifications',
                  icon: Icons.notifications_outlined,
                  value: _settings.enabled,
                  onChanged: (value) =>
                      _updateSettings(_settings.copyWith(enabled: value)),
                ),
              ],
            ),

            // 通知详情设置
            if (_settings.enabled) ...[
              SettingsGroup(
                children: [
                  SettingsSwitchRow(
                    title:
                        l10n?.settingsShowMessagePreview ??
                        'Show Message Preview',
                    subtitle:
                        l10n?.settingsShowMessageContentInNotification ??
                        'Show message content in notifications',
                    icon: Icons.visibility_outlined,
                    value: _settings.showPreview,
                    onChanged: (value) =>
                        _updateSettings(_settings.copyWith(showPreview: value)),
                  ),
                  SettingsRow(
                    title:
                        l10n?.settingsNotificationPrivacy ??
                        'Notification Privacy',
                    icon: Icons.privacy_tip_outlined,
                    value: _privacyModeLabel(_settings.privacyMode),
                    onTap: _selectPrivacyMode,
                  ),
                  SettingsSwitchRow(
                    title:
                        l10n?.settingsNotificationSound ?? 'Notification Sound',
                    subtitle:
                        l10n?.settingsPlaySoundOnMessage ??
                        'Play sound when receiving messages',
                    icon: Icons.volume_up_outlined,
                    value: _settings.playSound,
                    onChanged: (value) =>
                        _updateSettings(_settings.copyWith(playSound: value)),
                  ),
                  SettingsSwitchRow(
                    title: l10n?.commonVibration ?? 'Vibration',
                    subtitle:
                        l10n?.settingsVibrateOnMessage ??
                        'Vibrate when receiving messages',
                    icon: Icons.vibration,
                    value: _settings.vibrate,
                    onChanged: (value) =>
                        _updateSettings(_settings.copyWith(vibrate: value)),
                  ),
                ],
              ),

              // 免打扰设置
              SettingsGroup(
                children: [
                  SettingsSwitchRow(
                    title: l10n?.settingsDoNotDisturbMode ?? 'Do Not Disturb',
                    subtitle:
                        l10n?.settingsDoNotDisturbDescription ??
                        'Do not receive notifications during specified time',
                    icon: Icons.do_not_disturb_on_outlined,
                    value: _settings.doNotDisturb,
                    onChanged: (value) => _updateSettings(
                      _settings.copyWith(doNotDisturb: value),
                    ),
                  ),
                  if (_settings.doNotDisturb) ...[
                    SettingsRow(
                      title: l10n?.settingsStartTime ?? 'Start Time',
                      value: _settings.doNotDisturbStart ?? '22:00',
                      icon: Icons.access_time,
                      onTap: () => _selectTime(true),
                    ),
                    SettingsRow(
                      title: l10n?.settingsEndTime ?? 'End Time',
                      value: _settings.doNotDisturbEnd ?? '07:00',
                      icon: Icons.access_time,
                      onTap: () => _selectTime(false),
                    ),
                  ],
                ],
              ),

              // 智能过滤（优先通知 / 关键词屏蔽）
              SettingsGroup(
                children: [
                  SettingsRow(
                    title: l10n?.settingsSmartFilter ?? 'Smart Filter',
                    icon: Icons.filter_alt_outlined,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const NotificationFilterPage(),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _selectTime(bool isStart) async {
    final currentTime = isStart
        ? _settings.doNotDisturbStart ?? '22:00'
        : _settings.doNotDisturbEnd ?? '07:00';
    final parts = currentTime.split(':');
    final initialTime = TimeOfDay(
      hour: int.parse(parts[0]),
      minute: int.parse(parts[1]),
    );

    final time = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );

    if (!mounted || time == null) return;

    final formatted =
        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    await _updateSettings(
      isStart
          ? _settings.copyWith(doNotDisturbStart: formatted)
          : _settings.copyWith(doNotDisturbEnd: formatted),
    );
  }
}
