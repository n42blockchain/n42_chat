import 'package:flutter/material.dart';

import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/theme/chat_colors.dart';

/// Me 主页的 V3 卡片/列表项模板，供 Me 子树二/三/四级页面复用：
/// - 分组卡片：16pt 圆角，亮色无描边 + y2/blur8/8% 阴影，暗色 1px 边框；
/// - 图标：40×40 主色浅底圆角盒 + 20pt 主色图标；
/// - 分隔线：dividerThin，与标题左边缘对齐。

/// 包裹一组列表项的 V3 卡片（自动裁剪圆角）。
Widget meGroupCard(BuildContext context, {required List<Widget> children}) {
  return Container(
    decoration: chatCardDecoration(context),
    clipBehavior: Clip.antiAlias,
    // 内层透明 Material 为 ListTile / InkWell 提供水波纹层，
    // 避免被外层 DecoratedBox 的背景色遮挡而触发 Flutter 断言。
    child: Material(
      color: Colors.transparent,
      child: Column(mainAxisSize: MainAxisSize.min, children: children),
    ),
  );
}

/// 与 Me 主页一致的 56pt 菜单项。
Widget meMenuItem(
  BuildContext context, {
  required IconData icon,
  required String title,
  String? subtitle,
  Widget? trailing,
  Color? iconColor,
  VoidCallback? onTap,
  bool enabled = true,
  bool showChevron = true,
}) {
  final effectiveColor = iconColor ?? AppColors.primaryOf(context);
  final iconTint = ChatColors.of(context).brandTintSoft(effectiveColor);
  final titleStyle = Theme.of(context).textTheme.bodyLarge
      ?.copyWith(fontSize: 17, height: 22 / 17, color: context.textPrimary);

  return Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: enabled ? onTap : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spacing,
            vertical: AppDimensions.spacingS,
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconTint,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                ),
                child: Icon(icon, color: effectiveColor, size: 20),
              ),
              const SizedBox(width: AppDimensions.spacingM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: titleStyle),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.3,
                          color: context.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: AppDimensions.spacingS),
                trailing,
              ],
              if (showChevron)
                Icon(AppIcons.chevron, color: context.textSecondary, size: 20),
            ],
          ),
        ),
      ),
    ),
  );
}

/// 与标题左边缘对齐的细分隔线。
Widget meDivider(
  BuildContext context, {
  double indent = 68,
  double endIndent = AppDimensions.spacing,
}) {
  return Divider(
    height: 1,
    color: context.dividerThin,
    indent: indent,
    endIndent: endIndent,
  );
}

/// 分组标题。
Widget meSectionTitle(BuildContext context, String title) {
  return Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppDimensions.spacing,
      vertical: AppDimensions.spacingS,
    ),
    child: Text(
      title,
      style: TextStyle(
        fontSize: 13,
        color: context.textSecondary,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

/// Me 子树的统一页面 ListView 内边距（16 / 12 / 16 / 24）。
EdgeInsets get mePagePadding => const EdgeInsets.fromLTRB(
  AppDimensions.spacing,
  AppDimensions.spacingM,
  AppDimensions.spacing,
  AppDimensions.spacingXL,
);

/// 40×40 主色浅底图标盒 + 20pt 主色图标。
Widget meIconBox(BuildContext context, IconData icon, {Color? color}) {
  final effectiveColor = color ?? AppColors.primaryOf(context);
  return Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(
      color: ChatColors.of(context).brandTintSoft(effectiveColor),
      borderRadius: BorderRadius.circular(AppDimensions.radiusL),
    ),
    child: Icon(icon, color: effectiveColor, size: 20),
  );
}

/// Me 主页同款红色计数徽标。
Widget meBadge(String label) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: AppColors.errorFill,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.clip,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 12,
        height: 1.0,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

/// 带 40×40 主色浅底图标盒与 Switch 的 Me 风格设置项。
Widget meSwitchMenuItem(
  BuildContext context, {
  required IconData icon,
  required String title,
  String? subtitle,
  required bool value,
  required ValueChanged<bool> onChanged,
  bool enabled = true,
}) {
  final titleStyle = Theme.of(context).textTheme.bodyLarge
      ?.copyWith(fontSize: 17, height: 22 / 17, color: context.textPrimary);

  return MergeSemantics(
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? () => onChanged(!value) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spacing,
            vertical: AppDimensions.spacingS,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Row(
              children: [
                meIconBox(context, icon),
                const SizedBox(width: AppDimensions.spacingM),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(title, style: titleStyle),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.3,
                            color: context.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AppDimensions.spacingS),
                Switch(
                  value: value,
                  onChanged: enabled ? onChanged : null,
                  activeThumbColor: AppColors.primaryOf(context),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
