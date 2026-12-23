import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_dimensions.dart';
import 'app_text_styles.dart';

/// Keep the host's palette, typography, spacing and control themes intact.
/// Chat-specific colors belong to message content, not navigation or forms.
/// Card/dialog elevation follows the V3 `elevCard` rule so chat surfaces
/// match the host app (light: shadow without outline; dark: 1px border).
ThemeData buildChatAppearanceTheme(
  ThemeData base, {
  TextScaler textScaler = TextScaler.noScaling,
}) {
  final isDark = base.brightness == Brightness.dark;
  return base.copyWith(
    appBarTheme: base.appBarTheme.copyWith(
      centerTitle: true,
      toolbarHeight: math.max(44, textScaler.scale(17) * 22 / 17 + 12),
      titleTextStyle: AppTextStyles.headlineSmall.copyWith(
        color: base.colorScheme.onSurface,
      ),
    ),
    cardTheme: base.cardTheme.copyWith(
      surfaceTintColor: Colors.transparent,
      elevation: isDark ? 0 : 2,
      shadowColor: isDark ? Colors.transparent : AppColors.cardShadow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        side: isDark ? BorderSide(color: base.dividerColor) : BorderSide.none,
      ),
    ),
    dialogTheme: base.dialogTheme.copyWith(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
      ),
    ),
    bottomSheetTheme: base.bottomSheetTheme.copyWith(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.dialogRadius),
        ),
      ),
    ),
    materialTapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.standard,
  );
}

/// Compose the chat preference with the OS scaler without reducing or capping
/// accessibility sizes. Calling the parent at each size preserves nonlinear
/// scaling on platforms that provide it.
class ChatPreferenceTextScaler extends TextScaler {
  const ChatPreferenceTextScaler(this.parent, this.factor);

  final TextScaler parent;
  final double factor;

  @override
  double scale(double fontSize) => parent.scale(fontSize) * factor;

  @override
  double get textScaleFactor => parent.scale(14) / 14 * factor;

  @override
  bool operator ==(Object other) =>
      other is ChatPreferenceTextScaler &&
      other.parent == parent &&
      other.factor == factor;

  @override
  int get hashCode => Object.hash(parent, factor);
}
