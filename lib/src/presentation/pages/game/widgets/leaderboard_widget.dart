import 'package:flutter/material.dart';

import '../../../../../l10n/app_localizations.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../widgets/common/me_style_widgets.dart';
import '../models/game_score.dart';
import '../services/game_score_service.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../widgets/common/n42_empty_state.dart';

class LeaderboardWidget extends StatelessWidget {
  final String gameId;
  final GameScoreService scoreService;
  final int? currentScore;

  const LeaderboardWidget({
    super.key,
    required this.gameId,
    required this.scoreService,
    this.currentScore,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);

    return FutureBuilder<List<GameScore>>(
      future: scoreService.getTopScores(gameId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const N42Loading();
        final scores = snapshot.data!;

        if (scores.isEmpty) {
          return N42EmptyState(
            icon: Icons.emoji_events_outlined,
            iconSize: 56,
            title: l10n?.gameNoScores ?? 'No scores yet',
          );
        }

        return ListView.builder(
          // Ten rows do not fit the sheet on small screens.
          itemCount: scores.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Padding(
                padding: const EdgeInsets.all(AppDimensions.spacing),
                child: Text(
                  l10n?.gameLeaderboard ?? 'Leaderboard',
                  style: AppTextStyles.headlineMedium.copyWith(
                    color: context.textPrimary,
                  ),
                ),
              );
            }
            final i = index - 1;
            final s = scores[i];
            final isHighlight = currentScore != null && s.score == currentScore;

            return Container(
              color: isHighlight
                  ? AppColors.primaryOf(context).withValues(alpha: 0.08)
                  : null,
              child: ListTile(
                leading: _buildRankIcon(i),
                title: Text(
                  '${s.score}',
                  style: isHighlight
                      ? AppTextStyles.headlineSmall
                      : AppTextStyles.bodyLarge,
                ),
                trailing: Text(
                  _formatDate(s.playedAt),
                  style: AppTextStyles.bodySmall.copyWith(
                    color: context.textSecondary,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildRankIcon(int index) {
    switch (index) {
      case 0:
        return const Text('🥇', style: TextStyle(fontSize: 24));
      case 1:
        return const Text('🥈', style: TextStyle(fontSize: 24));
      case 2:
        return const Text('🥉', style: TextStyle(fontSize: 24));
      default:
        return SizedBox(
          width: AppDimensions.spacingXL,
          child: Text(
            '${index + 1}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        );
    }
  }

  String _formatDate(DateTime date) {
    return '${date.month}/${date.day} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
