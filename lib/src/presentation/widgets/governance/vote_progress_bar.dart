import 'package:flutter/material.dart';

import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_colors.dart';
import '../../../core/theme/app_dimensions.dart';

/// Voting power, shortened from a thousand on.
String formatVotingPower(double power) => power >= 1000
    ? '${(power / 1000).toStringAsFixed(1)}k'
    : power.toStringAsFixed(power == power.roundToDouble() ? 0 : 1);

/// A reusable progress bar widget for displaying vote results.
///
/// Shows the choice name, voting power with percentage, and an animated
/// progress bar. The winning choice is highlighted with the accent color.
class VoteProgressBar extends StatelessWidget {
  /// The name of the voting choice
  final String choiceName;

  /// Voting power cast for this choice
  final double voteCount;

  /// Voting power across all choices (used to calculate percentage)
  final double totalVotes;

  /// Whether this choice is the current winner
  final bool isWinner;

  /// Whether this choice is selected by the current user
  final bool isSelected;

  /// Animation duration for the progress bar width transition
  final Duration animationDuration;

  const VoteProgressBar({
    super.key,
    required this.choiceName,
    required this.voteCount,
    required this.totalVotes,
    this.isWinner = false,
    this.isSelected = false,
    this.animationDuration = const Duration(milliseconds: 300),
  });

  double get _percentage => totalVotes > 0 ? voteCount / totalVotes : 0;

  String get _percentageText => '${(_percentage * 100).toStringAsFixed(1)}%';

  @override
  Widget build(BuildContext context) {
    final barColor = isWinner
        ? AppColors.primaryOf(context)
        : isSelected
        ? AppColors.primaryOf(context).withValues(alpha: 0.5)
        : ChatColors.of(context).trackBg;

    final textColor = context.textPrimary;
    final secondaryTextColor = context.textSecondary;
    final trackColor = ChatColors.of(context).chipBg;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isSelected)
                Padding(
                  padding: const EdgeInsets.only(right: 6, top: 2),
                  child: Icon(
                    Icons.check_circle,
                    size: AppDimensions.iconSizeXSmall,
                    color: AppColors.primaryOf(context),
                  ),
                ),
              Expanded(
                child: Text(
                  choiceName,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: isWinner ? FontWeight.w600 : FontWeight.w400,
                    color: textColor,
                  ),
                ),
              ),
              const SizedBox(width: AppDimensions.spacingM),
              Text(
                _percentageText,
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  color: isWinner
                      ? AppColors.primaryOnTintOf(context)
                      : textColor,
                ),
              ),
            ],
          ),
          Text(
            '${formatVotingPower(voteCount)} VP',
            style: AppTextStyles.bodySmall.copyWith(color: secondaryTextColor),
          ),
          const SizedBox(height: 6),
          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(AppDimensions.radiusS),
            child: SizedBox(
              height: AppDimensions.spacingS,
              child: Stack(
                children: [
                  // Track
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: trackColor,
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusS,
                      ),
                    ),
                  ),
                  // Progress fill
                  AnimatedFractionallySizedBox(
                    duration: animationDuration,
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.centerLeft,
                    widthFactor: _percentage.clamp(0, 1),
                    child: Container(
                      decoration: BoxDecoration(
                        color: barColor,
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
        ],
      ),
    );
  }
}

/// A [FractionallySizedBox] that animates its [widthFactor] changes.
class AnimatedFractionallySizedBox extends ImplicitlyAnimatedWidget {
  final AlignmentGeometry alignment;
  final double? widthFactor;
  final double? heightFactor;
  final Widget? child;

  const AnimatedFractionallySizedBox({
    super.key,
    required super.duration,
    super.curve,
    this.alignment = Alignment.center,
    this.widthFactor,
    this.heightFactor,
    this.child,
  });

  @override
  AnimatedFractionallySizedBoxState createState() =>
      AnimatedFractionallySizedBoxState();
}

class AnimatedFractionallySizedBoxState
    extends AnimatedWidgetBaseState<AnimatedFractionallySizedBox> {
  Tween<double>? _widthFactor;
  Tween<double>? _heightFactor;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _widthFactor = visitor(
      _widthFactor,
      widget.widthFactor ?? 0,
      (dynamic value) => Tween<double>(begin: value as double),
    ) as Tween<double>?;

    _heightFactor = visitor(
      _heightFactor,
      widget.heightFactor ?? 1,
      (dynamic value) => Tween<double>(begin: value as double),
    ) as Tween<double>?;
  }

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      alignment: widget.alignment,
      widthFactor: _widthFactor?.evaluate(animation),
      heightFactor: _heightFactor?.evaluate(animation),
      child: widget.child,
    );
  }
}
