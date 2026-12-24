import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../n42_chat.dart';
import '../../blocs/moment/moment_bloc.dart';
import '../../blocs/moment/moment_event.dart';
import '../../blocs/moment/moment_state.dart';
import '../../blocs/search/search_bloc.dart';
import '../../widgets/common/common_widgets.dart';
import '../game/game_center_page.dart';
import '../mini_app/mini_app_market_page.dart';
import '../moment/moment_list_page.dart';
import '../moment/video_feed_page.dart';
import '../qrcode/scan_qr_page.dart';
import '../search/global_search_page.dart';
import 'social_hub_page.dart';
import '../space/space_list_page.dart';
import '../voice_room/voice_room_list_page.dart';
import 'listen_page.dart';
import 'nearby_page.dart';
import 'channel_discover_page.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';

/// 发现页面（仿微信）
class DiscoverPage extends StatelessWidget {
  /// 是否显示 AppBar（嵌入到主框架时可设为 false）
  final bool showAppBar;

  const DiscoverPage({super.key, this.showAppBar = true});

  @override
  Widget build(BuildContext context) {
    final bgColor = context.pageBackground;

    final l10n = S.of(context);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: showAppBar
          ? N42AppBar(
              title: l10n?.commonDiscover ?? 'Discover',
              showBackButton: false,
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: AppDimensions.spacingS),
        children: [
          // Friends first: the entries opened most often.
          _buildGroupCard(context, [
            _buildMomentsMenuItem(context, l10n),
            _buildMenuItem(
              context,
              icon: Icons.auto_awesome_outlined,
              title: l10n?.ui3StoriesAndFun ?? 'Stories & Fun',
              onTap: () => _openSocialHub(context),
            ),
          ]),
          // Tools.
          _buildGroupCard(context, [
            _buildMenuItem(
              context,
              icon: Icons.qr_code_scanner,
              title: l10n?.commonScan ?? 'Scan',
              onTap: () => _openScanQR(context),
            ),
            _buildMenuItem(
              context,
              icon: AppIcons.search,
              title: l10n?.discoverSearchDiscover ?? 'Search',
              onTap: () => _openSearch(context),
            ),
          ]),
          // Watch and listen.
          _buildGroupCard(context, [
            _buildMenuItem(
              context,
              icon: Icons.video_library_outlined,
              title:
                  l10n?.discoverVideoChannels ??
                  l10n?.channelDiscoverTitle ??
                  'Video Channels',
              onTap: () => _openVideoChannels(context),
            ),
            _buildMenuItem(
              context,
              icon: Icons.play_circle_outline,
              title: l10n?.discoverWatch ?? 'Watch',
              onTap: () => _openWatch(context),
            ),
            _buildMenuItem(
              context,
              icon: Icons.sensors,
              title: l10n?.discoverLive ?? 'Live',
              onTap: () => _openLive(context),
            ),
            _buildMenuItem(
              context,
              icon: Icons.headphones,
              title: l10n?.discoverListen ?? 'Listen',
              onTap: () => _openListen(context),
            ),
          ]),
          // People and public places.
          _buildGroupCard(context, [
            _buildMenuItem(
              context,
              icon: Icons.campaign_outlined,
              title: l10n?.channelDiscoverTitle ?? 'Public Channels',
              onTap: () => _openChannelDiscover(context),
            ),
            _buildMenuItem(
              context,
              icon: Icons.groups_outlined,
              title: l10n?.spacesTitle ?? 'Communities',
              onTap: () => _openCommunities(context),
            ),
            _buildMenuItem(
              context,
              icon: Icons.graphic_eq,
              title: l10n?.voiceRoomTitle ?? 'Voice Room',
              onTap: () => _openVoiceRooms(context),
            ),
            _buildMenuItem(
              context,
              icon: Icons.near_me_outlined,
              title: l10n?.discoverNearbyPeople ?? 'Nearby',
              onTap: () => _openNearby(context),
            ),
          ]),
          // Apps and games.
          _buildGroupCard(context, [
            _buildMenuItem(
              context,
              icon: Icons.apps_rounded,
              title:
                  l10n?.discoverMiniPrograms ??
                  l10n?.miniAppMarketTitle ??
                  'Mini Apps',
              onTap: () => _openMiniApps(context),
            ),
            _buildMenuItem(
              context,
              icon: Icons.sports_esports_outlined,
              title: l10n?.discoverGames ?? 'Games',
              onTap: () => _openGames(context),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildGroupCard(BuildContext context, List<Widget> rows) {
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppDimensions.spacing,
        0,
        AppDimensions.spacing,
        AppDimensions.spacingM,
      ),
      clipBehavior: Clip.antiAlias,
      decoration: chatCardDecoration(context),
      child: Column(mainAxisSize: MainAxisSize.min, children: rows),
    );
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spacing,
              vertical: AppDimensions.spacingS,
            ),
            child: Row(
              children: [
                Icon(icon, size: 24, color: context.textSecondary),
                const SizedBox(width: AppDimensions.spacing),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyLarge.copyWith(
                      color: context.textPrimary,
                    ),
                  ),
                ),
                ?trailing,
                Icon(AppIcons.chevron, color: context.textTertiary, size: 20),
              ],
            ),
          ),
        ),
      ),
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

  Widget _buildMomentsMenuItem(BuildContext context, S? l10n) {
    // 尝试从上层获取 MomentBloc
    MomentBloc? momentBloc;
    try {
      momentBloc = context.read<MomentBloc>();
    } catch (_) {
      // DiscoverPage also works without a MomentBloc in lightweight hosts/tests.
    }

    if (momentBloc == null) {
      return _buildMenuItem(
        context,

        icon: Icons.photo_library_outlined,
        title: l10n?.commonMoments ?? 'Moments',
        onTap: () => _openMoments(context),
      );
    }

    return BlocBuilder<MomentBloc, MomentState>(
      // Only the badge and the latest author are shown here.
      buildWhen: (a, b) =>
          a.unreadCount != b.unreadCount ||
          a.moments.firstOrNull != b.moments.firstOrNull,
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

        return _buildMenuItem(
          context,

          icon: Icons.photo_library_outlined,
          title: l10n?.commonMoments ?? 'Moments',
          trailing: trailing,
          onTap: () => _openMoments(context),
        );
      },
    );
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
