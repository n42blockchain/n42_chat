import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/services/translation_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../data/datasources/local/preferences_datasource.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/me_style_widgets.dart';
import '../../widgets/profile/card_list_skeleton.dart';
import '../../../core/utils/debug_log.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';

/// WeChat 风格翻译设置页面
class TranslationSettingsPage extends StatefulWidget {
  /// 翻译设置变化回调（通知 ChatBloc）
  final void Function(
    bool autoTranslate,
    String targetLanguage,
    bool smartReplyTranslate,
  )?
  onSettingsChanged;

  const TranslationSettingsPage({super.key, this.onSettingsChanged});

  @override
  State<TranslationSettingsPage> createState() =>
      _TranslationSettingsPageState();
}

class _TranslationSettingsPageState extends State<TranslationSettingsPage> {
  bool _autoTranslate = false;
  String _targetLanguage = 'en';
  bool _smartReplyTranslate = false;
  bool _isLoading = true;
  bool _loadFailed = false;
  bool _isSaving = false;

  static const _supportedLanguages = [
    TranslationLanguage(code: 'ar', name: 'Arabic', localizedName: 'العربية'),
    TranslationLanguage(code: 'bn', name: 'Bengali', localizedName: 'বাংলা'),
    TranslationLanguage(code: 'cs', name: 'Czech', localizedName: 'Čeština'),
    TranslationLanguage(code: 'de', name: 'German', localizedName: 'Deutsch'),
    TranslationLanguage(code: 'en', name: 'English', localizedName: 'English'),
    TranslationLanguage(code: 'es', name: 'Spanish', localizedName: 'Español'),
    TranslationLanguage(code: 'fr', name: 'French', localizedName: 'Français'),
    TranslationLanguage(code: 'hi', name: 'Hindi', localizedName: 'हिन्दी'),
    TranslationLanguage(
      code: 'id',
      name: 'Indonesian',
      localizedName: 'Bahasa Indonesia',
    ),
    TranslationLanguage(code: 'it', name: 'Italian', localizedName: 'Italiano'),
    TranslationLanguage(code: 'ja', name: 'Japanese', localizedName: '日本語'),
    TranslationLanguage(code: 'ko', name: 'Korean', localizedName: '한국어'),
    TranslationLanguage(code: 'mr', name: 'Marathi', localizedName: 'मराठी'),
    TranslationLanguage(code: 'pl', name: 'Polish', localizedName: 'Polski'),
    TranslationLanguage(
      code: 'pt',
      name: 'Portuguese',
      localizedName: 'Português',
    ),
    TranslationLanguage(code: 'ru', name: 'Russian', localizedName: 'Русский'),
    TranslationLanguage(
      code: 'sw',
      name: 'Swahili',
      localizedName: 'Kiswahili',
    ),
    TranslationLanguage(code: 'ta', name: 'Tamil', localizedName: 'தமிழ்'),
    TranslationLanguage(code: 'te', name: 'Telugu', localizedName: 'తెలుగు'),
    TranslationLanguage(code: 'tr', name: 'Turkish', localizedName: 'Türkçe'),
    TranslationLanguage(
      code: 'uk',
      name: 'Ukrainian',
      localizedName: 'Українська',
    ),
    TranslationLanguage(code: 'ur', name: 'Urdu', localizedName: 'اردو'),
    TranslationLanguage(
      code: 'vi',
      name: 'Vietnamese',
      localizedName: 'Tiếng Việt',
    ),
    TranslationLanguage(
      code: 'zh_TW',
      name: 'Traditional Chinese',
      localizedName: '繁體中文',
    ),
  ];

  static String _normalizeTargetLanguage(String code) {
    return normalizeTranslationLanguageCode(code);
  }

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final storage = getIt<PreferencesDataSource>();
      final settings = await storage.getTranslationSettings();
      if (mounted) {
        setState(() {
          _autoTranslate = settings?['autoTranslate'] as bool? ?? false;
          _targetLanguage = _normalizeTargetLanguage(
            settings?['defaultTargetLanguage'] as String? ??
                getDeviceLanguageCode(),
          );
          _smartReplyTranslate =
              settings?['smartReplyTranslate'] as bool? ?? false;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugLog('TranslationSettingsPage: Failed to load: $e');
      // Showing defaults here would let the next switch overwrite the stored
      // settings with them.
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadFailed = true;
        });
      }
    }
  }

  Future<bool> _saveSettings() async {
    try {
      final storage = getIt<PreferencesDataSource>();
      await storage.saveTranslationSettings(
        autoTranslate: _autoTranslate,
        defaultTargetLanguage: _normalizeTargetLanguage(_targetLanguage),
        smartReplyTranslate: _smartReplyTranslate,
      );
      widget.onSettingsChanged?.call(
        _autoTranslate,
        _targetLanguage,
        _smartReplyTranslate,
      );
      return true;
    } catch (e) {
      debugLog('TranslationSettingsPage: Failed to save: $e');
      return false;
    }
  }

  Future<void> _applySettingsUpdate({
    required bool autoTranslate,
    required String targetLanguage,
    required bool smartReplyTranslate,
  }) async {
    if (_isSaving) {
      return;
    }

    final previousAutoTranslate = _autoTranslate;
    final previousTargetLanguage = _targetLanguage;
    final previousSmartReplyTranslate = _smartReplyTranslate;
    final messenger = ScaffoldMessenger.of(context);
    final saveFailedMessage = S.of(context)?.commonSaveFailed ?? 'Save failed';

    setState(() {
      _isSaving = true;
      _autoTranslate = autoTranslate;
      _targetLanguage = targetLanguage;
      _smartReplyTranslate = smartReplyTranslate;
    });

    final success = await _saveSettings();
    if (!mounted) {
      return;
    }

    if (!success) {
      setState(() {
        _autoTranslate = previousAutoTranslate;
        _targetLanguage = previousTargetLanguage;
        _smartReplyTranslate = previousSmartReplyTranslate;
      });
      messenger.showSnackBar(
        SnackBar(
          content: Text(saveFailedMessage),
          backgroundColor: AppColors.errorFill,
        ),
      );
    }

    setState(() {
      _isSaving = false;
    });
  }

  void _showLanguagePicker() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.7,
      ),
      builder: (ctx) => Material(
        // Material (not a decorated Container) keeps the ListTile ink visible.
        color: context.surfaceColor,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppDimensions.dialogRadius),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.symmetric(
                  vertical: AppDimensions.spacingM,
                ),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.dividerColor,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusXS),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppDimensions.spacing),
                child: Text(
                  S.of(context)?.settingsTranslateTextTo ?? 'Translate text to',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.headlineSmall.copyWith(
                    color: context.textPrimary,
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: _supportedLanguages.length,
                  itemBuilder: (ctx, index) {
                    final lang = _supportedLanguages[index];
                    final isSelected = lang.code == _targetLanguage;
                    return ListTile(
                      title: Text(
                        lang.localizedName,
                        style: AppTextStyles.bodyLarge.copyWith(
                          color: context.textPrimary,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                      subtitle: Text(
                        lang.name,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: context.textSecondary,
                        ),
                      ),
                      trailing: isSelected
                          ? Icon(
                              Icons.check_rounded,
                              color: AppColors.primaryOf(context),
                            )
                          : null,
                      onTap: _isSaving
                          ? null
                          : () {
                              Navigator.pop(ctx);
                              _applySettingsUpdate(
                                autoTranslate: _autoTranslate,
                                targetLanguage: lang.code,
                                smartReplyTranslate: _smartReplyTranslate,
                              );
                            },
                    );
                  },
                ),
              ),
              const SizedBox(height: AppDimensions.spacing),
            ],
          ),
        ),
      ),
    );
  }

  String _getLanguageDisplayName(String code) {
    for (final lang in _supportedLanguages) {
      if (lang.code == _normalizeTargetLanguage(code)) {
        return lang.localizedName;
      }
    }
    return code;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: l10n?.settingsTranslation ?? 'Translation',
        showBackButton: true,
        onBackPressed: () => Navigator.pop(context),
      ),
      body: _isLoading
          ? Semantics(
              label: l10n?.commonLoading ?? 'Loading...',
              child: const CardListSkeleton(lines: 1),
            )
          : _loadFailed
          ? N42EmptyState(
              icon: Icons.cloud_off_outlined,
              iconSize: 64,
              title: l10n?.commonLoadFailed ?? 'Failed to load',
              buttonText: l10n?.commonRetry ?? 'Retry',
              onButtonPressed: () {
                setState(() {
                  _isLoading = true;
                  _loadFailed = false;
                });
                _loadSettings();
              },
            )
          : _buildSettings(l10n),
    );
  }

  Widget _buildSettings(S? l10n) {
    return ListView(
      padding: mePagePadding,
      children: [
        meGroupCard(
          context,
          children: [
            InkWell(
              onTap: _isSaving ? null : _showLanguagePicker,
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.spacing),
                child: Row(
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.sizeOf(context).width * 0.45,
                      ),
                      child: Text(
                        l10n?.settingsTranslateTextTo ?? 'Translate text to',
                        style: AppTextStyles.bodyLarge.copyWith(
                          color: context.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.spacingM),
                    Expanded(
                      child: Text(
                        _getLanguageDisplayName(_targetLanguage),
                        textAlign: TextAlign.end,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: context.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.spacingXS),
                    Icon(AppIcons.chevron, color: context.textTertiary),
                  ],
                ),
              ),
            ),
          ],
        ),
        _buildNote(
          l10n?.settingsTranslateDescription ??
              'Select the language you want messages to be translated into.',
        ),
        _buildSwitch(
          title:
              l10n?.settingsAutoTranslate ?? 'Auto-translate received messages',
          value: _autoTranslate,
          onChanged: (value) => _applySettingsUpdate(
            autoTranslate: value,
            targetLanguage: _targetLanguage,
            smartReplyTranslate: _smartReplyTranslate,
          ),
        ),
        _buildNote(
          l10n?.settingsAutoTranslateDescription ?? 'Automatically translate messages received in chat to your selected language.',
        ),
        _buildSwitch(
          title: l10n?.ui3SmartReplyTranslation ?? 'Smart reply translation',
          value: _smartReplyTranslate,
          onChanged: (value) => _applySettingsUpdate(
            autoTranslate: _autoTranslate,
            targetLanguage: _targetLanguage,
            smartReplyTranslate: value,
          ),
        ),
        _buildNote(
          l10n?.ui3SmartReplyTranslationDesc ?? "Automatically translate your messages to match the recipient's language before sending.",
        ),
      ],
    );
  }

  /// The whole row toggles, and screen readers get title and state together.
  Widget _buildSwitch({
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return meGroupCard(
      context,
      children: [
        SwitchListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spacing,
          ),
          title: Text(
            title,
            style: AppTextStyles.bodyLarge.copyWith(color: context.textPrimary),
          ),
          value: value,
          onChanged: _isSaving ? null : onChanged,
          activeTrackColor: AppColors.primaryOf(context),
        ),
      ],
    );
  }

  Widget _buildNote(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.spacing,
        AppDimensions.spacingS,
        AppDimensions.spacing,
        AppDimensions.spacingXL,
      ),
      child: Text(
        text,
        style: AppTextStyles.bodySmall.copyWith(color: context.textSecondary),
      ),
    );
  }
}
