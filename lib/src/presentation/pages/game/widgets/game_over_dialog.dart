import 'package:flutter/material.dart';

import '../../../../../l10n/app_localizations.dart';
import '../../../../core/extensions/context_extension.dart';
import '../services/game_score_service.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/chat_contrast.dart';

class GameOverDialog extends StatefulWidget {
  final String gameId;
  final int score;
  final VoidCallback onPlayAgain;
  final VoidCallback? onViewLeaderboard;
  final GameScoreService scoreService;
  final bool lowerIsBetter;

  const GameOverDialog({
    super.key,
    required this.gameId,
    required this.score,
    required this.onPlayAgain,
    this.onViewLeaderboard,
    required this.scoreService,
    this.lowerIsBetter = false,
  });

  @override
  State<GameOverDialog> createState() => _GameOverDialogState();
}

class _GameOverDialogState extends State<GameOverDialog> {
  late final Future<int?> _saveFuture;

  @override
  void initState() {
    super.initState();
    _saveFuture = _saveAndGetHigh();
  }

  Future<int?> _saveAndGetHigh() async {
    await widget.scoreService.saveScore(widget.gameId, widget.score);
    return widget.scoreService.getHighScore(widget.gameId);
  }

  bool _isNewRecord(int highScore) {
    if (widget.lowerIsBetter) {
      return widget.score <= highScore;
    }
    return widget.score >= highScore;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);

    return FutureBuilder<int?>(
      future: _saveFuture,
      builder: (context, snapshot) {
        final highScore = snapshot.data;

        return AlertDialog(
          title: Text(
            l10n?.gameOver ?? 'Game Over',
            textAlign: TextAlign.center,
            style: AppTextStyles.headlineMedium.copyWith(
              color: context.textPrimary,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${l10n?.gameScore ?? 'Score'}: ${widget.score}',
                style: AppTextStyles.headlineLarge.copyWith(
                  color: context.textPrimary,
                ),
              ),
              if (highScore != null) ...[
                const SizedBox(height: AppDimensions.spacingS),
                Text(
                  '${l10n?.gameHighScore ?? 'Best'}: $highScore',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: context.textSecondary,
                  ),
                ),
              ],
              if (highScore != null && _isNewRecord(highScore)) ...[
                const SizedBox(height: AppDimensions.spacingS),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.spacingM,
                    vertical: AppDimensions.spacingXS,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                  ),
                  child: Text(
                    '🏆 ${l10n?.gameNewRecord ?? 'New Record!'}',
                    style: TextStyle(
                      // Amber shade that reaches 4.5:1 on its 20% tint.
                      color: ChatContrast.onTint(
                        Colors.amber,
                        [context.surfaceColor],
                        dark: context.isDarkMode,
                        alpha: 0.2,
                      ),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
          actionsAlignment: MainAxisAlignment.spaceEvenly,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n?.commonClose ?? 'Close'),
            ),
            if (widget.onViewLeaderboard != null)
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  widget.onViewLeaderboard!();
                },
                child: Text(l10n?.gameLeaderboard ?? 'Leaderboard'),
              ),
            FilledButton(
              onPressed: () {
                Navigator.pop(context);
                widget.onPlayAgain();
              },
              child: Text(l10n?.gamePlayAgain ?? 'Play Again'),
            ),
          ],
        );
      },
    );
  }
}
