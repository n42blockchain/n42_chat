import 'package:flutter/material.dart';

import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_colors.dart';
import '../../../domain/entities/contact_entity.dart';
import '../../widgets/common/common_widgets.dart';

/// 联系人列表项
class ContactTile extends StatelessWidget {
  final ContactEntity contact;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool showOnlineStatus;
  final Widget? trailing;

  /// 置于 meGroupCard 内时使用透明 Material，避免双层背景遮挡圆角与墨迹。
  final bool transparentBackground;

  const ContactTile({
    super.key,
    required this.contact,
    this.onTap,
    this.onLongPress,
    this.showOnlineStatus = true,
    this.trailing,
    this.transparentBackground = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: transparentBackground ? Colors.transparent : context.surfaceColor,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spacing,
            vertical: AppDimensions.spacingM,
          ),
          child: Row(
            children: [
              // 头像
              Stack(
                children: [
                  N42Avatar(
                    imageUrl: contact.avatarUrl,
                    name: contact.effectiveDisplayName,
                    size: AppDimensions.avatarSizeConversation,
                  ),
                  // 在线状态指示器
                  if (showOnlineStatus && contact.isOnline)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: AppColors.success,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: context.surfaceColor,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(width: AppDimensions.spacingM),

              // 名称和状态
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 显示名称
                    Text(
                      contact.effectiveDisplayName,
                      style: AppTextStyles.bodyLarge.copyWith(
                        fontWeight: FontWeight.w500,
                        color: context.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),

                    // 状态消息或最后活跃时间
                    if (contact.statusMessage?.isNotEmpty == true ||
                        (!contact.isOnline &&
                            contact.formattedLastActive.isNotEmpty))
                      const SizedBox(height: AppDimensions.spacingXS),

                    if (contact.statusMessage?.isNotEmpty == true)
                      Text(
                        contact.statusMessage!,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: context.textSupporting,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      )
                    else if (!contact.isOnline &&
                        contact.formattedLastActive.isNotEmpty)
                      Text(
                        contact.formattedLastActive,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: context.textSupporting,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),

              if (contact.isStarred)
                Padding(
                  padding: const EdgeInsets.only(right: AppDimensions.spacingS),
                  child: Icon(
                    Icons.star,
                    size: AppDimensions.iconSizeSmall,
                    // warning orange is 2.2:1 on white; icons need 3:1.
                    color: ChatColors.of(context).warningText,
                  ),
                ),
              // 右侧附加内容
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}

/// 简单联系人列表项（仅头像和名称）
class SimpleContactTile extends StatelessWidget {
  final ContactEntity contact;
  final VoidCallback? onTap;
  final bool selected;

  const SimpleContactTile({
    super.key,
    required this.contact,
    this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    return Semantics(
      label: contact.effectiveDisplayName,
      checked: selected,
      enabled: onTap != null,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected
            ? (isDark
                  ? AppColors.primaryDark.withValues(alpha: 0.2)
                  : AppColors.primaryOf(context).withValues(alpha: 0.1))
            : context.surfaceColor,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spacing,
              vertical: AppDimensions.spacingM,
            ),
            child: Row(
              children: [
                N42Avatar(
                  imageUrl: contact.avatarUrl,
                  name: contact.effectiveDisplayName,
                  size: AppDimensions.avatarSizeChat,
                ),
                const SizedBox(width: AppDimensions.spacingM),
                Expanded(
                  child: Text(
                    contact.effectiveDisplayName,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: context.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (selected)
                  Icon(
                    Icons.check_circle,
                    color: AppColors.primaryOf(context),
                    size: 24,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
