import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/theme/chat_colors.dart';
import '../common/common_widgets.dart';

/// Building blocks shared by the group, community, bridge, governance and
/// points pages.

/// Skeleton shaped like the avatar rows it stands in for.
class CommunityListSkeleton extends StatelessWidget {
  const CommunityListSkeleton({super.key, this.rows = 7, this.leading = true});

  final int rows;
  final bool leading;

  @override
  Widget build(BuildContext context) {
    final fill = AppColors.disabledBgOf(context.isDarkMode);
    Widget bar(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(AppDimensions.radiusS),
      ),
    );

    return Semantics(
      label: S.of(context)?.commonLoading ?? 'Loading...',
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppDimensions.spacing),
        children: [
          DecoratedBox(
            decoration: chatCardDecoration(context),
            child: Column(
              children: [
                for (var i = 0; i < rows; i++)
                  Padding(
                    padding: const EdgeInsets.all(AppDimensions.spacing),
                    child: Row(
                      children: [
                        if (leading) ...[
                          bar(40, 40),
                          const SizedBox(width: AppDimensions.spacingM),
                        ],
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            bar(i.isEven ? 140 : 104, 16),
                            const SizedBox(height: AppDimensions.spacingS),
                            bar(i.isEven ? 88 : 168, 12),
                          ],
                        ),
                      ],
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

/// Failed load: the reason and a way to try again.
class CommunityErrorState extends StatelessWidget {
  const CommunityErrorState({super.key, this.reason, required this.onRetry});

  final String? reason;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    return N42EmptyState(
      icon: Icons.cloud_off_outlined,
      iconSize: 56,
      title: l10n?.commonLoadFailed ?? 'Failed to load',
      description:
          reason ??
          l10n?.ui3CheckNetworkRetry ??
          'Please check your network and try again',
      buttonText: l10n?.commonRetry ?? 'Retry',
      onButtonPressed: onRetry,
    );
  }
}

/// One rounded card whose rows are built lazily.
class CommunitySliverCard extends StatelessWidget {
  const CommunitySliverCard({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.dividerIndent = 68,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double dividerIndent;

  @override
  Widget build(BuildContext context) {
    const radius = Radius.circular(AppDimensions.cardRadius);
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.spacing),
      sliver: DecoratedSliver(
        decoration: chatCardDecoration(context),
        sliver: SliverList.builder(
          itemCount: itemCount,
          itemBuilder: (context, index) {
            final first = index == 0;
            final last = index == itemCount - 1;
            return Material(
              type: MaterialType.transparency,
              borderRadius: first || last
                  ? BorderRadius.vertical(
                      top: first ? radius : Radius.zero,
                      bottom: last ? radius : Radius.zero,
                    )
                  : null,
              clipBehavior: first || last ? Clip.antiAlias : Clip.none,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  itemBuilder(context, index),
                  if (!last)
                    Divider(
                      height: AppDimensions.dividerThickness,
                      thickness: AppDimensions.dividerThickness,
                      indent: dividerIndent,
                      color: context.dividerThin,
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// A list row: leading, semibold title, one supporting line, trailing.
class CommunityRow extends StatelessWidget {
  const CommunityRow({
    super.key,
    this.leading,
    required this.title,
    this.titleColor,
    this.tags = const [],
    this.subtitle,
    this.subtitleMaxLines = 1,
    this.trailing,
    this.showChevron = false,
    this.onTap,
    this.onLongPress,
  });

  final Widget? leading;
  final String title;
  final Color? titleColor;
  final List<Widget> tags;
  final String? subtitle;
  final int subtitleMaxLines;
  final Widget? trailing;
  final bool showChevron;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spacing,
            vertical: AppDimensions.spacingM,
          ),
          child: Row(
            children: [
              if (leading != null) ...[
                leading!,
                const SizedBox(width: AppDimensions.spacingM),
              ],
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.headlineSmall.copyWith(
                              color: titleColor ?? context.textPrimary,
                            ),
                          ),
                        ),
                        for (final tag in tags) ...[
                          const SizedBox(width: AppDimensions.spacingS),
                          tag,
                        ],
                      ],
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        maxLines: subtitleMaxLines,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: context.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: AppDimensions.spacingS),
                trailing!,
              ],
              if (showChevron) ...[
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
      ),
    );
  }
}

/// Small capsule label. [emphasized] uses the brand tint, otherwise neutral.
class CommunityTag extends StatelessWidget {
  const CommunityTag(this.text, {super.key, this.emphasized = false});

  final String text;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spacingS,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: emphasized
            ? ChatColors.of(context).brandTintSoft(AppColors.primaryOf(context))
            : AppColors.disabledBgOf(context.isDarkMode),
        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
      ),
      child: Text(
        text,
        maxLines: 1,
        style: AppTextStyles.caption.copyWith(
          fontWeight: FontWeight.w600,
          color: emphasized
              ? AppColors.primaryOnTintOf(context)
              : context.textSecondary,
        ),
      ),
    );
  }
}

/// Caption above a card.
class CommunitySectionTitle extends StatelessWidget {
  const CommunitySectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.spacingXL,
        AppDimensions.spacingL,
        AppDimensions.spacing,
        AppDimensions.spacingS,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                text,
                style: AppTextStyles.bodySmall.copyWith(
                  fontWeight: FontWeight.w600,
                  color: context.textSecondary,
                ),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Holds the screen's single primary action above the safe area.
class CommunityBottomBar extends StatelessWidget {
  const CommunityBottomBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: AppDimensions.spacing),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppDimensions.spacing,
          AppDimensions.spacingS,
          AppDimensions.spacing,
          0,
        ),
        child: child,
      ),
    );
  }
}

/// Single-choice filter chips in a horizontally scrolling row.
class CommunityFilterBar extends StatelessWidget {
  const CommunityFilterBar({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spacing,
          vertical: AppDimensions.spacingM,
        ),
        child: Row(
          children: [
            for (var i = 0; i < labels.length; i++) ...[
              if (i > 0) const SizedBox(width: AppDimensions.spacingS),
              ChatFilterChip(
                label: labels[i],
                selected: i == selectedIndex,
                onSelected: (_) => onSelected(i),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Text styles for list, switch, radio and checkbox tiles inside a card.
class CommunityTileTheme extends StatelessWidget {
  const CommunityTileTheme({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final text = context.textTheme;
    // Merged onto the text theme so the host font family is kept. Replaces
    // the whole tile theme: its textColor would repaint the subtitles.
    return Theme(
      data: context.theme.copyWith(
        listTileTheme: ListTileThemeData(
          iconColor: context.textSecondary,
          titleTextStyle: text.bodyLarge
              ?.merge(AppTextStyles.headlineSmall)
              .copyWith(color: context.textPrimary),
          subtitleTextStyle: text.bodyMedium
              ?.merge(AppTextStyles.bodySmall)
              .copyWith(color: context.textSecondary),
        ),
      ),
      child: child,
    );
  }
}

/// Unread counter; the number itself carries the state.
class CommunityUnreadBadge extends StatelessWidget {
  const CommunityUnreadBadge(this.count, {super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 22),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.primaryFillOf(context),
        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        textAlign: TextAlign.center,
        style: AppTextStyles.caption.copyWith(color: Colors.white),
      ),
    );
  }
}
