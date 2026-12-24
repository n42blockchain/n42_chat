import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/me_style_widgets.dart';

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
        padding: mePagePadding,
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
                    color: AppColors.primaryOf(context),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(Icons.chat, color: Colors.white, size: 48),
                ),
                const SizedBox(height: 16),
                Text(
                  appName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 24,
                    height: 1.3,
                    fontWeight: FontWeight.bold,
                    color: context.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                if (version.isNotEmpty)
                  Text(
                    l10n?.settingsVersionInfo(version) ?? 'Version $version',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.3,
                      color: context.textSecondary,
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: AppDimensions.spacingXL),

          // 检查更新
          if (onCheckUpdate != null) ...[
            meGroupCard(
              context,
              children: [
                meMenuItem(
                  context,
                  icon: Icons.system_update_outlined,
                  title: l10n?.settingsCheckForUpdates ?? 'Check for Updates',
                  onTap: onCheckUpdate,
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.spacingM),
          ],

          // 链接列表
          if (links.isNotEmpty)
            meGroupCard(
              context,
              children: [
                for (var i = 0; i < links.length; i++) ...[
                  if (i > 0) meDivider(context),
                  meMenuItem(
                    context,
                    icon: links[i].$1,
                    title: links[i].$2,
                    onTap: links[i].$3,
                  ),
                ],
              ],
            ),

          const SizedBox(height: AppDimensions.spacingXL),

          // 技术说明
          Center(
            child: Column(
              children: [
                Text(
                  l10n?.settingsBuiltOnMatrix ?? 'Built on Matrix Protocol',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.3,
                    color: context.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '© 2024 N42. All rights reserved.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.3,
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
