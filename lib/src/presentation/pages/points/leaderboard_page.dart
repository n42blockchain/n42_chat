import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../domain/entities/points/points_balance.dart';
import '../../blocs/points/points_bloc.dart';
import '../../blocs/points/points_event.dart';
import '../../blocs/points/points_state.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../../l10n/app_localizations.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/community/community_parts.dart';
import 'points_parts.dart';

/// Leaderboard page showing room-wide points rankings.
///
/// Features:
/// - The current user's own rank, when listed
/// - Everyone in one ranked list
/// - Pull-to-refresh
class LeaderboardPage extends StatefulWidget {
  final String roomId;
  final String currentUserId;

  const LeaderboardPage({
    super.key,
    required this.roomId,
    required this.currentUserId,
  });

  @override
  State<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends State<LeaderboardPage> {
  @override
  void initState() {
    super.initState();
    _loadLeaderboard();
  }

  void _loadLeaderboard() {
    final bloc = context.read<PointsBloc>();
    bloc.add(PointsLoadLeaderboard(roomId: widget.roomId));
    bloc.add(PointsLoadConfig(roomId: widget.roomId));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(title: S.of(context)?.gameLeaderboard ?? 'Leaderboard'),
      body: BlocBuilder<PointsBloc, PointsState>(
        buildWhen: (previous, current) =>
            previous.leaderboard != current.leaderboard ||
            previous.leaderboardStatus != current.leaderboardStatus ||
            previous.config != current.config,
        builder: (context, state) {
          final config = state.config;
          if (config != null && !config.isEnabled) {
            return const PointsUnavailableState(
              message: 'Points are disabled in this room.',
            );
          }

          if (config != null && !config.showLeaderboard) {
            return const PointsUnavailableState(
              message: 'Leaderboard is disabled in this room.',
            );
          }

          final leaderboard = state.leaderboard;
          if (leaderboard.isEmpty) {
            return switch (state.leaderboardStatus) {
              PointsLoadStatus.loading => const CommunityListSkeleton(),
              PointsLoadStatus.error => CommunityErrorState(
                reason: state.leaderboardErrorMessage,
                onRetry: _loadLeaderboard,
              ),
              _ => const N42EmptyState(
                icon: Icons.emoji_events_outlined,
                iconSize: 56,
                title: 'No rankings yet',
                description:
                    'Start earning points to appear on the leaderboard',
              ),
            };
          }

          final own = leaderboard.indexWhere(
            (balance) => balance.userId == widget.currentUserId,
          );
          return RefreshIndicator(
            onRefresh: () async => _loadLeaderboard(),
            color: AppColors.primaryOf(context),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                if (own >= 0)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppDimensions.spacing,
                        AppDimensions.spacingS,
                        AppDimensions.spacing,
                        AppDimensions.spacingM,
                      ),
                      child: PointsNumberCard(
                        label: 'Rank',
                        prefix: '#',
                        value: own + 1,
                      ),
                    ),
                  ),
                CommunitySliverCard(
                  itemCount: leaderboard.length,
                  dividerIndent: AppDimensions.spacing,
                  itemBuilder: (context, index) => _LeaderboardRow(
                    balance: leaderboard[index],
                    rank: index + 1,
                    isCurrentUser: index == own,
                  ),
                ),
                const SliverToBoxAdapter(
                  child: SizedBox(height: AppDimensions.spacingXL),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  final PointsBalance balance;
  final int rank;
  final bool isCurrentUser;

  const _LeaderboardRow({
    required this.balance,
    required this.rank,
    required this.isCurrentUser,
  });

  @override
  Widget build(BuildContext context) {
    final localPart = balance.userId.replaceFirst('@', '').split(':').first;
    final name = localPart.isEmpty ? balance.userId : localPart;
    final accent = AppColors.primaryOnTintOf(context);
    return CommunityRow(
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 32),
            child: Text(
              '$rank',
              style: AppTextStyles.headlineSmall.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
                color: rank <= 3 ? accent : context.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: AppDimensions.spacingXS),
          N42Avatar(name: name, size: AppDimensions.avatarSizeChat),
        ],
      ),
      title: name,
      tags: [
        if (isCurrentUser)
          CommunityTag(S.of(context)?.commonMe ?? 'Me', emphasized: true),
      ],
      subtitle: balance.streakDays > 0
          ? '${balance.streakDays} day streak'
          : balance.userId,
      trailing: Text(
        '${balance.totalPoints} pts',
        style: AppTextStyles.bodyMedium.copyWith(
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
          color: context.textPrimary,
        ),
      ),
    );
  }
}
