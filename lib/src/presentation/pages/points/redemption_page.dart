import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../domain/entities/points/redemption_item.dart';
import '../../blocs/points/points_bloc.dart';
import '../../blocs/points/points_event.dart';
import '../../blocs/points/points_state.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../../l10n/app_localizations.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/me_style_widgets.dart';
import '../../widgets/community/community_parts.dart';
import 'points_parts.dart';

import '../../../core/theme/chat_card_decoration.dart';

/// Redemption store page where users spend points on items.
///
/// Features:
/// - List of redemption items
/// - Available points shown at top
/// - Redeem button with stock / affordability checks
/// - Confirmation dialog before redeeming
class RedemptionPage extends StatefulWidget {
  final String userId;
  final String roomId;

  const RedemptionPage({super.key, required this.userId, required this.roomId});

  @override
  State<RedemptionPage> createState() => _RedemptionPageState();
}

class _RedemptionPageState extends State<RedemptionPage> {
  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  void _loadItems() {
    final bloc = context.read<PointsBloc>();
    bloc.add(PointsLoadRedemptionItems(roomId: widget.roomId));
    bloc.add(PointsLoadBalance(userId: widget.userId, roomId: widget.roomId));
    bloc.add(PointsLoadConfig(roomId: widget.roomId));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: const N42AppBar(title: 'Redeem Points'),
      body: BlocConsumer<PointsBloc, PointsState>(
        listenWhen: (previous, current) =>
            previous.redemptionStatus != current.redemptionStatus,
        listener: (context, state) {
          if (state.redemptionStatus == PointsRedemptionStatus.succeeded) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Item redeemed successfully!')),
            );
            context.read<PointsBloc>().add(
              const PointsClearRedemptionFeedback(),
            );
          } else if (state.redemptionStatus == PointsRedemptionStatus.failed) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  state.redemptionErrorMessage ?? 'Redemption failed',
                ),
                backgroundColor: AppColors.errorFill,
              ),
            );
            context.read<PointsBloc>().add(
              const PointsClearRedemptionFeedback(),
            );
          }
        },
        builder: (context, state) {
          final config = state.config;
          if (config != null && !config.isEnabled) {
            return const PointsUnavailableState(
              message: 'Points are disabled in this room.',
            );
          }

          final items = state.redemptionItems;
          if (items.isEmpty) {
            if (state.redemptionItemsStatus == PointsLoadStatus.loading) {
              return const CommunityListSkeleton();
            }
            if (state.redemptionItemsStatus == PointsLoadStatus.error) {
              return CommunityErrorState(
                reason: state.redemptionItemsErrorMessage,
                onRetry: _loadItems,
              );
            }
          }

          return RefreshIndicator(
            onRefresh: () async => _loadItems(),
            color: AppColors.primaryOf(context),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(child: _buildPointsHeader(state)),
                if (items.isEmpty)
                  const SliverFillRemaining(
                    child: N42EmptyState(
                      icon: Icons.storefront_outlined,
                      iconSize: 56,
                      title: 'No items available',
                      description: 'Check back later for new rewards',
                    ),
                  )
                else
                  CommunitySliverCard(
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final canAfford =
                          (state.balance?.availablePoints ?? 0) >= item.cost;
                      final isBusy =
                          state.redemptionStatus ==
                          PointsRedemptionStatus.inProgress;
                      return _RedemptionRow(
                        item: item,
                        isBalanceKnown: state.balance != null,
                        canAfford: canAfford,
                        isRedeeming: isBusy && state.redeemingItemId == item.id,
                        isBusy: isBusy,
                        onRedeem: () =>
                            _showRedeemConfirmation(context, item, canAfford),
                      );
                    },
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

  Widget _buildPointsHeader(PointsState state) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.spacing,
        AppDimensions.spacingS,
        AppDimensions.spacing,
        AppDimensions.spacingM,
      ),
      child: PointsNumberCard(
        label: 'Available Points',
        value: state.balance?.availablePoints,
        child: state.balanceStatus == PointsLoadStatus.error
            ? N42Button.text(
                text: S.of(context)?.commonTapToRetry ?? 'Tap to retry',
                icon: Icons.refresh,
                onPressed: _loadItems,
              )
            : null,
      ),
    );
  }

  void _showRedeemConfirmation(
    BuildContext context,
    RedemptionItem item,
    bool canAfford,
  ) {
    if (!item.canRedeem || !canAfford) return;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: dialogContext.surfaceColor,
          title: const Text('Confirm Redemption'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Redeem "${item.name}" for ${item.cost} points?'),
              const SizedBox(height: AppDimensions.spacingS),
              Text(
                item.description,
                style: AppTextStyles.bodySmall.copyWith(
                  color: dialogContext.textSecondary,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                S.of(dialogContext)?.commonCancel ?? 'Cancel',
                style: TextStyle(color: dialogContext.textSecondary),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryFillOf(context),
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                context.read<PointsBloc>().add(
                  PointsRedeemItem(
                    userId: widget.userId,
                    roomId: widget.roomId,
                    itemId: item.id,
                  ),
                );
              },
              child: const Text('Redeem'),
            ),
          ],
        );
      },
    );
  }
}

class _RedemptionRow extends StatelessWidget {
  final RedemptionItem item;
  final bool isBalanceKnown;
  final bool canAfford;
  final bool isRedeeming;
  final bool isBusy;
  final VoidCallback onRedeem;

  const _RedemptionRow({
    required this.item,
    required this.isBalanceKnown,
    required this.canAfford,
    required this.isRedeeming,
    required this.isBusy,
    required this.onRedeem,
  });

  @override
  Widget build(BuildContext context) {
    final blocked = _blockedReason;
    final note = AppTextStyles.bodySmall.copyWith(color: context.textSecondary);

    return Padding(
      padding: const EdgeInsets.all(AppDimensions.spacing),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          meIconBox(context, _categoryIcon),
          const SizedBox(width: AppDimensions.spacingM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: AppTextStyles.headlineSmall.copyWith(
                    color: context.textPrimary,
                  ),
                ),
                if (item.description.isNotEmpty)
                  Text(item.description, style: note),
                const SizedBox(height: AppDimensions.spacingXS),
                Text(
                  [
                    '${item.cost} pts',
                    if (item.stock != null) '${item.stock} left',
                  ].join(' · '),
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: context.textPrimary,
                  ),
                ),
                if (blocked != null) Text(blocked, style: note),
              ],
            ),
          ),
          const SizedBox(width: AppDimensions.spacingS),
          // A button only where it can work; the reason stands in the text.
          if (item.canRedeem && canAfford)
            N42Button.secondary(
              text: 'Redeem',
              expanded: false,
              isLoading: isRedeeming,
              onPressed: isBusy ? null : onRedeem,
            ),
        ],
      ),
    );
  }

  String? get _blockedReason {
    if (!item.isAvailable) return 'Unavailable';
    if (!item.isInStock) return 'Out of stock';
    if (isBalanceKnown && !canAfford) return 'Not enough pts';
    return null;
  }

  IconData get _categoryIcon => switch (item.category) {
    RedemptionCategory.role => Icons.shield_outlined,
    RedemptionCategory.badge => Icons.military_tech_outlined,
    RedemptionCategory.feature => Icons.auto_awesome_outlined,
    RedemptionCategory.custom => Icons.card_giftcard_outlined,
  };
}
