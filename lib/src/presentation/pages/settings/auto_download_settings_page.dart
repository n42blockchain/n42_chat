import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/debug_log.dart';
import '../../../data/datasources/local/preferences_datasource.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/settings/settings_hub_widgets.dart';

/// 自动下载设置页
class AutoDownloadSettingsPage extends StatefulWidget {
  const AutoDownloadSettingsPage({super.key});

  @override
  State<AutoDownloadSettingsPage> createState() =>
      _AutoDownloadSettingsPageState();
}

class _AutoDownloadSettingsPageState extends State<AutoDownloadSettingsPage> {
  final PreferencesDataSource _storage =
      GetIt.instance<PreferencesDataSource>();
  // Switches appear only once loaded: the defaults are not the user's choices,
  // and a late load must not undo a change made in the meantime.
  bool _isLoading = true;
  bool _loadFailed = false;
  bool _isSaving = false;

  // WiFi 设置
  bool _wifiImages = true;
  bool _wifiVoice = true;
  bool _wifiVideo = true;
  bool _wifiFiles = true;

  // 移动数据设置
  bool _mobileImages = true;
  bool _mobileVoice = true;
  bool _mobileVideo = false;
  bool _mobileFiles = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final Map<String, dynamic> settings;
    try {
      settings = await _storage.getAutoDownloadSettings();
    } catch (e) {
      debugLog('AutoDownloadSettingsPage: Failed to load settings: $e');
      if (mounted) setState(() => _loadFailed = true);
      return;
    }
    if (mounted) {
      setState(() {
        _isLoading = false;
        _wifiImages = (settings['wifi_images'] as bool?) ?? true;
        _wifiVoice = (settings['wifi_voice'] as bool?) ?? true;
        _wifiVideo = (settings['wifi_video'] as bool?) ?? true;
        _wifiFiles = (settings['wifi_files'] as bool?) ?? true;
        _mobileImages = (settings['mobile_images'] as bool?) ?? true;
        _mobileVoice = (settings['mobile_voice'] as bool?) ?? true;
        _mobileVideo = (settings['mobile_video'] as bool?) ?? false;
        _mobileFiles = (settings['mobile_files'] as bool?) ?? false;
      });
    }
  }

  Map<String, bool> _currentSettings() => {
    'wifi_images': _wifiImages,
    'wifi_voice': _wifiVoice,
    'wifi_video': _wifiVideo,
    'wifi_files': _wifiFiles,
    'mobile_images': _mobileImages,
    'mobile_voice': _mobileVoice,
    'mobile_video': _mobileVideo,
    'mobile_files': _mobileFiles,
  };

  void _restoreSettings(Map<String, bool> settings) {
    _wifiImages = settings['wifi_images'] ?? true;
    _wifiVoice = settings['wifi_voice'] ?? true;
    _wifiVideo = settings['wifi_video'] ?? true;
    _wifiFiles = settings['wifi_files'] ?? true;
    _mobileImages = settings['mobile_images'] ?? true;
    _mobileVoice = settings['mobile_voice'] ?? true;
    _mobileVideo = settings['mobile_video'] ?? false;
    _mobileFiles = settings['mobile_files'] ?? false;
  }

  Future<void> _saveSettings(Map<String, bool> settings) async {
    await _storage.saveAutoDownloadSettings({
      'wifi_images': settings['wifi_images'] ?? true,
      'wifi_voice': settings['wifi_voice'] ?? true,
      'wifi_video': settings['wifi_video'] ?? true,
      'wifi_files': settings['wifi_files'] ?? true,
      'mobile_images': settings['mobile_images'] ?? true,
      'mobile_voice': settings['mobile_voice'] ?? true,
      'mobile_video': settings['mobile_video'] ?? false,
      'mobile_files': settings['mobile_files'] ?? false,
    });
  }

  Future<void> _updateSetting(VoidCallback update) async {
    if (_isSaving) {
      return;
    }

    final previousSettings = _currentSettings();
    final messenger = ScaffoldMessenger.of(context);
    final saveFailedMessage = S.of(context)?.commonSaveFailed ?? 'Save failed';

    setState(() {
      _isSaving = true;
      update();
    });

    try {
      await _saveSettings(_currentSettings());
    } catch (e) {
      debugLog('AutoDownloadSettingsPage: Failed to save settings: $e');
      if (!mounted) {
        return;
      }
      setState(() {
        _restoreSettings(previousSettings);
      });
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

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: l10n?.autoDownload ?? 'Auto-Download',
        showBackButton: true,
        onBackPressed: () => Navigator.pop(context),
      ),
      body: _loadFailed
          ? N42EmptyState(
              icon: Icons.error_outline,
              title: l10n?.commonLoadFailed ?? 'Failed to load',
              buttonText: l10n?.commonRetry ?? 'Retry',
              onButtonPressed: () {
                setState(() => _loadFailed = false);
                _loadSettings();
              },
            )
          : _isLoading
          ? const SettingsSkeleton(groups: [4, 4])
          : _buildSettings(l10n),
    );
  }

  Widget _buildSettings(S? l10n) {
    SettingsSwitchRow row(
      IconData icon,
      String title,
      bool value,
      void Function(bool) apply,
    ) => SettingsSwitchRow(
      icon: icon,
      title: title,
      value: value,
      onChanged: (v) => _updateSetting(() => apply(v)),
    );
    final images = l10n?.images ?? 'Images';
    final voice = l10n?.voice ?? 'Voice';
    final video = l10n?.video ?? 'Video';
    final files = l10n?.files ?? 'Files';

    return Stack(
      children: [
        AbsorbPointer(
          absorbing: _isSaving,
          child: ListView(
            padding: settingsPagePadding(context),
            children: [
              SettingsGroup(
                title: 'Wi-Fi',
                children: [
                  row(
                    Icons.image_outlined,
                    images,
                    _wifiImages,
                    (v) => _wifiImages = v,
                  ),
                  row(Icons.mic_none, voice, _wifiVoice, (v) => _wifiVoice = v),
                  row(
                    Icons.videocam_outlined,
                    video,
                    _wifiVideo,
                    (v) => _wifiVideo = v,
                  ),
                  row(
                    Icons.description_outlined,
                    files,
                    _wifiFiles,
                    (v) => _wifiFiles = v,
                  ),
                ],
              ),
              SettingsGroup(
                title: l10n?.mobileData ?? 'Mobile Data',
                children: [
                  row(
                    Icons.image_outlined,
                    images,
                    _mobileImages,
                    (v) => _mobileImages = v,
                  ),
                  row(
                    Icons.mic_none,
                    voice,
                    _mobileVoice,
                    (v) => _mobileVoice = v,
                  ),
                  row(
                    Icons.videocam_outlined,
                    video,
                    _mobileVideo,
                    (v) => _mobileVideo = v,
                  ),
                  row(
                    Icons.description_outlined,
                    files,
                    _mobileFiles,
                    (v) => _mobileFiles = v,
                  ),
                ],
              ),
              SettingsNoteCard(
                icon: Icons.info_outline,
                title:
                    l10n?.ui3RoamingUsesMobileData ??
                    'Roaming uses Mobile Data rules',
                text: l10n?.ui3RoamingUsesMobileDataDesc ?? 'Dedicated roaming detection is not available yet, so roaming currently follows the Mobile Data auto-download settings.',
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
    );
  }
}
