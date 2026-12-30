import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_text_styles.dart';
import 'me_style_widgets.dart';

const double _iconSize = 22;
const double _iconGap = 14;

/// Card of settings rows on the chat and contact detail pages. Rows are
/// separated by hairlines that start under the titles.
class DetailGroup extends StatelessWidget {
  const DetailGroup({super.key, required this.children, this.hasIcons = true});

  final List<Widget> children;
  final bool hasIcons;

  @override
  Widget build(BuildContext context) => meGroupCard(
    context,
    children: [
      for (final (index, child) in children.indexed) ...[
        if (index > 0)
          Divider(
            height: 1,
            color: context.dividerThin,
            indent:
                AppDimensions.spacing + (hasIcons ? _iconSize + _iconGap : 0),
            endIndent: AppDimensions.spacing,
          ),
        child,
      ],
    ],
  );
}

/// Title, optional value, chevron.
class DetailRow extends StatelessWidget {
  const DetailRow({
    super.key,
    required this.title,
    required this.onTap,
    this.icon,
    this.value,
    this.subtitle,
    this.trailing,
    this.destructive = false,
  });

  final IconData? icon;
  final String title;
  final String? value;
  final String? subtitle;

  /// Replaces the chevron.
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive
        ? AppColors.errorTextOf(context)
        : context.textPrimary;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        child: _RowBody(
          icon: icon,
          iconColor: destructive ? color : context.textSupporting,
          title: title,
          titleColor: color,
          subtitle: subtitle,
          children: [
            if (value case final value?) ...[
              const SizedBox(width: AppDimensions.spacingM),
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: context.textSupporting,
                  ),
                ),
              ),
            ],
            if (trailing case final trailing?) ...[
              const SizedBox(width: AppDimensions.spacingS),
              trailing,
            ] else if (onTap != null && !destructive) ...[
              const SizedBox(width: AppDimensions.spacingXS),
              Icon(
                AppIcons.chevron,
                size: AppDimensions.iconSizeSmall,
                color: context.textSecondary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Title and switch; the whole row toggles. A null [onChanged] disables it.
class DetailSwitchRow extends StatelessWidget {
  const DetailSwitchRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.icon,
    this.subtitle,
  });

  final IconData? icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        excludeFromSemantics: true,
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: _RowBody(
          icon: icon,
          iconColor: context.textSupporting,
          title: title,
          titleColor: context.textPrimary,
          subtitle: subtitle,
          children: [
            const SizedBox(width: AppDimensions.spacingM),
            Switch.adaptive(
              value: value,
              onChanged: onChanged,
              activeTrackColor: AppColors.primaryOf(context),
            ),
          ],
        ),
      ),
    ),
  );
}

class _RowBody extends StatelessWidget {
  const _RowBody({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.titleColor,
    required this.subtitle,
    required this.children,
  });

  final IconData? icon;
  final Color iconColor;
  final String title;
  final Color titleColor;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(
      minHeight: AppDimensions.contactItemHeight,
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spacing,
        vertical: AppDimensions.spacingS,
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: _iconSize, color: iconColor),
            const SizedBox(width: _iconGap),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.listTitle.copyWith(color: titleColor),
                ),
                if (subtitle case final subtitle?) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTextStyles.listSubtitle.copyWith(
                      color: context.textSupporting,
                    ),
                  ),
                ],
              ],
            ),
          ),
          ...children,
        ],
      ),
    ),
  );
}

/// One row of a card whose rows are built lazily: only the ends are rounded.
class LazyCardRow extends StatelessWidget {
  const LazyCardRow({
    super.key,
    required this.isFirst,
    required this.isLast,
    required this.child,
    this.dividerIndent = 76,
  });

  final double dividerIndent;
  final bool isFirst;
  final bool isLast;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const radius = Radius.circular(AppDimensions.radiusXL);
    final row = isLast
        ? child
        : Column(
            children: [
              child,
              Divider(
                height: 1,
                indent: dividerIndent,
                endIndent: AppDimensions.spacing,
                color: context.dividerThin,
              ),
            ],
          );
    if (!isFirst && !isLast) return row;
    return ClipRRect(
      borderRadius: BorderRadius.vertical(
        top: isFirst ? radius : Radius.zero,
        bottom: isLast ? radius : Radius.zero,
      ),
      child: row,
    );
  }
}

/// Placeholder rows shaped like a list of people, shown while one loads.
class PeopleListSkeleton extends StatelessWidget {
  const PeopleListSkeleton({super.key, this.rows = 8});

  final int rows;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.disabledBgOf(context.isDarkMode);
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
        padding: mePagePadding,
        children: [
          meGroupCard(
            context,
            children: [
              for (var i = 0; i < rows; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.spacing,
                    vertical: AppDimensions.spacingM,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: AppDimensions.avatarSizeChat,
                        height: AppDimensions.avatarSizeChat,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(
                            AppDimensions.radiusM,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppDimensions.spacingM),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          bar(i.isEven ? 132 : 96, 14),
                          const SizedBox(height: AppDimensions.spacingS),
                          bar(i.isEven ? 184 : 148, 10),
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

/// Actions fixed to the bottom of a page, above the safe area.
class DetailActionBar extends StatelessWidget {
  const DetailActionBar({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    minimum: const EdgeInsets.only(bottom: AppDimensions.spacing),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.spacing,
        AppDimensions.spacingS,
        AppDimensions.spacing,
        0,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, child) in children.indexed) ...[
            if (index > 0) const SizedBox(height: AppDimensions.spacingS),
            child,
          ],
        ],
      ),
    ),
  );
}
