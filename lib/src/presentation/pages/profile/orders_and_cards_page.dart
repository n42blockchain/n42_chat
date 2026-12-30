import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/services/red_packet_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../../domain/entities/red_packet_entity.dart';
import '../../../n42_chat.dart';
import '../../widgets/common/n42_empty_state.dart';
import '../../widgets/profile/card_list_skeleton.dart';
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
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _loadActivity();
  }

  Future<void> _loadActivity() async {
    // A pull to refresh keeps the current rows on screen.
    if (_loadFailed) {
      setState(() {
        _loading = true;
        _loadFailed = false;
      });
    }
    try {
      final activity = [
        if (getIt.isRegistered<IRedPacketService>())
          ...await getIt<IRedPacketService>().getRedPacketHistory(),
      ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      if (!mounted) return;
      setState(() {
        _activity = activity;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadFailed = _activity.isEmpty;
      });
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
            style: AppTextStyles.headlineSmall.copyWith(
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
            labelStyle: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
            ),
            unselectedLabelStyle: AppTextStyles.bodyMedium,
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
                  tileColor: Colors.transparent,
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
                    style: AppTextStyles.bodyLarge.copyWith(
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
              ? const CardListSkeleton(lines: 2)
              : _loadFailed
              ? N42EmptyState(
                  icon: Icons.cloud_off_outlined,
                  iconSize: 64,
                  title: S.of(context)?.commonLoadFailed ?? 'Failed to load',
                  buttonText: S.of(context)?.commonRetry ?? 'Retry',
                  onButtonPressed: _loadActivity,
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
                      // Wraps instead of truncating the amount at large text.
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          spacing: AppDimensions.spacingM,
                          children: [
                            Text(
                              packet.greeting.isEmpty
                                  ? (S.of(context)?.profileRedPacket ??
                                        'Red Packet')
                                  : packet.greeting,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodyLarge.copyWith(
                                color: context.textPrimary,
                              ),
                            ),
                            Text(
                              '${_amountText(packet.totalAmount)} ${packet.token}',
                              style: AppTextStyles.headlineSmall.copyWith(
                                color: context.textPrimary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppDimensions.spacingXS),
                      Text(
                        '${_statusLabel(packet.lifecycle)} · '
                        '${S.of(context)?.redPacketStats(packet.claimedCount, packet.totalCount) ?? '${packet.claimedCount}/${packet.totalCount} claimed'}',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: statusColor,
                        ),
                      ),
                      Text(
                        MaterialLocalizations.of(context)
                            .formatCompactDate(packet.createdAt),
                        style: AppTextStyles.bodySmall.copyWith(
                          color: context.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Two decimals, or more when rounding would misstate a small amount.
  static String _amountText(double amount) {
    final digits = amount.toStringAsFixed(8).replaceFirst(RegExp(r'0+$'), '');
    final decimals = digits.length - digits.indexOf('.') - 1;
    return amount.toStringAsFixed(decimals < 2 ? 2 : decimals);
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
}
