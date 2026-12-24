import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_colors.dart';
import '../../../core/utils/a11y_l10n.dart';
import '../../../core/utils/matrix_utils.dart' as mx_utils;
import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../../domain/entities/group_album_entity.dart';
import '../../../domain/repositories/message_repository.dart';
import '../../blocs/group_album/group_album_bloc.dart';
import '../../blocs/group_album/group_album_event.dart';
import '../../blocs/group_album/group_album_state.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/community/community_parts.dart';
import '../media/media_preview_page.dart';
import '../../../core/theme/app_dimensions.dart';

/// 群相册页面
class GroupAlbumPage extends StatelessWidget {
  final String roomId;
  final String groupName;

  /// 嵌入模式：为 true 时不显示 Scaffold+AppBar，仅返回内容部分
  final bool embedded;

  const GroupAlbumPage({
    super.key,
    required this.roomId,
    required this.groupName,
    this.embedded = false,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => GroupAlbumBloc(
        messageRepository: GetIt.instance<IMessageRepository>(),
      )..add(LoadGroupAlbum(roomId: roomId)),
      child: _GroupAlbumView(groupName: groupName, embedded: embedded),
    );
  }
}

class _GroupAlbumView extends StatefulWidget {
  final String groupName;
  final bool embedded;

  const _GroupAlbumView({required this.groupName, this.embedded = false});

  @override
  State<_GroupAlbumView> createState() => _GroupAlbumViewState();
}

class _GroupAlbumViewState extends State<_GroupAlbumView> {
  void _loadMoreIfNeeded(ScrollMetrics metrics) {
    if (metrics.extentAfter < 600) {
      final state = context.read<GroupAlbumBloc>().state;
      if (state.hasMore &&
          !state.isLoading &&
          !state.isLoadingMore &&
          state.error == null) {
        context.read<GroupAlbumBloc>().add(const LoadMoreAlbum());
      }
    }
  }

  Widget _buildFilters(BuildContext context) {
    final l10n = S.of(context);
    final filters = [
      (l10n?.commonAll ?? 'All', AlbumFilter.none),
      (l10n?.groupImages ?? 'Images', AlbumFilter.imagesOnly),
      (l10n?.groupVideos ?? 'Videos', AlbumFilter.videosOnly),
    ];
    return BlocSelector<GroupAlbumBloc, GroupAlbumState, AlbumFilter>(
      selector: (state) => state.filter,
      builder: (context, current) => CommunityFilterBar(
        labels: [for (final (label, _) in filters) label],
        selectedIndex: filters.indexWhere((f) => f.$2 == current),
        onSelected: (index) => context.read<GroupAlbumBloc>().add(
          ChangeAlbumFilter(filters[index].$2),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    return BlocBuilder<GroupAlbumBloc, GroupAlbumState>(
      builder: (context, state) {
        final l10n = S.of(context);
        if (state.media.isEmpty) {
          if (state.isLoading) return const _AlbumSkeleton();
          if (state.error != null) {
            return CommunityErrorState(
              onRetry: () =>
                  context.read<GroupAlbumBloc>().add(const RefreshGroupAlbum()),
            );
          }
        }

        final groups = state.filteredDateGroups;
        if (groups.isEmpty && !state.hasMore) {
          return N42EmptyState(
            icon: Icons.photo_library_outlined,
            iconSize: 56,
            title: l10n?.groupNoMedia ?? 'No media',
            description:
                l10n?.groupNoMediaDescription ??
                'No photos or videos in this group yet',
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            final bloc = context.read<GroupAlbumBloc>();
            final done = bloc.stream
                .firstWhere((s) => !s.isLoading)
                .timeout(
                  const Duration(seconds: 15),
                  onTimeout: () => bloc.state,
                );
            bloc.add(const RefreshGroupAlbum());
            await done;
          },
          // Also fires when the content is too short to scroll.
          child: NotificationListener<ScrollMetricsNotification>(
            onNotification: (notification) {
              _loadMoreIfNeeded(notification.metrics);
              return false;
            },
            child: NotificationListener<ScrollUpdateNotification>(
              onNotification: (notification) {
                _loadMoreIfNeeded(notification.metrics);
                return false;
              },
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(child: _buildStats(context, state)),
                  for (final group in groups) ..._buildDateGroup(group),
                  SliverToBoxAdapter(child: _buildFooter(state)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFooter(GroupAlbumState state) {
    if (state.error != null) {
      return Center(
        child: N42Button.text(
          text: S.of(context)?.commonTapToRetry ?? 'Tap to retry',
          onPressed: () => context.read<GroupAlbumBloc>().add(
            state.hasMore ? const LoadMoreAlbum() : const RefreshGroupAlbum(),
          ),
        ),
      );
    }
    if (state.hasMore && !state.isLoadingMore) {
      return Center(
        child: N42Button.text(
          text: S.of(context)?.ui3LoadMore ?? 'Load more',
          onPressed: () =>
              context.read<GroupAlbumBloc>().add(const LoadMoreAlbum()),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(AppDimensions.spacingL),
      child: state.isLoadingMore ? const N42Loading(size: 20) : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = Column(
      children: [
        _buildFilters(context),
        Expanded(child: _buildContent(context)),
      ],
    );
    // 嵌入模式：不显示 Scaffold+AppBar，仅返回内容部分
    if (widget.embedded) return content;

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(title: S.of(context)?.groupAlbum ?? 'Group Album'),
      body: content,
    );
  }

  Widget _buildStats(BuildContext context, GroupAlbumState state) {
    final l10n = S.of(context);
    final stats = state.stats;
    // Only loaded media is counted, so the figures are lower bounds until
    // the whole history is in.
    final suffix = state.hasMore ? '+' : '';
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.spacing,
        AppDimensions.spacingS,
        AppDimensions.spacing,
        AppDimensions.spacingXS,
      ),
      child: Wrap(
        spacing: AppDimensions.spacingL,
        runSpacing: AppDimensions.spacingS,
        crossAxisAlignment: WrapCrossAlignment.end,
        children: [
          _buildStatItem(
            '${stats.totalCount}$suffix',
            l10n?.groupTotal ?? 'Total',
          ),
          _buildStatItem(
            '${stats.imageCount}$suffix',
            l10n?.groupImages ?? 'Images',
          ),
          _buildStatItem(
            '${stats.videoCount}$suffix',
            l10n?.groupVideos ?? 'Videos',
          ),
          _buildStatItem(stats.formattedTotalSize, l10n?.groupSize ?? 'Size'),
        ],
      ),
    );
  }

  Widget _buildStatItem(String value, String label) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: value,
            style: AppTextStyles.headlineSmall.copyWith(
              color: context.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          TextSpan(text: ' $label'),
        ],
      ),
      style: AppTextStyles.bodySmall.copyWith(color: context.textSecondary),
    );
  }

  String _dateTitle(DateTime date) {
    final now = DateTime.now();
    final days = DateTime.utc(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime.utc(date.year, date.month, date.day)).inDays;
    if (days == 0) return S.of(context)?.favoriteToday ?? 'Today';
    if (days == 1) return S.of(context)?.favoriteYesterday ?? 'Yesterday';
    return MaterialLocalizations.of(context).formatShortDate(date);
  }

  List<Widget> _buildDateGroup(AlbumDateGroup group) {
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.spacing,
            AppDimensions.spacing,
            AppDimensions.spacing,
            AppDimensions.spacingS,
          ),
          child: Semantics(
            header: true,
            child: Text(
              _dateTitle(group.date),
              style: AppTextStyles.headlineSmall.copyWith(
                color: context.textPrimary,
              ),
            ),
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: AppDimensions.spacing),
        sliver: SliverGrid.builder(
          gridDelegate: _albumGrid,
          itemCount: group.media.length,
          itemBuilder: (context, index) =>
              _buildMediaItem(context, group.media[index]),
        ),
      ),
    ];
  }

  Widget _buildMediaItem(BuildContext context, AlbumMediaEntity media) {
    // A video without a thumbnail must not download the clip as an image.
    final url = media.thumbnailUrl ?? (media.isVideo ? null : media.httpUrl);
    final cacheWidth =
        (context.screenWidth / _albumGrid.crossAxisCount) *
        context.devicePixelRatio;
    final placeholder = ColoredBox(
      color: ChatColors.of(context).placeholderTile,
      child: Icon(
        media.isVideo ? Icons.videocam_outlined : Icons.image_outlined,
        color: context.textSupporting,
      ),
    );

    return Semantics(
      button: true,
      label: media.isVideo
          ? S.of(context)?.groupVideos ?? 'Videos'
          : A11yL10n.of(context).image,
      child: GestureDetector(
        onTap: () => _viewMedia(context, media),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (url == null || url.isEmpty)
                placeholder
              else
                CachedNetworkImage(
                  imageUrl: url,
                  httpHeaders:
                      mx_utils.MatrixUtils.buildAuthenticatedMediaHeaders(
                        url,
                        client: MatrixClientManager.instance.client,
                      ),
                  memCacheWidth: cacheWidth.round(),
                  fit: BoxFit.cover,
                  placeholder: (_, _) =>
                      ColoredBox(color: ChatColors.of(context).placeholderTile),
                  errorWidget: (_, _, _) => placeholder,
                ),
              if (media.isVideo)
                Positioned(
                  right: 6,
                  bottom: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusFull,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 14,
                        ),
                        if (media.formattedDuration != null) ...[
                          const SizedBox(width: 2),
                          Text(
                            media.formattedDuration!,
                            style: AppTextStyles.caption.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _viewMedia(BuildContext context, AlbumMediaEntity media) {
    final state = context.read<GroupAlbumBloc>().state;
    final allMedia = state.filteredDateGroups.expand((g) => g.media).toList();

    final index = allMedia.indexWhere((m) => m.eventId == media.eventId);

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MediaPreviewPage(
          items: allMedia
              .map(
                (m) => MediaItem(
                  url: m.httpUrl ?? '',
                  thumbnailUrl: m.thumbnailUrl,
                  isVideo: m.isVideo,
                  senderName: m.senderName,
                  sentAt: m.sentAt,
                ),
              )
              .toList(),
          initialIndex: index >= 0 ? index : 0,
        ),
      ),
    );
  }
}

const _albumGrid = SliverGridDelegateWithFixedCrossAxisCount(
  crossAxisCount: 3,
  mainAxisSpacing: AppDimensions.spacingXS,
  crossAxisSpacing: AppDimensions.spacingXS,
);

class _AlbumSkeleton extends StatelessWidget {
  const _AlbumSkeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: S.of(context)?.commonLoading ?? 'Loading...',
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppDimensions.spacing),
        gridDelegate: _albumGrid,
        itemCount: 15,
        itemBuilder: (context, _) => DecoratedBox(
          decoration: BoxDecoration(
            color: ChatColors.of(context).placeholderTile,
            borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          ),
        ),
      ),
    );
  }
}
