import 'package:flutter/material.dart';

import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';

/// Row of a lazily built list that reads as one grouped card: only the first
/// and last rows are rounded.
class DirectoryRow extends StatelessWidget {
  final int index;
  final int count;
  final VoidCallback? onTap;
  final Widget child;

  const DirectoryRow({
    super.key,
    required this.index,
    required this.count,
    required this.child,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const corner = Radius.circular(AppDimensions.cardRadius);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.spacing),
      child: Material(
        color: context.surfaceColor,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.vertical(
          top: index == 0 ? corner : Radius.zero,
          bottom: index == count - 1 ? corner : Radius.zero,
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spacing,
              vertical: AppDimensions.spacingM,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Loading placeholder with the shape of [DirectoryRow] content.
class DirectorySkeleton extends StatelessWidget {
  const DirectorySkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final fill = AppColors.disabledBgOf(context.isDarkMode);
    Widget bar(double width) => Container(
      width: width,
      height: 14,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
    );
    return Semantics(
      label: MaterialLocalizations.of(context).refreshIndicatorSemanticLabel,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: AppDimensions.spacingS),
        itemCount: 6,
        itemBuilder: (_, index) => DirectoryRow(
          index: index,
          count: 6,
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: fill,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                ),
              ),
              const SizedBox(width: AppDimensions.spacingM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    bar(120),
                    const SizedBox(height: AppDimensions.spacingS),
                    bar(200),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
