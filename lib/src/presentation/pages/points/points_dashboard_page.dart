import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../domain/entities/points/points_transaction.dart';
import '../../blocs/points/points_bloc.dart';
import '../../blocs/points/points_event.dart';
import '../../blocs/points/points_state.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/me_style_widgets.dart';
import '../../widgets/community/community_parts.dart';
import 'leaderboard_page.dart';
import 'points_admin_page.dart';
import 'points_parts.dart';
import 'redemption_page.dart';
import '../../../core/theme/app_dimensions.dart';

/// Dashboard page for the SocialFi points economy.
///
/// Displays:
/// - Balance card (total points, available, streak days)
/// - Quick stats (rank, redeemed points)
/// - Recent transactions list
/// - Navigation to leaderboard, redemption store, and admin
class PointsDashboardPage extends StatefulWidget {
  final String userId;
  final String roomId;
  final bool isAdmin;
  final Future<bool> Function()? onCheckIn;

  const PointsDashboardPage({
    super.key,
    required this.userId,
    required this.roomId,
    this.isAdmin = false,
    this.onCheckIn,
  });

  @override
  State<PointsDashboardPage> createState() => _PointsDashboardPageState();
}

class _PointsDashboardPageState extends State<PointsDashboardPage> {
  bool _busy = false;
  bool? _credited;
  bool _retry = false;

  Future<void> _checkIn() async {
    if (_busy || _credited != null) return;
    setState(() => _busy = true);
    try {
      final result = await widget.onCheckIn!();
      if (!mounted) return;
      setState(() {
        _credited = result;
        _retry = false;
      });
      _loadData();
    } catch (_) {
      if (mounted) setState(() => _retry = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    final bloc = context.read<PointsBloc>();
    bloc.add(PointsLoadBalance(userId: widget.userId, roomId: widget.roomId));
    bloc.add(
      PointsLoadTransactions(userId: widget.userId, roomId: widget.roomId),
    );
    bloc.add(PointsLoadConfig(roomId: widget.roomId));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: l10n?.groupPoints ?? 'Points',
        actions: [
          if (widget.isAdmin)
            IconButton(
              tooltip: l10n?.commonSettings ?? 'Settings',
              icon: Icon(
                Icons.settings_outlined,
                color: AppColors.primaryOf(context),
              ),
              onPressed: _navigateToAdmin,
            ),
        ],
      ),
      body: BlocBuilder<PointsBloc, PointsState>(
        buildWhen: (previous, current) =>
            previous.balance != current.balance ||
            previous.balanceStatus != current.balanceStatus ||
            previous.transactions != current.transactions ||
            previous.transactionsStatus != current.transactionsStatus ||
            previous.config != current.config,
        builder: (context, state) {
          if (state.balance == null) {
            if (state.balanceStatus == PointsLoadStatus.loading) {
              return const CommunityListSkeleton();
            }
            if (state.balanceStatus == PointsLoadStatus.error) {
              return CommunityErrorState(
                reason: state.balanceErrorMessage,
                onRetry: _loadData,
              );
            }
          }

          final isEnabled = state.config?.isEnabled ?? true;
          return Column(
            children: [
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async => _loadData(),
                  color: AppColors.primaryOf(context),
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppDimensions.spacing,
                          AppDimensions.spacingS,
                          AppDimensions.spacing,
                          0,
                        ),
                        sliver: SliverList.list(
                          children: [
                            _buildBalance(state),
                            const SizedBox(height: AppDimensions.spacingM),
                            if (!isEnabled)
                              _buildDisabledNote()
                            else if (widget.onCheckIn == null &&
                                (state.config?.showLeaderboard ?? true))
                              meGroupCard(
                                context,
                                children: [
                                  CommunityRow(
                                    leading: meIconBox(
                                      context,
                                      Icons.emoji_events_outlined,
                                    ),
                                    title:
                                        l10n?.gameLeaderboard ?? 'Leaderboard',
                                    showChevron: true,
                                    onTap: _navigateToLeaderboard,
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                      const SliverToBoxAdapter(
                        child: CommunitySectionTitle('Recent Activity'),
                      ),
                      _buildTransactions(state),
                      const SliverToBoxAdapter(
                        child: SizedBox(height: AppDimensions.spacingXL),
                      ),
                    ],
                  ),
                ),
              ),
              if (isEnabled && widget.onCheckIn != null)
                CommunityBottomBar(
                  child: FilledButton(
                    key: const ValueKey('points-check-in'),
                    onPressed: _busy || _credited != null ? null : _checkIn,
                    child: Text(
                      _busy
                          ? '…'
                          : _retry
                          ? l10n?.commonRetry ?? 'Retry'
                          : _credited != null
                          ? (l10n?.commonDone ?? 'Done') +
                                (_credited! ? ' · +10' : '')
                          : '${l10n?.profileStatusCheckIn ?? "Check In"} · +10',
                    ),
                  ),
                ),
              if (isEnabled && widget.onCheckIn == null)
                CommunityBottomBar(
                  child: N42Button.primary(
                    text: 'Redeem',
                    size: N42ButtonSize.large,
                    onPressed: _navigateToRedemption,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBalance(PointsState state) {
    final l10n = S.of(context);
    final balance = state.balance;
    final rank = balance?.rank ?? 0;
    final streak = balance?.streakDays;
    return PointsNumberCard(
      label: 'Total Points',
      value: balance?.totalPoints,
      tag: balance?.isActiveToday ?? false
          ? const CommunityTag('Active today', emphasized: true)
          : null,
      child: Column(
        children: [
          const SizedBox(height: AppDimensions.spacingS),
          _BalanceStat(
            label: l10n?.transferAvailable ?? 'Available',
            value: '${balance?.availablePoints ?? '—'}',
          ),
          if (widget.onCheckIn == null) ...[
            _BalanceStat(
              label: 'Redeemed',
              value: '${balance?.redeemedPoints ?? '—'}',
            ),
            _BalanceStat(label: 'Rank', value: rank > 0 ? '#$rank' : '—'),
            _BalanceStat(
              label: 'Streak',
              value: streak == null
                  ? '—'
                  : l10n?.storageDays(streak) ?? '$streak days',
            ),
          ],
          if (state.balanceStatus == PointsLoadStatus.error)
            Padding(
              padding: const EdgeInsets.only(top: AppDimensions.spacingS),
              child: Text(
                l10n?.commonLoadFailed ?? 'Failed to load',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.errorTextOf(context),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDisabledNote() {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacing),
      decoration: chatCardDecoration(context),
      child: Row(
        children: [
          Icon(Icons.pause_circle_outline, color: context.textSecondary),
          const SizedBox(width: AppDimensions.spacingM),
          Expanded(
            child: Text(
              'Points are disabled in this room.',
              style: AppTextStyles.bodyMedium.copyWith(
                color: context.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactions(PointsState state) {
    final transactions = state.transactions;
    if (transactions.isNotEmpty) {
      return CommunitySliverCard(
        itemCount: math.min(transactions.length, 10),
        dividerIndent: AppDimensions.spacing,
        itemBuilder: (context, index) =>
            _TransactionRow(transaction: transactions[index]),
      );
    }
    return SliverToBoxAdapter(
      child: switch (state.transactionsStatus) {
        PointsLoadStatus.loading => const Padding(
          padding: EdgeInsets.all(AppDimensions.spacingXL),
          child: N42Loading(size: AppDimensions.iconSize),
        ),
        PointsLoadStatus.error => N42EmptyState(
          icon: Icons.cloud_off_outlined,
          iconSize: 40,
          title: 'Failed to load recent activity',
          description: state.transactionsErrorMessage,
          buttonText: S.of(context)?.commonRetry ?? 'Retry',
          onButtonPressed: () => context.read<PointsBloc>().add(
            PointsLoadTransactions(
              userId: widget.userId,
              roomId: widget.roomId,
            ),
          ),
        ),
        _ => const N42EmptyState(
          icon: Icons.history_outlined,
          iconSize: 40,
          title: 'No activity yet',
          description: 'Start earning points by participating!',
        ),
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Navigation
  // ---------------------------------------------------------------------------

  void _navigateToLeaderboard() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: context.read<PointsBloc>(),
          child: LeaderboardPage(
            roomId: widget.roomId,
            currentUserId: widget.userId,
          ),
        ),
      ),
    );
  }

  void _navigateToRedemption() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: context.read<PointsBloc>(),
          child: RedemptionPage(userId: widget.userId, roomId: widget.roomId),
        ),
      ),
    );
  }

  void _navigateToAdmin() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: context.read<PointsBloc>(),
          child: PointsAdminPage(roomId: widget.roomId),
        ),
      ),
    );
  }
}

class _BalanceStat extends StatelessWidget {
  final String label;
  final String value;

  const _BalanceStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppDimensions.spacingXS),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.bodyMedium.copyWith(
                color: context.textSecondary,
              ),
            ),
          ),
          Text(
            value,
            style: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: context.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  final PointsTransaction transaction;

  const _TransactionRow({required this.transaction});

  @override
  Widget build(BuildContext context) {
    // Received points and adjustments are not "earned", yet they add up.
    final isNegative = transaction.isSpent || transaction.amount < 0;
    return CommunityRow(
      title: transaction.description,
      subtitle: _formatTime(context, transaction.createdAt),
      trailing: Text(
        '${isNegative ? '-' : '+'}${transaction.amount.abs()}',
        style: AppTextStyles.headlineSmall.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
          color: isNegative
              ? context.textPrimary
              : AppColors.primaryOnTintOf(context),
        ),
      ),
    );
  }

  String _formatTime(BuildContext context, DateTime dateTime) {
    final l10n = S.of(context);
    final diff = DateTime.now().difference(dateTime);

    if (diff.inMinutes < 1) return l10n?.chatJustNow ?? 'Just now';
    if (diff.inMinutes < 60) {
      return l10n?.momentMinutesAgo(diff.inMinutes) ?? '${diff.inMinutes}m ago';
    }
    if (diff.inHours < 24) {
      return l10n?.momentHoursAgo(diff.inHours) ?? '${diff.inHours}h ago';
    }
    if (diff.inDays < 7) {
      return l10n?.momentDaysAgo(diff.inDays) ?? '${diff.inDays}d ago';
    }
    return '${dateTime.month}/${dateTime.day}';
  }
}
