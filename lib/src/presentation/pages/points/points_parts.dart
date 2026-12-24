import 'package:flutter/material.dart';

import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../widgets/common/common_widgets.dart';

/// Card led by one big number. An unknown [value] shows as a dash.
class PointsNumberCard extends StatelessWidget {
  const PointsNumberCard({
    super.key,
    required this.label,
    required this.value,
    this.prefix = '',
    this.tag,
    this.child,
  });

  final String label;
  final int? value;
  final String prefix;
  final Widget? tag;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimensions.spacingL),
      decoration: chatCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: context.textSecondary,
                  ),
                ),
              ),
              ?tag,
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value == null ? '—' : '$prefix$value',
              style: AppTextStyles.headlineLarge.copyWith(
                fontSize: 44,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: context.textPrimary,
              ),
            ),
          ),
          ?child,
        ],
      ),
    );
  }
}

/// The room's configuration switches the feature off.
class PointsUnavailableState extends StatelessWidget {
  const PointsUnavailableState({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => N42EmptyState(
    icon: Icons.pause_circle_outline,
    iconSize: 56,
    title: message,
  );
}
