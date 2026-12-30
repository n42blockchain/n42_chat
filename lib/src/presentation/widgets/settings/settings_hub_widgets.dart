import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_colors.dart';
import '../../../core/utils/a11y_l10n.dart';
import '../common/common_widgets.dart';
import '../common/me_style_widgets.dart';

class SettingsHubOverviewCard extends StatelessWidget {
  final String? avatarUrl;
  final String? avatarName;
  final String title;
  final String subtitle;
  final List<String> chips;

  const SettingsHubOverviewCard({
    super.key,
    this.avatarUrl,
    this.avatarName,
    required this.title,
    required this.subtitle,
    this.chips = const [],
  });

  @override
  Widget build(BuildContext context) {
    final titleColor = context.textPrimary;
    final subtitleColor = context.textSecondary;

    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacing),
      decoration: chatCardDecoration(context),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          N42Avatar(
            imageUrl: avatarUrl,
            name: avatarName ?? title,
            size: 56,
            borderRadius: AppDimensions.cardRadius,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.headlineMedium.copyWith(
                    color: titleColor,
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingXS),
                Text(
                  subtitle,
                  style: AppTextStyles.listSubtitle.copyWith(
                    color: subtitleColor,
                  ),
                ),
                if (chips.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: chips
                        .map((chip) => SettingsHubChip(label: chip))
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Page padding of the settings pages. Includes the bottom safe area, which
/// a ListView with an explicit padding does not add by itself.
EdgeInsets settingsPagePadding(BuildContext context) => EdgeInsets.fromLTRB(
  AppDimensions.spacing,
  AppDimensions.spacingM,
  AppDimensions.spacing,
  AppDimensions.spacingXL + MediaQuery.paddingOf(context).bottom,
);

/// Card of rows with an optional header above and note below.
class SettingsGroup extends StatelessWidget {
  final String? title;
  final String? footer;

  /// Rows without a leading icon align the hairline with their text.
  final bool hasIcons;
  final List<Widget> children;

  const SettingsGroup({
    super.key,
    this.title,
    this.footer,
    this.hasIcons = true,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.spacingXL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) SettingsSectionTitle(title!),
          meGroupCard(
            context,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  hasIcons
                      ? meDivider(context)
                      : Divider(
                          height: 1,
                          color: context.dividerThin,
                          indent: AppDimensions.spacing,
                          endIndent: AppDimensions.spacing,
                        ),
                children[i],
              ],
            ],
          ),
          if (footer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.spacing,
                AppDimensions.spacingS,
                AppDimensions.spacing,
                0,
              ),
              child: Text(
                footer!,
                style: AppTextStyles.listSubtitle.copyWith(
                  color: context.textSecondary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class SettingsSectionTitle extends StatelessWidget {
  final String title;

  const SettingsSectionTitle(this.title, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.spacing,
        0,
        AppDimensions.spacing,
        AppDimensions.spacingS,
      ),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: AppTextStyles.sectionHeader.copyWith(
            color: context.textSecondary,
          ),
        ),
      ),
    );
  }
}

/// Navigation or action row. [value] sits at the end of the row and moves
/// below the title at large text sizes so that neither is cut off.
class SettingsRow extends StatelessWidget {
  final IconData? icon;
  final Widget? leading;
  final String title;
  final String? subtitle;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool destructive;

  const SettingsRow({
    super.key,
    this.icon,
    this.leading,
    required this.title,
    this.subtitle,
    this.value,
    this.trailing,
    this.onTap,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final secondary = AppTextStyles.listSubtitle.copyWith(
      color: context.textSecondary,
    );
    final inlineValue =
        value != null && MediaQuery.textScalerOf(context).scale(10) <= 11.5;
    final below = [
      if (value != null && !inlineValue) value!,
      ?subtitle,
    ].join('\n');

    return ListTile(
      minTileHeight: 56,
      leading:
          leading ??
          (icon == null
              ? null
              : meIconBox(
                  context,
                  icon!,
                  color: destructive ? AppColors.error : null,
                )),
      title: Text(
        title,
        style: AppTextStyles.listTitle.copyWith(
          color: destructive
              ? AppColors.errorTextOf(context)
              : context.textPrimary,
        ),
      ),
      subtitle: below.isEmpty ? null : Text(below, style: secondary),
      trailing:
          trailing ??
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (inlineValue)
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width * 0.36,
                  ),
                  child: Text(
                    value!,
                    textAlign: TextAlign.end,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: context.textSecondary,
                    ),
                  ),
                ),
              const SizedBox(width: AppDimensions.spacingXS),
              Icon(AppIcons.chevron, color: context.textSecondary, size: 20),
            ],
          ),
      onTap: onTap,
    );
  }
}

/// Switch row; the whole row toggles and reads as one control.
class SettingsSwitchRow extends StatelessWidget {
  final IconData? icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  const SettingsSwitchRow({
    super.key,
    this.icon,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      secondary: icon == null ? null : meIconBox(context, icon!),
      title: Text(
        title,
        style: AppTextStyles.listTitle.copyWith(color: context.textPrimary),
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: AppTextStyles.listSubtitle.copyWith(
                color: context.textSecondary,
              ),
            ),
      value: value,
      onChanged: onChanged,
      activeTrackColor: AppColors.primaryOf(context),
    );
  }
}

/// One option of a single-choice list.
class SettingsChoiceRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final TextStyle? titleStyle;
  final bool selected;
  final VoidCallback onTap;

  const SettingsChoiceRow({
    super.key,
    required this.title,
    this.subtitle,
    this.titleStyle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      child: ListTile(
        minTileHeight: 52,
        title: Text(
          title,
          style: (titleStyle ?? AppTextStyles.listTitle).copyWith(
            color: context.textPrimary,
          ),
        ),
        subtitle: subtitle == null
            ? null
            : Text(
                subtitle!,
                style: AppTextStyles.listSubtitle.copyWith(
                  color: context.textSecondary,
                ),
              ),
        trailing: selected
            ? Icon(Icons.check_rounded, color: AppColors.primaryOf(context))
            : null,
        onTap: onTap,
      ),
    );
  }
}

/// Loading placeholder with the shape of [SettingsGroup]s; one entry in
/// [groups] per card, holding its number of rows.
class SettingsSkeleton extends StatelessWidget {
  final List<int> groups;

  const SettingsSkeleton({super.key, this.groups = const [1, 3, 4]});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.placeholderOf(context.isDarkMode);
    Widget bar(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppDimensions.radiusS),
      ),
    );

    return Semantics(
      label: S.of(context)?.commonLoading ?? 'Loading...',
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: settingsPagePadding(context),
        children: [
          for (final rows in groups)
            SettingsGroup(
              children: [
                for (var i = 0; i < rows; i++)
                  SizedBox(
                    height: 64,
                    child: Row(
                      children: [
                        const SizedBox(width: AppDimensions.spacing),
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(
                              AppDimensions.radiusL,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppDimensions.spacingM),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            bar(120, 14),
                            const SizedBox(height: AppDimensions.spacingS),
                            bar(180, 10),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Form page: scrolling fields with the primary action pinned below them,
/// above the keyboard and the safe area. The action sits in the scaffold's
/// bottom bar, so a snack bar appears above it instead of covering it.
class SettingsFormPage extends StatelessWidget {
  final String title;
  final VoidCallback? onBackPressed;
  final List<Widget> children;
  final Widget? action;

  const SettingsFormPage({
    super.key,
    required this.title,
    this.onBackPressed,
    required this.children,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: title,
        showBackButton: true,
        onBackPressed: onBackPressed ?? () => Navigator.pop(context),
      ),
      body: SingleChildScrollView(
        padding: mePagePadding,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
      bottomNavigationBar: action == null
          ? null
          : Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: SafeArea(
                top: false,
                minimum: const EdgeInsets.fromLTRB(
                  AppDimensions.spacing,
                  AppDimensions.spacingS,
                  AppDimensions.spacing,
                  AppDimensions.spacing,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [action!],
                ),
              ),
            ),
    );
  }
}

/// Labelled text field used by the account forms.
class SettingsTextField extends StatelessWidget {
  final String label;
  final String? helper;
  final String hint;
  final IconData icon;
  final TextEditingController controller;
  final bool obscureText;

  /// Shows a visibility button when set.
  final VoidCallback? onToggleObscure;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final bool plainInput;
  final ValueChanged<String>? onFieldSubmitted;
  final FormFieldValidator<String>? validator;

  const SettingsTextField({
    super.key,
    required this.label,
    this.helper,
    required this.hint,
    required this.icon,
    required this.controller,
    this.obscureText = false,
    this.onToggleObscure,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.plainInput = false,
    this.onFieldSubmitted,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    final secondary = context.textSecondary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSectionTitle(label),
        TextFormField(
          controller: controller,
          style: AppTextStyles.input.copyWith(color: context.textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTextStyles.input.copyWith(color: secondary),
            helperText: helper,
            helperMaxLines: 4,
            helperStyle: AppTextStyles.listSubtitle.copyWith(color: secondary),
            errorMaxLines: 3,
            fillColor: context.surfaceColor,
            prefixIcon: Icon(icon, color: secondary),
            suffixIcon: onToggleObscure == null
                ? null
                : IconButton(
                    tooltip: obscureText
                        ? A11yL10n.of(context).showPassword
                        : A11yL10n.of(context).hidePassword,
                    icon: Icon(
                      obscureText ? Icons.visibility_off : Icons.visibility,
                      color: secondary,
                    ),
                    onPressed: onToggleObscure,
                  ),
          ),
          obscureText: obscureText,
          keyboardType: keyboardType,
          autocorrect: !plainInput && !obscureText,
          enableSuggestions: !plainInput && !obscureText,
          textInputAction: textInputAction,
          onFieldSubmitted: onFieldSubmitted,
          validator: validator,
        ),
        const SizedBox(height: AppDimensions.spacing),
      ],
    );
  }
}

/// Quiet explanatory card; [title] is optional.
class SettingsNoteCard extends StatelessWidget {
  final IconData icon;
  final String? title;
  final String text;

  const SettingsNoteCard({
    super.key,
    required this.icon,
    this.title,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacing),
      decoration: chatCardDecoration(context),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primaryOf(context), size: 20),
          const SizedBox(width: AppDimensions.spacingM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                      color: context.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spacingXS),
                ],
                Text(
                  text,
                  style: AppTextStyles.listSubtitle.copyWith(
                    color: context.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SettingsHubChip extends StatelessWidget {
  final String label;

  const SettingsHubChip({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    final primary = AppColors.primaryOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: ChatColors.of(context).brandTintSoft(primary),
        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
      ),
      child: Text(
        label,
        style: AppTextStyles.caption.copyWith(
          fontWeight: FontWeight.w500,
          color: AppColors.primaryOnTintOf(context),
        ),
      ),
    );
  }
}
