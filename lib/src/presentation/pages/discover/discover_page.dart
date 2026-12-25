import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../n42_chat.dart';
import '../../blocs/moment/moment_bloc.dart';
import '../../blocs/moment/moment_event.dart';
import '../../blocs/moment/moment_state.dart';
import '../../blocs/search/search_bloc.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/me_style_widgets.dart';
import '../../widgets/common/n42_app_bar.dart';
import '../game/game_center_page.dart';
import '../mini_app/mini_app_market_page.dart';
import '../moment/moment_list_page.dart';
import '../moment/video_feed_page.dart';
import '../qrcode/scan_qr_page.dart';
import '../search/global_search_page.dart';
import '../space/space_list_page.dart';
import '../voice_room/voice_room_list_page.dart';
import 'channel_discover_page.dart';
import 'listen_page.dart';
import 'nearby_page.dart';
import 'social_hub_page.dart';

/// 发现页面，采用 Me 主页的 V3 分组卡片与菜单模板
class DiscoverPage extends StatelessWidget {
  /// 是否显示 AppBar（嵌入到主框架时可设为 false）
  final bool showAppBar;

  const DiscoverPage({super.key, this.showAppBar = true});

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: showAppBar
          ? N42AppBar(
              title: l10n?.commonDiscover ?? 'Discover',
              showBackButton: false,
            )
          : null,
      body: ListView(
        padding: mePagePadding,
        children: [
          // 朋友圈、Stories & Fun
          meGroupCard(
            context,
            children: [
              _buildMomentsMenuItem(context, l10n),
              meDivider(context),
              meMenuItem(
                context,
                icon: Icons.auto_awesome,
                title: l10n?.ui3StoriesAndFun ?? 'Stories & Fun',
                onTap: () => _openSocialHub(context),
              ),
            ],
          ),

          const SizedBox(height: AppDimensions.spacingM),

          // 扫一扫、搜一搜
          meGroupCard(
            context,
            children: [
              meMenuItem(
                context,
                icon: Icons.qr_code_scanner,
                title: l10n?.commonScan ?? 'Scan',
                onTap: () => _openScanQR(context),
              ),
              meDivider(context),
              meMenuItem(
                context,
                icon: Icons.search,
                title: l10n?.discoverSearchDiscover ?? 'Search',
                onTap: () => _openSearch(context),
              ),
            ],
          ),

          const SizedBox(height: AppDimensions.spacingM),

          // 直播、听一听、看一看
          meGroupCard(
            context,
            children: [
              meMenuItem(
                context,
                icon: Icons.live_tv,
                title: l10n?.discoverLive ?? 'Live',
                onTap: () => _openLive(context),
              ),
              meDivider(context),
              meMenuItem(
                context,
                icon: Icons.headphones,
                title: l10n?.discoverListen ?? 'Listen',
                onTap: () => _openListen(context),
              ),
              meDivider(context),
              meMenuItem(
                context,
                icon: Icons.play_circle_outlined,
                title: l10n?.discoverWatch ?? 'Watch',
                onTap: () => _openWatch(context),
              ),
            ],
          ),

          const SizedBox(height: AppDimensions.spacingM),

          // 语音房、Mini Apps、游戏
          meGroupCard(
            context,
            children: [
              meMenuItem(
                context,
                icon: Icons.graphic_eq,
                title: l10n?.voiceRoomTitle ?? 'Voice Room',
                onTap: () => _openVoiceRooms(context),
              ),
              meDivider(context),
              meMenuItem(
                context,
                icon: Icons.apps_rounded,
                title:
                    l10n?.discoverMiniPrograms ??
                    l10n?.miniAppMarketTitle ??
                    'Mini Apps',
                onTap: () => _openMiniApps(context),
              ),
              meDivider(context),
              meMenuItem(
                context,
                icon: Icons.sports_esports,
                title: l10n?.discoverGames ?? 'Games',
                onTap: () => _openGames(context),
              ),
            ],
          ),

          const SizedBox(height: AppDimensions.spacingM),

          // 社区/Communities
          meGroupCard(
            context,
            children: [
              meMenuItem(
                context,
                icon: Icons.groups,
                title: l10n?.spacesTitle ?? 'Communities',
                onTap: () => _openCommunities(context),
              ),
            ],
          ),

          const SizedBox(height: AppDimensions.spacingM),

          // 附近的人
          meGroupCard(
            context,
            children: [
              meMenuItem(
                context,
                icon: Icons.location_on_outlined,
                title: l10n?.discoverNearbyPeople ?? 'Nearby',
                onTap: () => _openNearby(context),
              ),
            ],
          ),

          const SizedBox(height: AppDimensions.spacingM),

          // 频道发现
          meGroupCard(
            context,
            children: [
              meMenuItem(
                context,
                icon: Icons.campaign,
                title:
                    l10n?.discoverVideoChannels ??
                    l10n?.channelDiscoverTitle ??
                    'Video Channels',
                onTap: () => _openVideoChannels(context),
              ),
              meDivider(context),
              meMenuItem(
                context,
                icon: Icons.groups_2_outlined,
                title: l10n?.channelDiscoverTitle ?? 'Public Channels',
                onTap: () => _openChannelDiscover(context),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMomentsMenuItem(BuildContext context, S? l10n) {
    // 尝试从上层获取 MomentBloc
    MomentBloc? momentBloc;
    try {
      momentBloc = context.read<MomentBloc>();
    } catch (_) {
      // DiscoverPage also works without a MomentBloc in lightweight hosts/tests.
    }

    if (momentBloc == null) {
      return meMenuItem(
        context,
        icon: Icons.photo_library_outlined,
        title: l10n?.commonMoments ?? 'Moments',
        onTap: () => _openMoments(context),
      );
    }

    return BlocBuilder<MomentBloc, MomentState>(
      builder: (context, state) {
        Widget? trailing;
        final unread = state.unreadCount;
        final latestMoment = state.moments.isNotEmpty
            ? state.moments.first
            : null;

        if (unread > 0 || latestMoment != null) {
          trailing = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (latestMoment != null)
                N42Avatar(
                  name: latestMoment.userName,
                  imageUrl: latestMoment.userAvatarUrl,
                  size: 32,
                ),
              if (unread > 0) ...[
                const SizedBox(width: AppDimensions.spacingS),
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.error,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          );
        }

        return meMenuItem(
          context,
          icon: Icons.photo_library_outlined,
          title: l10n?.commonMoments ?? 'Moments',
          trailing: trailing,
          onTap: () => _openMoments(context),
        );
      },
    );
  }

  void _openScanQR(BuildContext context) {
    Navigator.of(context)
        .push<Map<String, dynamic>?>(
          MaterialPageRoute<Map<String, dynamic>?>(
            builder: (_) => const ScanQRPage(),
          ),
        )
        .then((result) {
          if (result == null || !context.mounted) return;
          final roomId = result['roomId'] as String?;
          final userId = result['userId'] as String?;
          if (roomId != null) {
            N42Chat.openConversation(roomId, context: context);
          } else if (userId != null) {
            N42Chat.openUserProfile(userId, context: context);
          }
        });
  }

  void _openSocialHub(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SocialHubPage()));
  }

  void _openMoments(BuildContext context) {
    // 标记已读
    try {
      context.read<MomentBloc>().add(const MarkMomentsAsRead());
    } catch (_) {
      // Skip unread state updates when the optional MomentBloc is absent.
    }

    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const MomentListPage()));
  }

  void _openSearch(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (_) => getIt<SearchBloc>(),
          child: const GlobalSearchPage(),
        ),
      ),
    );
  }

  void _openGames(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const GameCenterPage()));
  }

  void _openVoiceRooms(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const VoiceRoomListPage()));
  }

  /// 「直播」入口：优先打开宿主注入的视频直播（[N42Chat.setLiveEntryHandler]）；
  /// 宿主未注册时回退到语音房列表，保证独立运行/轻量宿主下仍可用。
  void _openLive(BuildContext context) {
    if (N42Chat.invokeOpenLive(context)) return;
    _openVoiceRooms(context);
  }

  void _openMiniApps(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const MiniAppMarketPage(roomId: ''),
      ),
    );
  }

  void _openCommunities(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SpaceListPage()));
  }

  void _openChannelDiscover(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ChannelDiscoverPage()),
    );
  }

  void _openVideoChannels(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const VideoFeedPage(creatorActions: true),
      ),
    );
  }

  void _openListen(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const ListenPage()));
  }

  void _openWatch(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const VideoFeedPage()));
  }

  void _openNearby(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const NearbyPage()));
  }
}
