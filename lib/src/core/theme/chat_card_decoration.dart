import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_dimensions.dart';

/// V3 `elevCard` 卡片装饰，与宿主 AppCard 保持一致：
/// - 亮色：无描边 + `y2 / blur8 / black8%` 阴影；
/// - 暗色：1px `divider` 边框、不加阴影。
///
/// 用于聊天侧设置页、资料页、表单与提示卡，替代带彩色描边的自绘容器。
/// 聊天消息气泡、二维码取景框、头像圈等内容性图形属功能性例外，不套用本装饰。
BoxDecoration chatCardDecoration(
  BuildContext context, {
  double? radius,
  Color? color,
  bool elevated = true,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final showBorder = isDark || !elevated;
  final showShadow = elevated && !isDark;
  return BoxDecoration(
    color: color ?? AppColors.surfaceOf(isDark),
    borderRadius: BorderRadius.circular(radius ?? AppDimensions.cardRadius),
    border: showBorder ? Border.all(color: AppColors.dividerOf(isDark)) : null,
    boxShadow: showShadow
        ? [
            BoxShadow(
              color: AppColors.cardShadow.withValues(alpha: 0.08),
              offset: const Offset(0, 2),
              blurRadius: 8,
            ),
          ]
        : null,
  );
}

/// V3 `elevCard` 的圆形版本，用于圆形头像 / 入口图标：
/// 亮色无描边 + `y2 / blur8 / black8%` 阴影，暗色 1px 边框。
BoxDecoration chatCircleDecoration(BuildContext context, {Color? color}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return BoxDecoration(
    color: color ?? AppColors.surfaceOf(isDark),
    shape: BoxShape.circle,
    border: isDark ? Border.all(color: AppColors.dividerOf(isDark)) : null,
    boxShadow: isDark
        ? null
        : [
            BoxShadow(
              color: AppColors.cardShadow.withValues(alpha: 0.08),
              offset: const Offset(0, 2),
              blurRadius: 8,
            ),
          ],
  );
}
