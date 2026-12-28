import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/chat_colors.dart';
import '../../../core/theme/app_dimensions.dart';

class AiSmartReplyBar extends StatelessWidget {
  const AiSmartReplyBar({
    super.key,
    required this.suggestions,
    this.isLoading = false,
    this.onSelect,
    this.onRefresh,
    this.onDismiss,
  });

  final List<String> suggestions;
  final bool isLoading;
  final ValueChanged<String>? onSelect;
  final VoidCallback? onRefresh;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final backgroundColor = context.surfaceColor;
    final borderColor = AppColors.brandSubtleOf(context);
    final titleColor = AppColors.textPrimaryOf(isDark);
    final subtitleColor = AppColors.textSecondaryOf(isDark);

    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border(top: BorderSide(color: borderColor, width: 0.5)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_awesome,
                size: 16,
                color: AppColors.primaryOf(context).withValues(alpha: 0.9),
              ),
              const SizedBox(width: 6),
              Text(
                S.of(context)?.aiAssistant ?? 'AI Assistant',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: titleColor,
                ),
              ),
              const SizedBox(width: AppDimensions.spacingS),
              Expanded(
                child: Text(
                  S.of(context)?.ui3AiSuggestedReplies ?? 'Suggested replies',
                  style: TextStyle(fontSize: 12, color: subtitleColor),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isLoading)
                const SizedBox(
                  width: AppDimensions.spacing,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else ...[
                IconButton(
                  icon: const Icon(Icons.refresh, size: 18),
                  splashRadius: 18,
                  tooltip: S.of(context)?.commonRetry ?? 'Retry',
                  onPressed: onRefresh,
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  splashRadius: 18,
                  tooltip: S.of(context)?.commonCancel ?? 'Cancel',
                  onPressed: onDismiss,
                ),
              ],
            ],
          ),
          const SizedBox(height: AppDimensions.spacingXS),
          if (isLoading && suggestions.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(
                S.of(context)?.ui3AiGeneratingSuggestions ??
                    'Generating suggestions...',
                style: TextStyle(fontSize: 12, color: subtitleColor),
              ),
            )
          else if (suggestions.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: suggestions
                    .map(
                      (suggestion) => Padding(
                        padding: const EdgeInsets.only(
                          right: AppDimensions.spacingS,
                        ),
                        child: ActionChip(
                          label: Text(suggestion),
                          onPressed: onSelect == null
                              ? null
                              : () => onSelect!(suggestion),
                          backgroundColor: ChatColors.of(context)
                              .brandChipTint(AppColors.primaryOf(context)),
                          labelStyle: TextStyle(
                            color: AppColors.textPrimaryOf(isDark),
                            fontSize: 13,
                          ),
                          side: BorderSide(
                            color: AppColors.primaryOf(context)
                                .withValues(alpha: 0.18),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }
}
