import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_dimensions.dart';

/// Card decoration matching the host AppCard (V4): surface tone separates it
/// from the page, never a shadow; dark mode adds a 1px border.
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
  return BoxDecoration(
    color: color ?? AppColors.surfaceOf(isDark),
    borderRadius: BorderRadius.circular(radius ?? AppDimensions.cardRadius),
    border: showBorder ? Border.all(color: AppColors.dividerOf(isDark)) : null,
  );
}

/// Round version of [chatCardDecoration] for avatars and entry icons.
BoxDecoration chatCircleDecoration(BuildContext context, {Color? color}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return BoxDecoration(
    color: color ?? AppColors.surfaceOf(isDark),
    shape: BoxShape.circle,
    border: isDark ? Border.all(color: AppColors.dividerOf(isDark)) : null,
  );
}
