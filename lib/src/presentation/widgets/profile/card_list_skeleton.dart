import 'package:flutter/material.dart';

import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/chat_card_decoration.dart';

/// Still placeholder shaped like a list of cards, shown while the first page
/// of data loads.
class CardListSkeleton extends StatelessWidget {
  const CardListSkeleton({super.key, this.itemCount = 3, this.lines = 3});

  final int itemCount;
  final int lines;

  @override
  Widget build(BuildContext context) {
    final fill = AppColors.placeholderOf(context.isDarkMode);
    return ExcludeSemantics(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppDimensions.spacing),
        itemCount: itemCount,
        separatorBuilder: (_, _) =>
            const SizedBox(height: AppDimensions.spacingM),
        itemBuilder: (context, _) => Container(
          padding: const EdgeInsets.all(AppDimensions.spacing),
          decoration: chatCardDecoration(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var line = 0; line < lines; line++)
                FractionallySizedBox(
                  widthFactor: line == 0 ? 0.4 : (line.isOdd ? 0.9 : 0.6),
                  child: Container(
                    height: AppDimensions.spacing,
                    margin: const EdgeInsets.symmetric(
                      vertical: AppDimensions.spacingXS,
                    ),
                    decoration: BoxDecoration(
                      color: fill,
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusS,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
