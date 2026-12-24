import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/settings/settings_hub_widgets.dart';

/// 关于页面
class AboutPage extends StatelessWidget {
  final String appName;
  final String version;
  final String? buildNumber;
  final VoidCallback? onCheckUpdate;
  final VoidCallback? onPrivacyPolicy;
  final VoidCallback? onTermsOfService;
  final VoidCallback? onOpenSource;
  final VoidCallback? onFeedback;

  const AboutPage({
    super.key,
    this.appName = 'N42 Chat',
    this.version = '',
    this.buildNumber,
    this.onCheckUpdate,
    this.onPrivacyPolicy,
    this.onTermsOfService,
    this.onOpenSource,
    this.onFeedback,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    final links = <(IconData, String, VoidCallback)>[
      if (onPrivacyPolicy != null)
        (
          Icons.privacy_tip_outlined,
          l10n?.authPrivacyPolicy ?? 'Privacy Policy',
          onPrivacyPolicy!,
        ),
      if (onTermsOfService != null)
        (
          Icons.description_outlined,
          l10n?.authTermsOfService ?? 'Terms of Service',
          onTermsOfService!,
        ),
      if (onOpenSource != null)
        (
          Icons.code_outlined,
          l10n?.settingsOpenSourceLicenses ?? 'Open Source Licenses',
          onOpenSource!,
        ),
      if (onFeedback != null)
        (
          Icons.feedback_outlined,
          l10n?.settingsFeedbackAndSuggestions ?? 'Feedback & Suggestions',
          onFeedback!,
        ),
    ];

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: l10n?.settingsAbout ?? 'About',
        showBackButton: true,
        onBackPressed: () => Navigator.pop(context),
      ),
      body: ListView(
        padding: settingsPagePadding(context),
        children: [
          const SizedBox(height: AppDimensions.spacingXL),

          // App图标和名称
          Center(
            child: Column(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppColors.primaryFillOf(context),
                    borderRadius: BorderRadius.circular(
                      AppDimensions.cardRadius,
                    ),
                  ),
                  child: const Icon(Icons.chat, color: Colors.white, size: 48),
                ),
                const SizedBox(height: AppDimensions.spacing),
                Text(
                  appName,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.headlineLarge.copyWith(
                    color: context.textPrimary,
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingS),
                if (version.isNotEmpty)
                  Text(
                    l10n?.settingsVersionInfo(version) ?? 'Version $version',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: context.textSecondary,
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: AppDimensions.spacingXL),

          if (onCheckUpdate != null)
            SettingsGroup(
              children: [
                SettingsRow(
                  icon: Icons.system_update_outlined,
                  title: l10n?.settingsCheckForUpdates ?? 'Check for Updates',
                  onTap: onCheckUpdate,
                ),
              ],
            ),

          if (links.isNotEmpty)
            SettingsGroup(
              children: [
                for (final (icon, title, onTap) in links)
                  SettingsRow(icon: icon, title: title, onTap: onTap),
              ],
            ),

          // 技术说明
          Center(
            child: Column(
              children: [
                Text(
                  l10n?.settingsBuiltOnMatrix ?? 'Built on Matrix Protocol',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: context.textSecondary,
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingXS),
                Text(
                  '© 2024 N42. All rights reserved.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: context.textSecondary,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppDimensions.spacingXL),
        ],
      ),
    );
  }
}
