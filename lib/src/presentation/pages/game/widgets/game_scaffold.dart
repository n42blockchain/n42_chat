import 'package:flutter/material.dart';

import '../../../../../l10n/app_localizations.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_text_styles.dart';

class GameScaffold extends StatelessWidget {
  final String title;

  /// Null for games that are not scored by points.
  final int? score;
  final Widget child;
  final VoidCallback? onPause;
  final VoidCallback? onRestart;
  final bool isPaused;
  final Widget? topWidget;

  const GameScaffold({
    super.key,
    required this.title,
    this.score,
    required this.child,
    this.onPause,
    this.onRestart,
    this.isPaused = false,
    this.topWidget,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    final accent = AppColors.primaryOf(context);

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: AppBar(
        backgroundColor: context.navBarColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: l10n?.a11yBack ?? 'Back',
          onPressed: () => _confirmExit(context, l10n),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            if (score != null) ...[
              const SizedBox(width: AppDimensions.spacingS),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.spacingS,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                ),
                child: Text(
                  '$score',
                  style: AppTextStyles.headlineSmall.copyWith(
                    color: AppColors.primaryOnTintOf(context),
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (onRestart != null)
            IconButton(
              icon: Icon(Icons.refresh, color: accent),
              tooltip: l10n?.a11yRefresh ?? 'Refresh',
              onPressed: onRestart,
            ),
          if (onPause != null)
            IconButton(
              icon: Icon(
                isPaused ? Icons.play_arrow : Icons.pause,
                color: accent,
              ),
              tooltip: isPaused
                  ? (l10n?.a11yPlay ?? 'Play')
                  : (l10n?.a11yPause ?? 'Pause'),
              onPressed: onPause,
            ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              ?topWidget,
              Expanded(child: child),
            ],
          ),
          if (isPaused)
            GestureDetector(
              onTap: onPause,
              child: Container(
                color: Colors.black.withValues(alpha: 0.72),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.pause_circle_outline,
                        size: 64,
                        color: Colors.white,
                      ),
                      const SizedBox(height: AppDimensions.spacing),
                      Text(
                        l10n?.gamePause ?? 'Paused',
                        style: AppTextStyles.headlineLarge.copyWith(
                          color: AppColors.onMedia,
                        ),
                      ),
                      const SizedBox(height: AppDimensions.spacingS),
                      Text(
                        l10n?.gameResume ?? 'Tap to resume',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.onMedia,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _confirmExit(BuildContext context, S? l10n) {
    showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n?.gameConfirmExit ?? 'Quit this game?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx, true);
              Navigator.pop(context);
            },
            child: Text(l10n?.commonConfirm ?? 'OK'),
          ),
        ],
      ),
    );
  }
}
