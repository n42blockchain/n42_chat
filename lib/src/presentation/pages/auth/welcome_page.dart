import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../widgets/common/n42_button.dart';
import '../../widgets/common/n42_tap_area.dart';

/// 欢迎页面
///
/// 首次打开应用显示的欢迎/引导页面
class WelcomePage extends StatelessWidget {
  final VoidCallback? onLogin;
  final VoidCallback? onRegister;
  final VoidCallback? onBack;
  final VoidCallback? onTermsOfService;
  final VoidCallback? onPrivacyPolicy;

  const WelcomePage({
    super.key,
    this.onLogin,
    this.onRegister,
    this.onBack,
    this.onTermsOfService,
    this.onPrivacyPolicy,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey<String>('chat_welcome_page'),
      backgroundColor: context.pageBackground,
      body: SafeArea(
        child: Column(
          children: [
            _buildBackButton(context),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.spacing,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: AppDimensions.spacingXL),
                    _buildHeader(context),
                    const SizedBox(height: AppDimensions.spacingXXL),
                    _buildFeatures(context),
                    const SizedBox(height: AppDimensions.spacingS),
                  ],
                ),
              ),
            ),
            _buildFixedBottom(context),
          ],
        ),
      ),
    );
  }

  Widget _buildBackButton(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(
          left: AppDimensions.spacingS,
          top: AppDimensions.spacingS,
        ),
        child: IconButton(
          onPressed: onBack ?? () => Navigator.of(context).maybePop(),
          icon: Icon(
            AppIcons.back,
            color: context.textPrimary,
            size: AppDimensions.iconSizeSmall,
          ),
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          splashRadius: 22,
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: AppColors.primaryFillOf(context),
            borderRadius: BorderRadius.circular(AppDimensions.radiusXL),
          ),
          child: const Icon(
            Icons.chat_bubble_rounded,
            color: Colors.white,
            size: AppDimensions.spacingXXL,
          ),
        ),
        const SizedBox(height: AppDimensions.spacingXL),
        Text(
          'N42 Chat',
          style: AppTextStyles.headlineLarge.copyWith(
            fontSize: 34,
            height: 41 / 34,
            fontWeight: FontWeight.w700,
            color: context.textPrimary,
          ),
        ),
        const SizedBox(height: AppDimensions.spacingS),
        Text(
          S.of(context)?.authSecureDecentralizedChat ??
              'Secure, decentralized messaging',
          style: AppTextStyles.bodyLarge.copyWith(color: context.textSecondary),
        ),
      ],
    );
  }

  Widget _buildFeatures(BuildContext context) {
    return Column(
      children: [
        _FeatureItem(
          icon: Icons.security,
          title:
              S.of(context)?.commonEndToEndEncryption ??
              'End-to-end encryption',
          description:
              S.of(context)?.authMessagesOnlyYouCanSee ??
              'Messages visible only to you and the recipient',
        ),
        const SizedBox(height: AppDimensions.spacingL),
        _FeatureItem(
          icon: Icons.public,
          title: S.of(context)?.authDecentralized ?? 'Decentralized',
          description:
              S.of(context)?.authBasedOnMatrix ??
              'Built on the Matrix open protocol',
        ),
        const SizedBox(height: AppDimensions.spacingL),
        _FeatureItem(
          icon: Icons.account_balance_wallet,
          title: S.of(context)?.authWalletIntegration ?? 'Wallet Integration',
          description:
              S.of(context)?.authEasyCryptoTransfer ??
              'Easy cryptocurrency transfers',
        ),
      ],
    );
  }

  Widget _buildButtons(BuildContext context) {
    return Column(
      children: [
        N42Button.primary(
          key: const ValueKey<String>('chat_welcome_login'),
          text: S.of(context)?.authLogin ?? 'Log In',
          onPressed: onLogin,
        ),
        const SizedBox(height: AppDimensions.spacingS),
        SizedBox(
          width: double.infinity,
          child: TextButton(
            key: const ValueKey<String>('chat_welcome_register'),
            onPressed: onRegister,
            child: Text(S.of(context)?.authRegister ?? 'Sign Up'),
          ),
        ),
      ],
    );
  }

  Widget _buildAgreement(BuildContext context) {
    // textTertiary measured 1.56:1 on the page; links drop the alpha.
    final tertiaryColor = context.textSecondary;
    final linkColor = AppColors.primaryOnTintOf(context);
    const textStyle = AppTextStyles.bodySmall;

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          S.of(context)?.authAgreeTerms ?? 'By logging in, you agree to ',
          style: textStyle.copyWith(color: tertiaryColor),
        ),
        N42TapArea(
          onTap: onTermsOfService,
          child: Text(
            S.of(context)?.authTermsOfService ?? 'Terms of Service',
            style: textStyle.copyWith(color: linkColor),
          ),
        ),
        Text(
          ' ${S.of(context)?.authAnd ?? 'and'} ',
          style: textStyle.copyWith(color: tertiaryColor),
        ),
        N42TapArea(
          onTap: onPrivacyPolicy,
          child: Text(
            S.of(context)?.authPrivacyPolicy ?? 'Privacy Policy',
            style: textStyle.copyWith(color: linkColor),
          ),
        ),
      ],
    );
  }

  Widget _buildFixedBottom(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.spacing,
        AppDimensions.spacingS,
        AppDimensions.spacing,
        AppDimensions.spacingS,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildButtons(context),
          const SizedBox(height: AppDimensions.spacingXS),
          _buildAgreement(context),
        ],
      ),
    );
  }
}

class _FeatureItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _FeatureItem({
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, color: AppColors.primaryOf(context), size: 28),
        const SizedBox(width: AppDimensions.spacing),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTextStyles.bodyLarge.copyWith(
                  fontWeight: FontWeight.w600,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: AppTextStyles.bodySmall.copyWith(
                  color: context.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
