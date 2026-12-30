import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../n42_chat.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../domain/entities/user_profile_entity.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/settings/settings_hub_widgets.dart';
import 'chat_background_page.dart';

/// 外观设置页面
class AppearanceSettingsPage extends StatefulWidget {
  final AppearanceSettings settings;
  final FutureOr<void> Function(AppearanceSettings)? onSave;

  const AppearanceSettingsPage({
    super.key,
    required this.settings,
    this.onSave,
  });

  @override
  State<AppearanceSettingsPage> createState() => _AppearanceSettingsPageState();
}

class _AppearanceSettingsPageState extends State<AppearanceSettingsPage> {
  late AppearanceSettings _settings;
  late AppearanceSettings _savedSettings;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _settings = widget.settings;
    _savedSettings = widget.settings;
  }

  Future<void> _updateSettings(AppearanceSettings newSettings) async {
    if (!mounted || _isSaving) return;
    setState(() {
      _settings = newSettings;
      _isSaving = true;
    });
    try {
      if (widget.onSave != null) {
        await widget.onSave!(newSettings);
      } else {
        await N42Chat.applyAppearanceSettings(newSettings);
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

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: l10n?.settingsAppearance ?? 'Appearance',
        showBackButton: true,
        onBackPressed: () => Navigator.pop(context),
      ),
      body: AbsorbPointer(
        absorbing: _isSaving,
        child: ListView(
          padding: settingsPagePadding(context),
          children: [
            // Hidden while the host app controls light and dark mode, so the
            // two settings cannot disagree.
            if (!N42Chat.hostControlsAppearance) _buildThemeModeSection(l10n),
            _buildFontSizeSection(l10n),
            SettingsGroup(
              children: [
                SettingsRow(
                  icon: Icons.wallpaper,
                  title: l10n?.chatBackground ?? 'Chat Background',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ChatBackgroundPage(),
                    ),
                  ),
                ),
              ],
            ),
            _buildBubbleStyleSection(l10n),
          ],
        ),
      ),
    );
  }

  Widget _buildThemeModeSection(S? l10n) {
    Widget item(ThemeMode mode, String title, String subtitle) =>
        SettingsChoiceRow(
          title: title,
          subtitle: subtitle,
          selected: _settings.themeMode == mode,
          onTap: () => _updateSettings(_settings.copyWith(themeMode: mode)),
        );
    return SettingsGroup(
      title: l10n?.settingsDarkMode ?? 'Dark Mode',
      hasIcons: false,
      children: [
        item(
          ThemeMode.system,
          l10n?.settingsFollowSystem ?? 'Follow System',
          l10n?.settingsAutoSwitchBySystem ?? 'Auto switch by system settings',
        ),
        item(
          ThemeMode.light,
          l10n?.settingsLightMode ?? 'Light Mode',
          l10n?.settingsAlwaysUseLightTheme ?? 'Always use light theme',
        ),
        item(
          ThemeMode.dark,
          l10n?.settingsDarkModeOption ?? 'Dark Mode',
          l10n?.settingsAlwaysUseDarkTheme ?? 'Always use dark theme',
        ),
      ],
    );
  }

  static double _fontSizeToDouble(FontSize value) => switch (value) {
    FontSize.small => 14,
    FontSize.medium => 16,
    FontSize.large => 18,
    FontSize.extraLarge => 20,
  };

  static const _fontSizeValues = [
    FontSize.small,
    FontSize.medium,
    FontSize.large,
    FontSize.extraLarge,
  ];

  /// One control for the size. Its label is drawn at the chosen size, so it is
  /// also the preview.
  Widget _buildFontSizeSection(S? l10n) {
    final index = _fontSizeValues.indexOf(_settings.fontSize);
    final labels = [
      l10n?.settingsFontSizeSmall ?? 'Small',
      l10n?.settingsFontSizeStandard ?? 'Standard',
      l10n?.settingsFontSizeLarge ?? 'Large',
      l10n?.settingsFontSizeExtraLarge ?? 'Extra Large',
    ];
    Widget endLabel(FontSize size) => ExcludeSemantics(
      child: Text(
        'A',
        style: TextStyle(
          fontSize: _fontSizeToDouble(size),
          color: context.textSecondary,
        ),
      ),
    );

    return SettingsGroup(
      title: l10n?.settingsFontSize ?? 'Font Size',
      children: [
        Padding(
          padding: const EdgeInsets.all(AppDimensions.spacing),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                labels[index],
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: _fontSizeToDouble(_settings.fontSize),
                  color: context.textPrimary,
                ),
              ),
              Row(
                children: [
                  endLabel(FontSize.small),
                  Expanded(
                    child: Slider(
                      value: index.toDouble(),
                      min: 0,
                      max: 3,
                      divisions: 3,
                      label: labels[index],
                      // Announce the size name instead of a percentage.
                      semanticFormatterCallback: (value) =>
                          labels[value.round()],
                      activeColor: AppColors.primaryOf(context),
                      onChanged: (value) {
                        setState(
                          () => _settings = _settings.copyWith(
                            fontSize: _fontSizeValues[value.round()],
                          ),
                        );
                      },
                      onChangeEnd: (value) => _updateSettings(
                        _settings.copyWith(
                          fontSize: _fontSizeValues[value.round()],
                        ),
                      ),
                    ),
                  ),
                  endLabel(FontSize.extraLarge),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBubbleStyleSection(S? l10n) {
    Widget item(BubbleStyle style, String title, String subtitle) =>
        SettingsChoiceRow(
          title: title,
          subtitle: subtitle,
          selected: _settings.bubbleStyle == style,
          onTap: () => _updateSettings(_settings.copyWith(bubbleStyle: style)),
        );
    return SettingsGroup(
      title: l10n?.settingsBubbleStyle ?? 'Bubble Style',
      hasIcons: false,
      children: [
        item(
          BubbleStyle.wechat,
          l10n?.settingsBubbleStyleWechat ?? 'WeChat Style',
          l10n?.settingsBubbleStyleWechatDesc ?? 'Classic WeChat bubble style',
        ),
        item(
          BubbleStyle.modern,
          l10n?.settingsBubbleStyleModern ?? 'Modern Style',
          l10n?.settingsBubbleStyleModernDesc ?? 'Clean modern bubble style',
        ),
        item(
          BubbleStyle.classic,
          l10n?.settingsBubbleStyleClassic ?? 'Classic Style',
          l10n?.settingsBubbleStyleClassicDesc ?? 'Traditional bubble style',
        ),
      ],
    );
  }
}
