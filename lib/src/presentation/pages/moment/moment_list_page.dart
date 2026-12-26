import 'dart:math' as math;

import '../../widgets/common/user_report_dialog.dart';
import 'moment_author_navigation.dart';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../../core/utils/matrix_utils.dart' as mx_utils;
import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../../domain/entities/contact_entity.dart';
import '../../../domain/entities/moment_entity.dart';
import '../../blocs/contact/contact_bloc.dart';
import '../../blocs/moment/moment_bloc.dart';
import '../../blocs/moment/moment_event.dart';
import '../../blocs/moment/moment_state.dart';
import '../../widgets/common/common_widgets.dart';
import '../chat/viewers/video_player_page.dart';
import 'create_moment_page.dart';
import 'moment_forward_sheet.dart';
import 'moment_detail_page.dart';
import 'video_feed_page.dart';
import '../../../core/utils/debug_log.dart';

/// 朋友圈列表页面
class MomentListPage extends StatelessWidget {
  /// 查看特定用户的朋友圈时传入
  final String? userId;
  final String? userName;
  final String? userAvatarUrl;

  const MomentListPage({
    super.key,
    this.userId,
    this.userName,
    this.userAvatarUrl,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) {
        final bloc = getIt<MomentBloc>();
        if (userId != null) {
          bloc.add(LoadUserMoments(userId!));
        } else {
          bloc.add(const LoadMoments());
        }
        bloc.add(SubscribeMoments(userId: userId));
        return bloc;
      },
      child: _MomentListView(
        userId: userId,
        userName: userName,
        userAvatarUrl: userAvatarUrl,
      ),
    );
  }
}

class _MomentListView extends StatefulWidget {
  final String? userId;
  final String? userName;
  final String? userAvatarUrl;

  const _MomentListView({this.userId, this.userName, this.userAvatarUrl});

  @override
  State<_MomentListView> createState() => _MomentListViewState();
}

class _MomentListViewState extends State<_MomentListView> {
  final ScrollController _scrollController = ScrollController();
  String? _myDisplayName;
  String? _myAvatarUrl;
  bool _isActionMenuVisible = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    if (!_isUserMode) {
      _loadMyProfile();
    }
  }

  Future<void> _loadMyProfile() async {
    try {
      final client = MatrixClientManager.instance.client;
      if (client != null && client.isLogged()) {
        final userId = client.userID;
        if (userId != null) {
          final profile = await client.getUserProfile(userId);
          if (mounted) {
            setState(() {
              _myDisplayName = profile.displayname;
              _myAvatarUrl = profile.avatarUrl?.toString();
            });
          }
        }
      }
    } catch (e) {
      debugLog('Failed to load my profile for moments: $e');
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  bool get _isUserMode => widget.userId != null;

  String _getCurrentUserId() {
    return MatrixClientManager.instance.client?.userID ?? '';
  }

  String _getCurrentUserName() {
    // 优先使用从 profile 获取的真实显示名
    if (_myDisplayName != null && _myDisplayName!.isNotEmpty) {
      return _myDisplayName!;
    }
    // 后备：从 userId 提取 localpart
    final client = MatrixClientManager.instance.client;
    if (client == null) return '';
    final userId = client.userID ?? '';
    return userId.startsWith('@')
        ? userId.substring(1).split(':').first
        : userId;
  }

  // Rebuilding the id set for every tile is O(contacts) per row.
  List<ContactEntity>? _friendSource;
  Set<String> _friendIds = const {};

  Set<String> _getFriendIds() {
    final contactBloc = context.read<ContactBloc?>();
    if (contactBloc == null) {
      return {};
    }
    try {
      final contactState = contactBloc.state;
      if (contactState.isLoaded) {
        if (!identical(_friendSource, contactState.contacts)) {
          _friendSource = contactState.contacts;
          _friendIds = contactState.contacts.map((c) => c.userId).toSet();
        }
        return _friendIds;
      }
    } catch (e) {
      debugLog('Error: $e');
    }
    return {};
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      context.read<MomentBloc>().add(LoadMoreMoments(userId: widget.userId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = S.of(context);

    return Scaffold(
      backgroundColor: context.pageBackground,
      body: CustomScrollView(
        controller: _scrollController,
        slivers: [
          // 顶部封面和头像
          N42SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: _buildCoverSection(context, isDark),
            ),
            title: _isUserMode
                ? (s?.momentUserMoments(widget.userName ?? '') ??
                      '${widget.userName}\'s Moments')
                : (s?.commonMoments ?? 'Moments'),
            actions: [
              if (!_isUserMode)
                IconButton(
                  icon: Icon(
                    Icons.video_collection_outlined,
                    color: AppColors.primaryOf(context),
                  ),
                  tooltip: s?.ui3MomentVideos ?? 'Videos',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const VideoFeedPage(),
                    ),
                  ),
                ),
              if (!_isUserMode)
                IconButton(
                  icon: Icon(
                    Icons.camera_alt_outlined,
                    color: AppColors.primaryOf(context),
                  ),
                  tooltip: s?.ui3MomentCreateTitle ?? 'Create Moment',
                  onPressed: () => _openCreateMoment(context),
                ),
            ],
          ),

          // 动态列表
          BlocBuilder<MomentBloc, MomentState>(
            builder: (context, state) {
              if (state.isLoading && state.moments.isEmpty) {
                return const _MomentSkeleton();
              }

              if (state.moments.isEmpty && state.hasError) {
                return SliverFillRemaining(
                  child: N42EmptyState.error(
                    title: s?.commonLoadFailed ?? 'Failed to load',
                    description: s?.ui3CheckNetworkRetry,
                    buttonText: s?.commonRetry ?? 'Retry',
                    onButtonPressed: () => context.read<MomentBloc>().add(
                      _isUserMode
                          ? LoadUserMoments(widget.userId!)
                          : const LoadMoments(),
                    ),
                  ),
                );
              }

              if (state.moments.isEmpty) {
                return SliverFillRemaining(
                  child: N42EmptyState(
                    title: s?.momentNoMomentsYet ?? 'No moments yet',
                    icon: Icons.photo_library_outlined,
                    iconSize: 64,
                  ),
                );
              }

              return SliverPadding(
                // Keeps the last post clear of the create button.
                padding: EdgeInsets.only(
                  top: AppDimensions.spacingS,
                  bottom: 88 + MediaQuery.paddingOf(context).bottom,
                ),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      if (index >= state.moments.length) {
                        if (state.isLoadingMore) {
                          return const Padding(
                            padding: EdgeInsets.all(16),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        return const SizedBox.shrink();
                      }

                      return _MomentTile(
                        moment: state.moments[index],
                        isDark: isDark,
                        friendIds: _getFriendIds(),
                        currentUserId: _getCurrentUserId(),
                        onActionMenuVisibilityChanged: _isUserMode
                            ? null
                            : (visible) {
                                if (!mounted ||
                                    _isActionMenuVisible == visible) {
                                  return;
                                }
                                setState(() {
                                  _isActionMenuVisible = visible;
                                });
                              },
                      );
                    },
                    childCount: state.moments.length + (state.hasMore ? 1 : 0),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      floatingActionButton: _isUserMode || _isActionMenuVisible
          ? null
          : FloatingActionButton(
              tooltip: s?.ui3MomentCreateTitle ?? 'Create Moment',
              backgroundColor: AppColors.primaryFillOf(context),
              foregroundColor: Colors.white,
              elevation: 0,
              onPressed: () => _openCreateMoment(context),
              child: const Icon(Icons.add),
            ),
    );
  }

  Widget _buildCoverSection(BuildContext context, bool isDark) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Tone only: no cover photo exists, and the bar title and actions
        // must stay readable over it.
        ColoredBox(
          color: Color.alphaBlend(
            AppColors.primaryOf(context).withValues(alpha: isDark ? 0.18 : 0.1),
            context.pageBackground,
          ),
        ),

        // 用户信息
        Positioned(
          left: AppDimensions.spacing,
          right: AppDimensions.spacing,
          bottom: AppDimensions.spacing,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  _isUserMode ? (widget.userName ?? '') : _getCurrentUserName(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.headlineMedium.copyWith(
                    color: context.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: context.surfaceColor, width: 2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: N42Avatar(
                  name: _isUserMode
                      ? (widget.userName ?? '')
                      : _getCurrentUserName(),
                  imageUrl: _isUserMode ? widget.userAvatarUrl : _myAvatarUrl,
                  size: 64,
                  borderRadius: 6,
                  onTap: !_isUserMode
                      ? null
                      : () => openMomentAuthor(
                          context,
                          userId: widget.userId!,
                          displayName: widget.userName ?? widget.userId!,
                          avatarUrl: widget.userAvatarUrl,
                        ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _openCreateMoment(BuildContext context) {
    final contacts = context.read<ContactBloc?>();
    final moments = context.read<MomentBloc>();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider<MomentBloc>.value(value: moments),
            if (contacts != null)
              BlocProvider<ContactBloc>.value(value: contacts),
          ],
          child: const CreateMomentPage(),
        ),
      ),
    );
  }
}

/// 单条动态组件
class _MomentTile extends StatelessWidget {
  final MomentEntity moment;
  final bool isDark;
  final Set<String> friendIds;
  final String currentUserId;
  final ValueChanged<bool>? onActionMenuVisibilityChanged;

  const _MomentTile({
    required this.moment,
    required this.isDark,
    required this.friendIds,
    required this.currentUserId,
    this.onActionMenuVisibilityChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onSecondaryTapDown: (details) => _showActionPopup(
        context,
        context,
        pointerPosition: details.globalPosition,
      ),
      child: _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spacing,
        vertical: AppDimensions.spacingS / 2,
      ),
      padding: const EdgeInsets.all(AppDimensions.spacing),
      decoration: chatCardDecoration(context),
      clipBehavior: Clip.antiAlias,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 头像
          N42Avatar(
            name: moment.userName,
            imageUrl: moment.userAvatarUrl,
            size: 44,
            onTap: () => openMomentAuthor(
              context,
              userId: moment.userId,
              displayName: moment.userName,
              avatarUrl: moment.userAvatarUrl,
            ),
          ),

          const SizedBox(width: 12),

          // 内容区域
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 用户名
                Text(
                  moment.userName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.headlineSmall.copyWith(
                    color: _nameColor(context.surfaceColor),
                  ),
                ),

                const SizedBox(height: 4),

                // 文字内容
                if (moment.hasContent) ...[
                  Text(
                    moment.content!,
                    style: AppTextStyles.bodyLarge.copyWith(
                      color: context.textPrimary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],

                // 媒体内容
                if (moment.hasMedia) ...[
                  _buildMediaGrid(context),
                  const SizedBox(height: 8),
                ],

                // 位置信息
                if (moment.hasLocation) ...[
                  Row(
                    children: [
                      Icon(
                        Icons.location_on,
                        size: 14,
                        color: context.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          moment.location!.displayText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: context.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],

                // 时间、可见性图标和操作
                Row(
                  children: [
                    Text(
                      moment.formattedTime,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                    // 自己的动态显示可见性状态（非公开时显示图标，微信风格）
                    if (moment.isFromMe &&
                        moment.visibility != MomentVisibility.public) ...[
                      const SizedBox(width: 4),
                      _buildVisibilityBadge(context),
                    ],
                    const Spacer(),
                    _buildInteractionBar(context),
                  ],
                ),

                // 点赞和评论（已在方法内部做可见性过滤）
                if (moment.likeCount > 0 || moment.commentCount > 0) ...[
                  const SizedBox(height: 8),
                  _buildLikesAndComments(context),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMediaGrid(BuildContext context) {
    final mediaCount = moment.media.length;

    // 微信风格：1张大图特殊处理
    if (mediaCount == 1) {
      return _buildSingleMedia(context, moment.media.first, 0);
    }

    // 微信风格网格：2/4 用 2 列，其他用 3 列
    final crossAxisCount = mediaCount <= 4 ? 2 : 3;
    final displayCount = mediaCount > 9 ? 9 : mediaCount;

    // 计算约束宽度（微信风格：不超过屏幕宽度的 2/3）
    final maxGridWidth = MediaQuery.sizeOf(context).width * 0.65;
    final cell = maxGridWidth / crossAxisCount;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxGridWidth),
      child: GridView.builder(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 4,
          mainAxisSpacing: 4,
        ),
        itemCount: displayCount,
        itemBuilder: (context, index) {
          final media = moment.media[index];
          return GestureDetector(
            onTap: () => openMomentMedia(context, moment, index),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppDimensions.radiusM),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MomentMediaImage(media: media, size: Size.square(cell)),
                  if (media.isVideo)
                    const Center(
                      child: Icon(
                        Icons.play_circle_filled,
                        color: AppColors.onMedia,
                        size: 32,
                      ),
                    ),
                  if (index == 8 && mediaCount > 9)
                    Container(
                      color: Colors.black54,
                      child: Center(
                        child: Text(
                          '+${mediaCount - 9}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// 单张图片/视频的特殊布局（微信风格：大图，宽度不超过 2/3 屏幕）
  Widget _buildSingleMedia(BuildContext context, MomentMedia media, int index) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final maxWidth = screenWidth * 0.65;
    final maxHeight = screenWidth * 0.65;

    // 计算合适的尺寸
    double width = maxWidth;
    double height = maxWidth;
    if (media.width != null && media.height != null && media.height! > 0) {
      final ratio = media.width! / media.height!;
      if (ratio > 1) {
        // 横图
        width = maxWidth;
        height = maxWidth / ratio;
      } else {
        // 竖图
        height = maxHeight;
        width = maxHeight * ratio;
      }
      width = width.clamp(100.0, maxWidth);
      height = height.clamp(100.0, maxHeight);
    }

    return GestureDetector(
      onTap: () => openMomentMedia(context, moment, index),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        child: SizedBox(
          width: width,
          height: height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              MomentMediaImage(media: media, size: Size(width, height)),
              if (media.isVideo)
                const Center(
                  child: Icon(
                    Icons.play_circle_filled,
                    color: AppColors.onMedia,
                    size: 48,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// 可见性角标（仅自己动态的非公开状态，微信风格）
  Widget _buildVisibilityBadge(BuildContext context) {
    final s = S.of(context);
    switch (moment.visibility) {
      case MomentVisibility.private:
        return Tooltip(
          message: s?.momentVisibilityPrivate ?? 'Private',
          child: Icon(
            Icons.lock_outline,
            size: AppDimensions.iconSizeXSmall,
            color: context.textSecondary,
          ),
        );
      case MomentVisibility.partial:
        return Tooltip(
          message: s?.momentVisibilityPartial ?? 'Selected Friends',
          child: Icon(
            Icons.group_outlined,
            size: AppDimensions.iconSizeXSmall,
            color: context.textSecondary,
          ),
        );
      case MomentVisibility.excluded:
        return Tooltip(
          message: s?.momentVisibilityExcluded ?? 'Exclude Some Friends',
          child: Icon(
            Icons.person_off_outlined,
            size: AppDimensions.iconSizeXSmall,
            color: context.textSecondary,
          ),
        );
      case MomentVisibility.public:
        return const SizedBox.shrink();
    }
  }

  /// 交互栏（微信风格：点击 "..." 弹出操作面板）
  Widget _buildInteractionBar(BuildContext context) {
    return Builder(
      builder: (buttonContext) => GestureDetector(
        onSecondaryTapDown: (details) => _showActionPopup(
          context,
          buttonContext,
          pointerPosition: details.globalPosition,
        ),
        // 44pt hit area around the unchanged 34x26 pill.
        child: N42TapArea(
          onTap: () => _showActionPopup(context, buttonContext),
          tooltip: S.of(context)?.commonMore ?? 'More',
          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: _panelColor,
              borderRadius: BorderRadius.circular(AppDimensions.radiusM),
            ),
            child: Icon(
              Icons.more_horiz,
              size: 18,
              color: context.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  List<_MomentActionItem> _buildActionItems(BuildContext context) {
    final items = <_MomentActionItem>[
      _MomentActionItem(
        icon: moment.isLikedByMe ? Icons.thumb_up : Icons.thumb_up_outlined,
        label: moment.isLikedByMe
            ? (S.of(context)?.momentUnlike ?? 'Unlike')
            : (S.of(context)?.momentLike ?? 'Like'),
        onTap: () {
          if (moment.isLikedByMe) {
            context.read<MomentBloc>().add(UnlikeMoment(moment.id));
          } else {
            context.read<MomentBloc>().add(LikeMoment(moment.id));
          }
        },
      ),
      _MomentActionItem(
        icon: Icons.chat_bubble_outline,
        label: S.of(context)?.momentComment ?? 'Comment',
        onTap: () {
          _showCommentDialog(context);
        },
      ),
      _MomentActionItem(
        icon: Icons.share_outlined,
        label: S.of(context)?.momentForward ?? 'Forward',
        onTap: () {
          MomentForwardSheet.show(context, moment);
        },
      ),
      _MomentActionItem(
        icon: Icons.article_outlined,
        label: S.of(context)?.onChainViewDetails ?? 'View details',
        onTap: () {
          final momentBloc = context.read<MomentBloc>();
          final contactBloc = context.read<ContactBloc?>();
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) {
                Widget page = BlocProvider.value(
                  value: momentBloc,
                  child: MomentDetailPage(moment: moment),
                );
                if (contactBloc != null) {
                  page = BlocProvider.value(value: contactBloc, child: page);
                }
                return page;
              },
            ),
          );
        },
      ),
    ];

    items.add(
      _MomentActionItem(
        icon: Icons.flag_outlined,
        label: S.of(context)?.reportTitle ?? 'Report',
        onTap: () => showMomentReportDialog(context, moment: moment),
      ),
    );

    if (moment.isFromMe) {
      items.add(
        _MomentActionItem(
          icon: Icons.delete_outline,
          label: S.of(context)?.momentDelete ?? 'Delete',
          onTap: () {
            _showDeleteConfirmation(context);
          },
        ),
      );
    }

    return items;
  }

  Future<void> _showActionPopup(
    BuildContext context,
    BuildContext anchorContext, {
    Offset? pointerPosition,
  }) async {
    final overlay = Navigator.of(context).overlay?.context.findRenderObject();
    final anchor = anchorContext.findRenderObject();
    if (overlay is! RenderBox || anchor is! RenderBox || !anchor.hasSize) {
      return;
    }
    final origin = pointerPosition != null
        ? overlay.globalToLocal(pointerPosition)
        : anchor.localToGlobal(Offset.zero, ancestor: overlay);
    final rect = origin & (pointerPosition == null ? anchor.size : Size.zero);
    final actions = _buildActionItems(context);
    onActionMenuVisibilityChanged?.call(true);
    try {
      final selected = await showMenu<int>(
        context: context,
        position: RelativeRect.fromRect(rect, Offset.zero & overlay.size),
        items: [
          for (var i = 0; i < actions.length; i++)
            PopupMenuItem<int>(
              value: i,
              child: Row(
                children: [
                  Icon(actions[i].icon, size: 20),
                  const SizedBox(width: 12),
                  Flexible(child: Text(actions[i].label)),
                ],
              ),
            ),
        ],
      );
      if (context.mounted && selected != null) actions[selected].onTap();
    } finally {
      onActionMenuVisibilityChanged?.call(false);
    }
  }

  Widget _buildLikesAndComments(BuildContext context) {
    final visibleLikes = moment.getVisibleLikes(
      currentUserId: currentUserId,
      friendIds: friendIds,
    );
    final visibleComments = moment.getVisibleComments(
      currentUserId: currentUserId,
      friendIds: friendIds,
    );

    if (visibleLikes.isEmpty && visibleComments.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimensions.spacingM),
      decoration: BoxDecoration(
        color: _panelColor,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 点赞列表
          if (visibleLikes.isNotEmpty) ...[
            Row(
              children: [
                const Icon(Icons.favorite, size: 14, color: AppColors.error),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    visibleLikes.map((l) => l.userName).join(', '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: _nameColor(_panelColor),
                    ),
                  ),
                ),
              ],
            ),
            if (visibleComments.isNotEmpty)
              const SizedBox(height: AppDimensions.spacingS),
          ],

          // 评论列表
          ...visibleComments.map(
            (comment) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text.rich(
                TextSpan(
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: context.textPrimary,
                  ),
                  children: [
                    TextSpan(
                      text: comment.userName,
                      style: TextStyle(
                        color: _nameColor(_panelColor),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (comment.isReply) ...[
                      TextSpan(
                        text: ' ${S.of(context)?.momentReply ?? 'reply'} ',
                      ),
                      TextSpan(
                        text: comment.replyToUserName,
                        style: TextStyle(
                          color: _nameColor(_panelColor),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    TextSpan(text: ': ${comment.content}'),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// One tone away from the card in both modes.
  Color get _panelColor =>
      isDark ? AppColors.disabledBgDark : AppColors.inputBackground;

  /// Name link color: AppColors.info is 2.5:1 on white, so shade it to 4.5:1
  /// on [background].
  Color _nameColor(Color background) =>
      ChatContrast.onTint(AppColors.info, [background], dark: isDark, alpha: 0);

  void _showCommentDialog(BuildContext context) {
    final momentBloc = context.read<MomentBloc>();
    showDialog<void>(
      context: context,
      builder: (_) => BlocProvider<MomentBloc>.value(
        value: momentBloc,
        child: _MomentCommentDialog(momentId: moment.id),
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context) {
    final momentBloc = context.read<MomentBloc>();
    showDialog<void>(
      context: context,
      builder: (_) => BlocProvider<MomentBloc>.value(
        value: momentBloc,
        child: _MomentDeleteDialog(momentId: moment.id),
      ),
    );
  }
}

/// Opens the player or the swipeable gallery for one attachment of [moment].
void openMomentMedia(BuildContext context, MomentEntity moment, int index) {
  if (index >= moment.media.length) return;
  final media = moment.media[index];

  if (media.httpUrl == null) return;

  if (media.isVideo) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VideoPlayerPage(
          videoUrl: media.httpUrl!,
          thumbnailUrl: media.thumbnailUrl,
        ),
      ),
    );
  } else {
    // 收集所有图片 URL 用于多图浏览
    final imageUrls = <String>[];
    final indexMapping = <int, int>{};
    var mappedIndex = 0;
    for (var i = 0; i < moment.media.length; i++) {
      if (!moment.media[i].isVideo && moment.media[i].httpUrl != null) {
        imageUrls.add(moment.media[i].httpUrl!);
        indexMapping[i] = mappedIndex;
        mappedIndex++;
      }
    }

    final initialPage = indexMapping[index] ?? 0;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _MomentImageGalleryPage(
          imageUrls: imageUrls,
          initialIndex: initialPage,
          momentId: moment.id,
        ),
      ),
    );
  }
}

/// Auth headers for [url], empty unless our homeserver serves it: the poster
/// chooses the address, so the access token must not go to other hosts.
Map<String, String> momentMediaHeaders(String url) {
  final manager = getIt.isRegistered<MatrixClientManager>()
      ? getIt<MatrixClientManager>()
      : MatrixClientManager.instance;
  return mx_utils.MatrixUtils.buildAuthenticatedMediaHeaders(
    url,
    client: manager.client,
  );
}

/// Cover-fitted photo or video thumbnail, decoded for the [size] it is drawn
/// at instead of the original resolution.
class MomentMediaImage extends StatelessWidget {
  const MomentMediaImage({super.key, required this.media, required this.size});

  final MomentMedia media;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.placeholderOf(context.isDarkMode);
    final url = media.isVideo ? media.thumbnailUrl : media.httpUrl;
    if (url == null) {
      return ColoredBox(
        color: color,
        child: media.isVideo
            ? null
            : Icon(Icons.image_outlined, color: context.textSecondary),
      );
    }
    // A wide picture covers the box by its height, so it needs more pixels.
    final coverWidth = math.max(
      size.width,
      size.height * (media.aspectRatio ?? 16 / 9),
    );
    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      memCacheWidth: (coverWidth * MediaQuery.devicePixelRatioOf(context))
          .ceil(),
      httpHeaders: momentMediaHeaders(url),
      placeholder: (_, _) => ColoredBox(color: color),
      errorWidget: (_, _, _) => ColoredBox(
        color: color,
        child: media.isVideo
            ? null
            : Icon(Icons.broken_image_outlined, color: context.textSecondary),
      ),
    );
  }
}

/// Placeholder posts with the same card, avatar and text layout.
class _MomentSkeleton extends StatelessWidget {
  const _MomentSkeleton();

  @override
  Widget build(BuildContext context) {
    final fill = AppColors.disabledBgOf(context.isDarkMode);
    Widget bar(double width, double height) => Container(
      width: width,
      height: height,
      margin: const EdgeInsets.only(bottom: AppDimensions.spacingS),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
    );
    return SliverPadding(
      padding: const EdgeInsets.only(top: AppDimensions.spacingS),
      sliver: SliverList.builder(
        itemCount: 3,
        itemBuilder: (_, _) => Container(
          margin: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spacing,
            vertical: AppDimensions.spacingXS,
          ),
          padding: const EdgeInsets.all(AppDimensions.spacing),
          decoration: chatCardDecoration(context),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(radius: 20, backgroundColor: fill),
              const SizedBox(width: AppDimensions.spacingM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    bar(96, 16),
                    bar(double.infinity, 14),
                    bar(160, 120),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MomentActionItem {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _MomentActionItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });
}

class _MomentCommentDialog extends StatefulWidget {
  final String momentId;

  const _MomentCommentDialog({required this.momentId});

  @override
  State<_MomentCommentDialog> createState() => _MomentCommentDialogState();
}

class _MomentCommentDialogState extends State<_MomentCommentDialog> {
  final TextEditingController _controller = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty || _isSubmitting) {
      return;
    }
    setState(() {
      _isSubmitting = true;
    });
    context.read<MomentBloc>().add(
      CommentMoment(momentId: widget.momentId, content: text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);

    return BlocListener<MomentBloc, MomentState>(
      listenWhen: (previous, current) =>
          _isSubmitting &&
          previous.commentSubmissionVersion != current.commentSubmissionVersion,
      listener: (context, state) {
        if (state.commentSubmissionMomentId != widget.momentId) {
          return;
        }
        if (state.commentSubmissionStatus ==
            MomentCommentSubmissionStatus.success) {
          setState(() {
            _isSubmitting = false;
          });
          Navigator.of(context).pop();
          return;
        }
        if (state.commentSubmissionStatus ==
            MomentCommentSubmissionStatus.failure) {
          setState(() {
            _isSubmitting = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage ?? (s?.commonRetry ?? 'Retry')),
            ),
          );
        }
      },
      child: AlertDialog(
        backgroundColor: context.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
        ),
        title: Text(s?.momentComment ?? 'Comment'),
        content: TextField(
          controller: _controller,
          autofocus: true,
          maxLines: 3,
          enabled: !_isSubmitting,
          decoration: InputDecoration(
            hintText: s?.momentWriteComment ?? 'Write a comment...',
            border: InputBorder.none,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
            child: Text(s?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: _isSubmitting ? null : _submit,
            child: _isSubmitting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(s?.commonSend ?? 'Send'),
          ),
        ],
      ),
    );
  }
}

class _MomentDeleteDialog extends StatefulWidget {
  final String momentId;

  const _MomentDeleteDialog({required this.momentId});

  @override
  State<_MomentDeleteDialog> createState() => _MomentDeleteDialogState();
}

class _MomentDeleteDialogState extends State<_MomentDeleteDialog> {
  bool _isDeleting = false;

  void _delete() {
    if (_isDeleting) {
      return;
    }
    setState(() {
      _isDeleting = true;
    });
    context.read<MomentBloc>().add(DeleteMoment(widget.momentId));
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);

    return BlocListener<MomentBloc, MomentState>(
      listenWhen: (previous, current) =>
          _isDeleting &&
          previous.deleteActionVersion != current.deleteActionVersion,
      listener: (context, state) {
        if (state.deleteActionMomentId != widget.momentId) {
          return;
        }
        if (state.deleteActionStatus == MomentDeleteActionStatus.success) {
          setState(() {
            _isDeleting = false;
          });
          Navigator.of(context).pop();
          return;
        }
        if (state.deleteActionStatus == MomentDeleteActionStatus.failure) {
          setState(() {
            _isDeleting = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage ?? (s?.commonRetry ?? 'Retry')),
            ),
          );
        }
      },
      child: AlertDialog(
        backgroundColor: context.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
        ),
        title: Text(s?.momentDeleteMoment ?? 'Delete Moment'),
        content: Text(
          s?.momentDeleteConfirm ??
              'Are you sure you want to delete this moment?',
        ),
        actions: [
          TextButton(
            onPressed: _isDeleting ? null : () => Navigator.of(context).pop(),
            child: Text(s?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: _isDeleting ? null : _delete,
            child: _isDeleting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    s?.commonDelete ?? 'Delete',
                    style: TextStyle(
                      color: ChatContrast.onTint(
                        AppColors.error,
                        [Theme.of(context).colorScheme.surface],
                        dark: Theme.of(context).brightness == Brightness.dark,
                        alpha: 0,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// 朋友圈多图全屏浏览页面（微信风格：滑动切换）
class _MomentImageGalleryPage extends StatefulWidget {
  final List<String> imageUrls;
  final int initialIndex;
  final String momentId;

  const _MomentImageGalleryPage({
    required this.imageUrls,
    required this.initialIndex,
    required this.momentId,
  });

  @override
  State<_MomentImageGalleryPage> createState() =>
      _MomentImageGalleryPageState();
}

class _MomentImageGalleryPageState extends State<_MomentImageGalleryPage> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        title: widget.imageUrls.length > 1
            ? Text(
                '${_currentIndex + 1}/${widget.imageUrls.length}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  height: 1.3,
                ),
              )
            : null,
        centerTitle: true,
      ),
      body: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: PageView.builder(
          controller: _pageController,
          itemCount: widget.imageUrls.length,
          onPageChanged: (index) {
            setState(() => _currentIndex = index);
          },
          itemBuilder: (context, index) {
            return Center(
              child: InteractiveViewer(
                minScale: 0.5,
                maxScale: 4.0,
                child: Hero(
                  tag: 'moment_media_${widget.momentId}_$index',
                  child: CachedNetworkImage(
                    imageUrl: widget.imageUrls[index],
                    fit: BoxFit.contain,
                    httpHeaders: momentMediaHeaders(widget.imageUrls[index]),
                    placeholder: (_, _) => const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                    errorWidget: (_, _, _) => Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.error,
                          color: AppColors.error,
                          size: 48,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          S.of(context)?.momentFailedToLoad ??
                              'Failed to load image',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
