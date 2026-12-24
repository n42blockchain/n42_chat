import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/services/red_packet_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../../domain/entities/red_packet_entity.dart';
import '../../../n42_chat.dart';
import '../../widgets/common/n42_empty_state.dart';
import '../red_packet/red_packet_history_page.dart';

/// Activity and card-pack hub used by the Me tab.
///
/// Orders are backed by the existing red-packet ledger instead of a static
/// empty placeholder. Cards delegate to the wallet host where card ownership
/// lives, while standalone chat presents an explicit unavailable state.
class OrdersAndCardsPage extends StatefulWidget {
  final String? userId;

  const OrdersAndCardsPage({super.key, this.userId});

  @override
  State<OrdersAndCardsPage> createState() => _OrdersAndCardsPageState();
}

class _OrdersAndCardsPageState extends State<OrdersAndCardsPage> {
  List<RedPacketEntity> _activity = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadActivity();
  }

  Future<void> _loadActivity() async {
    if (mounted) setState(() => _loading = true);
    try {
      final activity = await getIt<IRedPacketService>().getRedPacketHistory();
      activity.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      if (!mounted) return;
      setState(() {
        _activity = activity;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openHistory() {
    final userId = widget.userId ?? N42Chat.currentUser?.userId;
    if (userId == null || userId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.ui3SignInToViewRedPacketHistory ??
                'Sign in to view red packet history',
          ),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RedPacketHistoryPage(userId: userId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primaryOf(context);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: context.pageBackground,
        appBar: AppBar(
          backgroundColor: context.navBarColor,
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            icon: Icon(
              AppIcons.back,
              color: context.textPrimary,
              size: AppDimensions.iconSizeSmall,
            ),
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(
            S.of(context)?.profileOrdersAndCards ?? 'Orders & Cards',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 17,
              height: 1.3,
              fontWeight: FontWeight.w600,
              color: context.textPrimary,
            ),
          ),
          actions: [
            IconButton(
              tooltip: S.of(context)?.redPacketHistory ?? 'Red Packet History',
              icon: Icon(Icons.history, color: accent),
              onPressed: _openHistory,
            ),
          ],
          centerTitle: true,
          bottom: TabBar(
            dividerHeight: 0,
            indicatorColor: accent,
            indicatorWeight: 2,
            labelColor: AppColors.primaryOnTintOf(context),
            unselectedLabelColor: context.textSecondary,
            labelStyle: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
            unselectedLabelStyle: const TextStyle(fontSize: 15),
            tabs: [
              Tab(text: S.of(context)?.profileOrders ?? 'Activity'),
              Tab(text: S.of(context)?.profileCardPack ?? 'Card Pack'),
            ],
          ),
        ),
        body: TabBarView(
          children: [_buildActivity(context), _buildCards(context)],
        ),
      ),
    );
  }

  Widget _buildActivity(BuildContext context) {
    final accent = AppColors.primaryOf(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.spacing,
            AppDimensions.spacingS,
            AppDimensions.spacing,
            AppDimensions.spacingXS,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: _openHistory,
              borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
              child: Ink(
                decoration: chatCardDecoration(context),
                child: ListTile(
                  key: const ValueKey<String>('red_packet_history_entry'),
                  minLeadingWidth: 44,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.spacing,
                    vertical: AppDimensions.spacingXS,
                  ),
                  leading: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.history,
                      color: AppColors.primaryOnTintOf(context),
                      size: 22,
                    ),
                  ),
                  title: Text(
                    S.of(context)?.redPacketHistory ?? 'Red Packet History',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                      color: context.textPrimary,
                    ),
                  ),
                  trailing: Icon(
                    AppIcons.chevron,
                    color: context.textTertiary,
                    size: 18,
                  ),
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: _loading
              ? Center(
                  child: SizedBox(
                    width: 32,
                    height: 32,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(accent),
                    ),
                  ),
                )
              : _activity.isEmpty
              ? RefreshIndicator(
                  onRefresh: _loadActivity,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: N42EmptyState(
                      icon: Icons.receipt_long_outlined,
                      iconSize: 64,
                      iconColor: context.textTertiary,
                      title:
                          S.of(context)?.profileNoOrders ?? 'No activity yet',
                      description:
                          S.of(context)?.profileOrdersDesc ??
                          'Sent red packets appear here',
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadActivity,
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      0,
                      AppDimensions.spacingXS,
                      0,
                      AppDimensions.spacing +
                          MediaQuery.paddingOf(context).bottom,
                    ),
                    itemCount: _activity.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppDimensions.spacingXS),
                    itemBuilder: (context, index) =>
                        _buildActivityCard(_activity[index]),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildActivityCard(RedPacketEntity packet) {
    final accent = AppColors.primaryOf(context);
    final statusColor = _statusColor(packet.lifecycle);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spacing,
        vertical: AppDimensions.spacingXS,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Ink(
          decoration: chatCardDecoration(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spacing,
              vertical: 12,
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.card_giftcard_outlined,
                    color: AppColors.primaryOnTintOf(context),
                    size: 22,
                  ),
                ),
                const SizedBox(width: AppDimensions.spacingM),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        packet.greeting.isEmpty
                            ? (S.of(context)?.profileRedPacket ?? 'Red Packet')
                            : packet.greeting,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.3,
                          fontWeight: FontWeight.w600,
                          color: context.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppDimensions.spacingXS),
                      Text(
                        '${_statusLabel(packet.lifecycle)} · '
                        '${S.of(context)?.redPacketStats(packet.claimedCount, packet.totalCount) ?? '${packet.claimedCount}/${packet.totalCount} claimed'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: statusColor),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppDimensions.spacingS),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${packet.totalAmount.toStringAsFixed(2)} ${packet.token}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: context.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _dateLabel(packet.createdAt),
                      style: TextStyle(
                        color: context.textSupporting,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCards(BuildContext context) {
    return N42EmptyState(
      icon: Icons.credit_card_outlined,
      iconSize: 64,
      iconColor: context.textTertiary,
      title: S.of(context)?.ui3CardsAndPasses ?? 'Cards and passes',
      description:
          S.of(context)?.ui3CardsAndPassesDesc ??
          'Wallet cards, coupons, and passes are managed by the main app.',
      buttonText: S.of(context)?.ui3OpenCardPack ?? 'Open Card Pack',
      onButtonPressed: () {
        if (N42Chat.invokeOpenCardPack()) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              S.of(context)?.ui3CardPackRequiresMainApp ??
                  'Card Pack requires the main app',
            ),
          ),
        );
      },
    );
  }

  Color _statusColor(RedPacketLifecycle lifecycle) => switch (lifecycle) {
    RedPacketLifecycle.active => AppColors.primaryOnTintOf(context),
    RedPacketLifecycle.completed => ChatContrast.onTint(
      AppColors.success,
      [context.surfaceColor],
      dark: context.isDarkMode,
      alpha: 0,
    ),
    RedPacketLifecycle.expired => context.textSupporting,
  };

  String _statusLabel(RedPacketLifecycle lifecycle) => switch (lifecycle) {
    RedPacketLifecycle.active => S.of(context)?.ui3RedPacketActive ?? 'Active',
    RedPacketLifecycle.completed =>
      S.of(context)?.ui3RedPacketCompleted ?? 'Completed',
    RedPacketLifecycle.expired => S.of(context)?.redPacketExpired ?? 'Expired',
  };

  String _dateLabel(DateTime value) =>
      '${value.month}/${value.day}/${value.year}';
}
