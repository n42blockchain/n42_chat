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
import '../../widgets/common/n42_empty_state.dart';
import 'red_packet_detail_page.dart';

/// 红包历史记录页
///
/// 两个 Tab：发出的 / 收到的
class RedPacketHistoryPage extends StatefulWidget {
  final String? roomId;
  final String userId;

  const RedPacketHistoryPage({super.key, this.roomId, required this.userId});

  @override
  State<RedPacketHistoryPage> createState() => _RedPacketHistoryPageState();
}

class _RedPacketHistoryPageState extends State<RedPacketHistoryPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<RedPacketEntity> _allRedPackets = [];
  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadHistory();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    try {
      final service = getIt<IRedPacketService>();
      final history = await service.getRedPacketHistory(
        roomId: widget.roomId,
        userId: widget.userId,
      );
      if (mounted) {
        setState(() {
          _allRedPackets = history;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('RedPacketHistoryPage._loadHistory error: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
        });
      }
    }
  }

  void _retry() {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });
    _loadHistory();
  }

  /// Fiat and stablecoin packets have two decimals; for ETH and BTC two
  /// decimals would show small packets as 0.00.
  static String _amountText(double value, String token) {
    if (token != 'ETH' && token != 'BTC') return value.toStringAsFixed(2);
    return value.toStringAsFixed(8).replaceFirst(RegExp(r'\.?0+$'), '');
  }

  List<RedPacketEntity> get _sentPackets =>
      _allRedPackets.where((rp) => rp.senderId == widget.userId).toList();

  List<RedPacketEntity> get _receivedPackets => _allRedPackets
      .where((rp) => rp.claims.any((c) => c.userId == widget.userId))
      .toList();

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
          l10n?.redPacketHistory ?? 'Red Packet History',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: AppFontSize.body,
            height: 1.3,
            fontWeight: FontWeight.w600,
            color: context.textPrimary,
          ),
        ),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          // V3 elevFlat：不画默认 1px 深色分割线，靠主题色指示器区分选项。
          dividerHeight: 0,
          indicatorColor: accent,
          indicatorWeight: 2,
          labelColor: AppColors.primaryOnTintOf(context),
          unselectedLabelColor: context.textSecondary,
          labelStyle: const TextStyle(
            fontSize: AppFontSize.subheadline,
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: const TextStyle(
            fontSize: AppFontSize.subheadline,
          ),
          tabs: [
            Tab(text: l10n?.redPacketSent ?? 'Sent'),
            Tab(text: l10n?.redPacketReceived ?? 'Received'),
          ],
        ),
      ),
      body: _isLoading
          ? const _HistorySkeleton()
          : _hasError
          ? N42EmptyState.error(
              title: l10n?.commonLoadFailed ?? 'Failed to load',
              description: l10n?.ui3CheckNetworkRetry,
              buttonText: l10n?.commonRetry ?? 'Retry',
              onButtonPressed: _retry,
            )
          : TabBarView(
              controller: _tabController,
              children: [
                _buildList(_sentPackets),
                _buildList(_receivedPackets),
              ],
            ),
    );
  }

  Widget _buildList(List<RedPacketEntity> packets) {
    if (packets.isEmpty) {
      return N42EmptyState(
        icon: Icons.card_giftcard_outlined,
        iconSize: 64,
        iconColor: context.textTertiary,
        title: S.of(context)?.ui3RedPacketHistoryEmpty ?? 'No red packets yet',
      );
    }

    return ListView.separated(
      padding: EdgeInsets.fromLTRB(
        0,
        AppDimensions.spacingS,
        0,
        AppDimensions.spacing + MediaQuery.paddingOf(context).bottom,
      ),
      itemCount: packets.length,
      separatorBuilder: (_, _) => const SizedBox.shrink(),
      itemBuilder: (context, index) => _buildRedPacketCard(packets[index]),
    );
  }

  Widget _buildRedPacketCard(RedPacketEntity rp) {
    final l10n = S.of(context);
    final accent = AppColors.primaryOf(context);
    final statusText = switch (rp.lifecycle) {
      RedPacketLifecycle.active => '${rp.claimedCount}/${rp.totalCount}',
      RedPacketLifecycle.completed => l10n?.redPacketClaimed ?? 'Claimed',
      RedPacketLifecycle.expired => l10n?.redPacketExpired ?? 'Expired',
    };
    // Status labels are 12pt text: use shades that reach 4.5:1 on the card.
    final statusColor = switch (rp.lifecycle) {
      RedPacketLifecycle.active => AppColors.primaryOnTintOf(context),
      RedPacketLifecycle.completed => ChatContrast.onTint(
        AppColors.success,
        [context.surfaceColor],
        dark: context.isDarkMode,
        alpha: 0,
      ),
      RedPacketLifecycle.expired => context.textSupporting,
    };

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spacing,
        vertical: AppDimensions.spacingXS,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () => _openDetail(rp),
          borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
          child: Ink(
            decoration: chatCardDecoration(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.spacing,
                vertical: AppDimensions.spacing,
              ),
              child: Row(
                children: [
                  Container(
                    width: AppDimensions.avatarSizeChat,
                    height: AppDimensions.avatarSizeChat,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.card_giftcard_outlined,
                      color: AppColors.primaryOnTintOf(context),
                      size: AppDimensions.iconSizeSmall,
                    ),
                  ),
                  const SizedBox(width: AppDimensions.spacingM),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          rp.greeting.isNotEmpty
                              ? rp.greeting
                              : (l10n?.profileRedPacket ?? 'Red Packet'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.headlineSmall.copyWith(
                            color: context.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${rp.createdAt.month}/${rp.createdAt.day} '
                          '${rp.createdAt.hour.toString().padLeft(2, '0')}:'
                          '${rp.createdAt.minute.toString().padLeft(2, '0')}',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: context.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppDimensions.spacingS),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${_amountText(rp.totalAmount, rp.token)} ${rp.token}',
                        style: AppTextStyles.headlineSmall.copyWith(
                          color: context.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        statusText,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openDetail(RedPacketEntity rp) {
    final own = rp.claims.where((c) => c.userId == widget.userId).firstOrNull;
    final best = rp.type == RedPacketType.lucky ? rp.bestLuckClaim : null;
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => RedPacketDetailPage(
          senderName: rp.senderName,
          senderAvatar: rp.senderAvatar,
          greeting: rp.greeting,
          claimedAmount: own == null ? null : _amountText(own.amount, rp.token),
          token: rp.token,
          isClaimed: own != null,
          isActive: rp.lifecycle == RedPacketLifecycle.active,
          totalCount: rp.totalCount,
          claimedCount: rp.claimedCount,
          totalAmount: _amountText(rp.totalAmount, rp.token),
          claimers: [
            for (final c in rp.claims)
              RedPacketClaimer(
                name: c.userName,
                avatarUrl: c.avatarUrl,
                amount: _amountText(c.amount, rp.token),
                claimTime:
                    '${c.claimedAt.hour.toString().padLeft(2, '0')}:'
                    '${c.claimedAt.minute.toString().padLeft(2, '0')}',
                isBestLuck: identical(c, best),
              ),
          ],
        ),
      ),
    );
  }
}

/// Placeholder rows shaped like the history cards.
class _HistorySkeleton extends StatelessWidget {
  const _HistorySkeleton();

  @override
  Widget build(BuildContext context) {
    final fill = AppColors.disabledBgOf(context.isDarkMode);
    Widget bar(double width) => Container(
      width: width,
      height: 12,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(AppDimensions.radiusS),
      ),
    );
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: AppDimensions.spacingS),
      itemCount: 5,
      itemBuilder: (_, _) => Container(
        height: 72,
        margin: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spacing,
          vertical: AppDimensions.spacingXS,
        ),
        padding: const EdgeInsets.symmetric(horizontal: AppDimensions.spacing),
        decoration: chatCardDecoration(context),
        child: Row(
          children: [
            CircleAvatar(radius: 20, backgroundColor: fill),
            const SizedBox(width: AppDimensions.spacingM),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                bar(128),
                const SizedBox(height: AppDimensions.spacingS),
                bar(72),
              ],
            ),
            const Spacer(),
            bar(64),
          ],
        ),
      ),
    );
  }
}
