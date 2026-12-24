import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/theme/chat_contrast.dart';

class RedPacketDetailPage extends StatelessWidget {
  /// 发送者名称
  final String senderName;

  /// 发送者头像
  final String? senderAvatar;

  /// 红包祝福语
  final String? greeting;

  /// 当前用户领取的金额（null 表示未领取）
  final String? claimedAmount;

  /// 代币类型
  final String token;

  /// 是否已领取
  final bool isClaimed;

  /// 领取者列表
  final List<RedPacketClaimer>? claimers;

  // ── Stats (optional — shown as summary bar above claim list)
  final int? totalCount;
  final int? claimedCount;
  final String? totalAmount;

  /// Whether packets can still be claimed, so an unclaimed packet is not
  /// reported as expired or empty.
  final bool isActive;

  const RedPacketDetailPage({
    super.key,
    required this.senderName,
    this.senderAvatar,
    this.greeting,
    this.claimedAmount,
    this.token = 'CNY',
    this.isClaimed = false,
    this.claimers,
    this.totalCount,
    this.claimedCount,
    this.totalAmount,
    this.isActive = false,
  });

  /// Festive ground of the header; white text on it is 4.9:1.
  static const Color _red = Color(0xFFD63030);
  static const Color _gold = Color(0xFFFFE08A);

  String _currencyUnit(BuildContext context) {
    switch (token) {
      case 'CNY':
        return S.of(context)?.commonYuan ?? 'CNY';
      case 'ETH':
        return 'ETH';
      case 'BTC':
        return 'BTC';
      default:
        return token;
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = claimers ?? const <RedPacketClaimer>[];
    return Scaffold(
      backgroundColor: context.pageBackground,
      // The header continues under the bar, so no seam shows between them.
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: _red,
        foregroundColor: AppColors.onMedia,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(AppIcons.back, size: AppDimensions.iconSizeSmall),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        ),
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _buildHeader(context)),
          if (totalCount != null)
            SliverToBoxAdapter(
              child: _StatsBar(
                claimedCount: claimedCount ?? 0,
                totalCount: totalCount!,
                totalAmount: totalAmount,
                currencyUnit: _currencyUnit(context),
              ),
            ),
          if (rows.isNotEmpty)
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                AppDimensions.spacing,
                totalCount == null ? AppDimensions.spacingXL : 0,
                AppDimensions.spacing,
                0,
              ),
              sliver: DecoratedSliver(
                decoration: chatCardDecoration(context),
                sliver: SliverList.builder(
                  itemCount: rows.length,
                  itemBuilder: (context, index) => _ClaimerRow(
                    claimer: rows[index],
                    currencyUnit: _currencyUnit(context),
                  ),
                ),
              ),
            ),
          SliverToBoxAdapter(
            child: SizedBox(
              height:
                  AppDimensions.spacingXL +
                  MediaQuery.paddingOf(context).bottom,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final l10n = S.of(context);
    const onRed = AppColors.onMedia;
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppDimensions.spacingXL,
        MediaQuery.paddingOf(context).top + kToolbarHeight,
        AppDimensions.spacingXL,
        AppDimensions.spacingXXL,
      ),
      decoration: const BoxDecoration(
        color: _red,
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(AppDimensions.dialogRadius),
        ),
      ),
      child: Column(
        children: [
          _Avatar(
            name: senderName,
            url: senderAvatar,
            size: AppDimensions.avatarSizeConversation,
            background: Colors.white24,
            foreground: onRed,
          ),
          const SizedBox(height: AppDimensions.spacingM),
          Text(
            l10n?.commonSenderSentRedPacket(senderName) ??
                '$senderName sent a red packet',
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.headlineSmall.copyWith(color: onRed),
          ),
          const SizedBox(height: AppDimensions.spacingXS),
          Text(
            greeting ?? l10n?.commonRedPacketDefaultGreeting ?? 'Best wishes',
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodyMedium.copyWith(color: onRed),
          ),
          const SizedBox(height: AppDimensions.spacingXL),
          if (isClaimed && claimedAmount != null) ...[
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text.rich(
                TextSpan(
                  text: claimedAmount,
                  children: [
                    TextSpan(
                      text: ' ${_currencyUnit(context)}',
                      style: AppTextStyles.headlineSmall.copyWith(color: _gold),
                    ),
                  ],
                ),
                style: const TextStyle(
                  color: _gold,
                  fontSize: 52,
                  height: 1.15,
                  fontWeight: FontWeight.w700,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.spacingXS),
            Text(
              l10n?.commonSavedToBalance ??
                  'Saved to balance, can transfer directly',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(color: onRed),
            ),
          ] else
            Text(
              isActive
                  ? l10n?.ui3RedPacketActive ?? 'Active'
                  : l10n?.commonRedPacketExpiredOrEmpty ??
                        'Red packet expired/all claimed',
              textAlign: TextAlign.center,
              style: AppTextStyles.headlineSmall.copyWith(color: onRed),
            ),
        ],
      ),
    );
  }
}

/// Initial or network avatar, decoded at its drawn size.
class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.name,
    required this.url,
    required this.size,
    required this.background,
    required this.foreground,
  });

  final String name;
  final String? url;
  final double size;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final hasImage = url != null && url!.isNotEmpty;
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: background,
      foregroundImage: hasImage
          ? ResizeImage(
              NetworkImage(url!),
              width: (size * MediaQuery.devicePixelRatioOf(context)).round(),
              policy: ResizeImagePolicy.fit,
            )
          : null,
      onForegroundImageError: hasImage ? (_, _) {} : null,
      child: Text(
        name.isNotEmpty ? name.characters.first : '?',
        style: AppTextStyles.headlineSmall.copyWith(color: foreground),
      ),
    );
  }
}

class _StatsBar extends StatelessWidget {
  final int claimedCount;
  final int totalCount;
  final String? totalAmount;
  final String currencyUnit;

  const _StatsBar({
    required this.claimedCount,
    required this.totalCount,
    required this.totalAmount,
    required this.currencyUnit,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    final style = AppTextStyles.bodySmall.copyWith(
      color: context.textSecondary,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.spacing * 2,
        AppDimensions.spacingXL,
        AppDimensions.spacing * 2,
        AppDimensions.spacingS,
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: AppDimensions.spacingM,
        children: [
          Text(
            l10n?.redPacketStats(claimedCount, totalCount) ??
                '$claimedCount / $totalCount claimed',
            style: style,
          ),
          if (totalAmount != null)
            Text(
              '${l10n?.redPacketStatsTotal ?? 'total'} '
              '$totalAmount $currencyUnit',
              style: style,
            ),
        ],
      ),
    );
  }
}

class _ClaimerRow extends StatelessWidget {
  final RedPacketClaimer claimer;
  final String currencyUnit;

  const _ClaimerRow({required this.claimer, required this.currencyUnit});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spacing,
        vertical: AppDimensions.spacingM,
      ),
      child: Row(
        children: [
          _Avatar(
            name: claimer.name,
            url: claimer.avatarUrl,
            size: AppDimensions.avatarSizeChat,
            background: AppColors.disabledBgOf(context.isDarkMode),
            foreground: context.textSecondary,
          ),
          const SizedBox(width: AppDimensions.spacingM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  claimer.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyLarge.copyWith(
                    color: context.textPrimary,
                  ),
                ),
                if (claimer.claimTime != null)
                  Text(
                    claimer.claimTime!,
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
                '${claimer.amount} $currencyUnit',
                style: AppTextStyles.bodyLarge.copyWith(
                  color: context.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (claimer.isBestLuck)
                _BestLuckBadge(
                  label: S.of(context)?.redPacketBestLuck ?? 'Best Luck',
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BestLuckBadge extends StatelessWidget {
  final String label;

  const _BestLuckBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    final color = ChatContrast.onTint(
      AppColors.warning,
      [context.surfaceColor],
      dark: context.isDarkMode,
      alpha: 0,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.emoji_events_rounded,
          size: AppDimensions.iconSizeXSmall,
          color: color,
        ),
        const SizedBox(width: 2),
        Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

// ─── Data models ─────────────────────────────────────────────────────────────

/// Display model for a single claim row in the detail page.
class RedPacketClaimer {
  final String name;
  final String? avatarUrl;
  final String amount;
  final String? claimTime;

  /// Whether this claimer holds the "best luck" position (highest amount).
  final bool isBestLuck;

  const RedPacketClaimer({
    required this.name,
    this.avatarUrl,
    required this.amount,
    this.claimTime,
    this.isBestLuck = false,
  });
}

/// 确认收款弹窗
class ConfirmReceiveDialog extends StatelessWidget {
  final String senderName;
  final String amount;
  final String token;
  final String? memo;
  final VoidCallback onConfirm;

  const ConfirmReceiveDialog({
    super.key,
    required this.senderName,
    required this.amount,
    required this.token,
    this.memo,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: 300,
        padding: const EdgeInsets.all(AppDimensions.spacingXL),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppDimensions.radiusL),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: const Color(0xFFF9A825).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.account_balance_wallet,
                size: 32,
                color: Color(0xFFF9A825),
              ),
            ),
            const SizedBox(height: AppDimensions.spacing),

            Text(
              S.of(context)?.commonReceivedTransfer ?? 'Received Transfer',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 18,
                height: 1.3,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppDimensions.spacingS),

            Text(
              S.of(context)?.commonFromSender(senderName) ?? 'From $senderName',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                height: 1.3,
                color: context.textTertiary,
              ),
            ),
            const SizedBox(height: AppDimensions.spacingXL),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  amount,
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFF9A825),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    ' $token',
                    style: const TextStyle(
                      fontSize: 16,
                      color: Color(0xFFF9A825),
                    ),
                  ),
                ),
              ],
            ),

            if (memo != null && memo!.isNotEmpty) ...[
              const SizedBox(height: AppDimensions.spacingM),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.spacing,
                  vertical: AppDimensions.spacingS,
                ),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                ),
                child: Text(
                  memo!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: context.textTertiary,
                  ),
                ),
              ),
            ],

            const SizedBox(height: AppDimensions.spacingXL),

            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                onPressed: () {
                  onConfirm();
                  Navigator.of(context).pop();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF9A825),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  S.of(context)?.commonConfirmReceive ?? 'Confirm Receipt',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
