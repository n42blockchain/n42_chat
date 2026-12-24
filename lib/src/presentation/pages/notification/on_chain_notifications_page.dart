import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../domain/entities/on_chain_notification_entity.dart';
import '../../blocs/on_chain_notification/on_chain_notification_bloc.dart';
import '../../blocs/on_chain_notification/on_chain_notification_event.dart';
import '../../blocs/on_chain_notification/on_chain_notification_state.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/me_style_widgets.dart';
import '../../widgets/settings/settings_hub_widgets.dart';
import '../../../core/theme/app_dimensions.dart';

/// 链上事件通知列表页面
///
/// 展示来自 Push Protocol 的链上事件通知，支持分页、刷新和已读管理。
/// 需要在父级注入 [OnChainNotificationBloc]。
class OnChainNotificationsPage extends StatefulWidget {
  const OnChainNotificationsPage({super.key});

  @override
  State<OnChainNotificationsPage> createState() =>
      _OnChainNotificationsPageState();
}

class _OnChainNotificationsPageState extends State<OnChainNotificationsPage> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    context.read<OnChainNotificationBloc>().add(
      const LoadOnChainNotifications(),
    );
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final bloc = context.read<OnChainNotificationBloc>();
    // After a failure the retry row asks; scrolling must not repeat it.
    if (bloc.state.status == OnChainNotificationStatus.failure) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      bloc.add(const LoadMoreOnChainNotifications());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: l10n?.onChainNotificationsTitle ?? 'On-chain Events',
        showBackButton: true,
        onBackPressed: () => Navigator.pop(context),
        actions: [
          BlocBuilder<OnChainNotificationBloc, OnChainNotificationState>(
            buildWhen: (prev, curr) => prev.unreadCount != curr.unreadCount,
            builder: (context, state) {
              if (state.unreadCount == 0) return const SizedBox.shrink();
              return TextButton(
                onPressed: () => context.read<OnChainNotificationBloc>().add(
                  const MarkAllOnChainNotificationsRead(),
                ),
                child: Text(
                  l10n?.onChainMarkAllRead ?? 'Mark all read',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.primaryOnTintOf(context),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: BlocBuilder<OnChainNotificationBloc, OnChainNotificationState>(
        builder: (context, state) {
          if (state.isLoading) {
            return const SettingsSkeleton(groups: [1, 1, 1, 1, 1]);
          }

          final failed = state.status == OnChainNotificationStatus.failure;
          if (failed && state.notifications.isEmpty) {
            return N42EmptyState(
              icon: Icons.cloud_off_outlined,
              title: l10n?.commonLoadFailed ?? 'Failed to load',
              description:
                  l10n?.ui3CheckNetworkRetry ??
                  'Please check your network and try again',
              buttonText: l10n?.commonRetry ?? 'Retry',
              onButtonPressed: () => context
                  .read<OnChainNotificationBloc>()
                  .add(const LoadOnChainNotifications()),
            );
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: state.notifications.isEmpty
                // Scrollable, so an empty list can be pulled to refresh too.
                ? LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: SizedBox(
                        height: constraints.maxHeight,
                        child: N42EmptyState(
                          icon: Icons.notifications_none_outlined,
                          title:
                              l10n?.onChainNoNotifications ??
                              'No on-chain events yet',
                          description: l10n?.onChainNoNotificationsDesc ?? 'Events from subscribed channels will appear here',
                        ),
                      ),
                    ),
                  )
                : ListView.separated(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: settingsPagePadding(context),
                    itemCount:
                        state.notifications.length +
                        (state.hasMore || state.isLoadingMore ? 1 : 0),
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppDimensions.spacingS),
                    itemBuilder: (context, index) {
                      if (index == state.notifications.length) {
                        return failed
                            ? TextButton(
                                onPressed: () => context
                                    .read<OnChainNotificationBloc>()
                                    .add(const LoadMoreOnChainNotifications()),
                                child: Text(
                                  '${l10n?.commonLoadFailed ?? 'Failed to load'}'
                                  ' · ${l10n?.commonRetry ?? 'Retry'}',
                                ),
                              )
                            : const Padding(
                                padding: EdgeInsets.all(AppDimensions.spacing),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              );
                      }
                      final notification = state.notifications[index];
                      return _OnChainNotificationItem(
                        notification: notification,
                        onTap: () => _open(notification),
                      );
                    },
                  ),
          );
        },
      ),
    );
  }

  Future<void> _refresh() {
    final bloc = context.read<OnChainNotificationBloc>();
    final done = bloc.stream
        .firstWhere((state) => !state.isRefreshing, orElse: () => bloc.state)
        // Nothing is emitted when the wallet is gone.
        .timeout(const Duration(seconds: 30), onTimeout: () => bloc.state);
    bloc.add(const RefreshOnChainNotifications());
    return done;
  }

  void _open(OnChainNotificationEntity notification) {
    if (!notification.isRead) {
      context.read<OnChainNotificationBloc>().add(
        MarkOnChainNotificationRead(notification.id),
      );
    }
    final uri = Uri.tryParse(notification.ctaUrl ?? '');
    if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
      launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

// ─────────────────────────────────────────────
// 单条通知列表项
// ─────────────────────────────────────────────

class _OnChainNotificationItem extends StatelessWidget {
  final OnChainNotificationEntity notification;
  final VoidCallback onTap;

  const _OnChainNotificationItem({
    required this.notification,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final unread = !notification.isRead;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
      // Ink (not Container) so the card color does not hide the ripple.
      child: Ink(
        decoration: chatCardDecoration(context),
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spacing,
          vertical: AppDimensions.spacingM,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 频道图标 / 类型图标
            meIconBox(context, _typeIcon),
            const SizedBox(width: AppDimensions.spacingM),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 频道名 + 时间
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          notification.channelName,
                          style: AppTextStyles.bodySmall.copyWith(
                            fontWeight: unread
                                ? FontWeight.w600
                                : FontWeight.normal,
                            color: context.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        _formatTime(context, notification.timestamp),
                        style: AppTextStyles.bodySmall.copyWith(
                          color: context.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.spacingXS),
                  // 标题
                  Text(
                    notification.title,
                    style: AppTextStyles.bodyLarge.copyWith(
                      fontWeight: unread ? FontWeight.w600 : FontWeight.w500,
                      color: context.textPrimary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  // 正文
                  if (notification.body.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      notification.body,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: context.textSecondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  // CTA 链接标识
                  if (notification.ctaUrl != null) ...[
                    const SizedBox(height: AppDimensions.spacingXS),
                    Row(
                      children: [
                        Icon(
                          Icons.open_in_new,
                          size: 12,
                          color: AppColors.primaryOf(context),
                        ),
                        const SizedBox(width: AppDimensions.spacingXS),
                        Text(
                          S.of(context)?.onChainViewDetails ?? 'View details',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.primaryOnTintOf(context),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            // 未读小圆点
            if (unread) ...[
              const SizedBox(width: AppDimensions.spacingS),
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(top: 6),
                decoration: BoxDecoration(
                  color: AppColors.primaryOf(context),
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  IconData get _typeIcon => switch (notification.type) {
    OnChainNotificationType.transfer => Icons.swap_horiz,
    OnChainNotificationType.nft => Icons.image_outlined,
    OnChainNotificationType.defi => Icons.account_balance_outlined,
    OnChainNotificationType.governance => Icons.how_to_vote_outlined,
    OnChainNotificationType.security => Icons.security_outlined,
    OnChainNotificationType.general => Icons.notifications_outlined,
  };

  String _formatTime(BuildContext context, DateTime time) {
    final l10n = S.of(context);
    final now = DateTime.now();
    final diff = now.difference(time);

    if (diff.inMinutes < 1) return l10n?.chatJustNow ?? 'Just now';
    if (diff.inHours < 1) {
      return l10n?.momentMinutesAgo(diff.inMinutes) ?? '${diff.inMinutes}m ago';
    }
    if (diff.inDays < 1) {
      return l10n?.momentHoursAgo(diff.inHours) ?? '${diff.inHours}h ago';
    }
    if (diff.inDays < 7) {
      return l10n?.momentDaysAgo(diff.inDays) ?? '${diff.inDays}d ago';
    }
    return '${time.month}/${time.day}';
  }
}
