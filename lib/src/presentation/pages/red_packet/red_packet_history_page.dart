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
        setState(() => _isLoading = false);
      }
    }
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
            fontSize: 17,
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
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: const TextStyle(fontSize: 15),
          tabs: [
            Tab(text: l10n?.redPacketSent ?? 'Sent'),
            Tab(text: l10n?.redPacketReceived ?? 'Received'),
          ],
        ),
      ),
      body: _isLoading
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
      separatorBuilder: (_, _) =>
          const SizedBox(height: AppDimensions.spacingXS),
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
                          rp.greeting.isNotEmpty
                              ? rp.greeting
                              : (l10n?.profileRedPacket ?? 'Red Packet'),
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
                          '${rp.totalAmount.toStringAsFixed(2)} ${rp.token}  ·  '
                          '${rp.createdAt.month}/${rp.createdAt.day} '
                          '${rp.createdAt.hour.toString().padLeft(2, '0')}:'
                          '${rp.createdAt.minute.toString().padLeft(2, '0')}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: context.textSupporting,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppDimensions.spacingS),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.spacingS,
                      vertical: AppDimensions.spacingXS,
                    ),
                    decoration: BoxDecoration(
                      color: context.dividerThin.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusS,
                      ),
                    ),
                    child: Text(
                      statusText,
                      style: TextStyle(
                        fontSize: 12,
                        color: statusColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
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
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => RedPacketDetailPage(
          senderName: rp.senderName,
          senderAvatar: rp.senderAvatar,
          greeting: rp.greeting,
          claimedAmount: rp.claimedAmount.toStringAsFixed(2),
          token: rp.token,
          isClaimed: rp.claims.any((c) => c.userId == widget.userId),
          claimers: rp.claims
              .map(
                (c) => RedPacketClaimer(
                  name: c.userName,
                  amount: c.amount.toStringAsFixed(2),
                  claimTime:
                      '${c.claimedAt.hour.toString().padLeft(2, '0')}:'
                      '${c.claimedAt.minute.toString().padLeft(2, '0')}',
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}
