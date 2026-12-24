import 'package:flutter/material.dart';

import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';

/// V3 筛选标签：无描边胶囊，用填充色区分选中态。
///
/// 对齐宿主 `AppFilterChip`：
/// - 未选中：`AppColors.disabledBg` 中性浅底 + `textSecondary` 文字；
/// - 选中：`AppColors.primaryFillOf` 实心底 + 白字（对比度安全）。
///
/// 不使用 Material `ChoiceChip` 的默认描边与勾选图标；最小 72×44pt。
class ChatFilterChip extends StatelessWidget {
  const ChatFilterChip({
    super.key,
    required this.label,
    required this.selected,
    this.onSelected,
    this.emoji,
  });

  static const double minChipWidth = 72;

  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;

  /// 可选的前置表情图标（如贴纸分类）。
  final String? emoji;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final background = selected
        ? AppColors.primaryFillOf(context)
        : AppColors.disabledBgOf(isDark);
    final foreground = selected ? Colors.white : context.textSecondary;
    final radius = BorderRadius.circular(AppDimensions.radiusFull);

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onSelected == null ? null : () => onSelected!(!selected),
          borderRadius: radius,
          child: Ink(
            decoration: BoxDecoration(color: background, borderRadius: radius),
            // Center/Align would expand to the Wrap's maxWidth and turn every
            // chip into a full-width pill; a min-width Row keeps chips compact.
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: minChipWidth,
                minHeight: AppDimensions.buttonHeight,
                maxHeight: AppDimensions.buttonHeight,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.spacingS,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (emoji != null) ...[
                      Text(emoji!, style: const TextStyle(fontSize: 16)),
                      const SizedBox(width: AppDimensions.spacingXS),
                    ],
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: foreground,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
