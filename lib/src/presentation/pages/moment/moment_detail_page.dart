import 'moment_author_navigation.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../../domain/entities/moment_entity.dart';
import '../../blocs/contact/contact_bloc.dart';
import '../../blocs/moment/moment_bloc.dart';
import '../../blocs/moment/moment_event.dart';
import '../../blocs/moment/moment_state.dart';
import '../../widgets/common/n42_avatar.dart';
import '../../widgets/common/n42_empty_state.dart';
import 'moment_forward_sheet.dart';
import 'moment_list_page.dart';
import '../../widgets/common/user_report_dialog.dart';
import '../../../core/utils/debug_log.dart';

import '../../../core/theme/chat_card_decoration.dart';

/// 动态详情页面
class MomentDetailPage extends StatefulWidget {
  final MomentEntity moment;

  const MomentDetailPage({super.key, required this.moment});

  @override
  State<MomentDetailPage> createState() => _MomentDetailPageState();
}

class _MomentDetailPageState extends State<MomentDetailPage> {
  final TextEditingController _commentController = TextEditingController();
  String? _replyToCommentId;
  String? _replyToUserId;
  String? _replyToUserName;
  bool _isSubmittingComment = false;

  String get _currentUserId =>
      MatrixClientManager.instance.client?.userID ?? '';

  /// 从 Bloc 状态中获取最新的 moment（实时响应点赞/评论）
  MomentEntity? _getLatestMoment(BuildContext context) {
    try {
      final state = context.read<MomentBloc>().state;
      final found = state.moments
          .where((m) => m.id == widget.moment.id)
          .firstOrNull;
      if (found != null) return found;
    } catch (e) {
      debugLog('Error: $e');
    }
    return null;
  }

  Set<String> _getFriendIds() {
    final contactBloc = context.read<ContactBloc?>();
    if (contactBloc == null) {
      return {};
    }
    try {
      final contactState = contactBloc.state;
      if (contactState.isLoaded) {
        return contactState.contacts.map((c) => c.userId).toSet();
      }
    } catch (e) {
      debugLog('Error: $e');
    }
    return {};
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = S.of(context);

    return BlocConsumer<MomentBloc, MomentState>(
      listenWhen: (previous, current) =>
          _isSubmittingComment &&
          previous.commentSubmissionVersion != current.commentSubmissionVersion,
      listener: (context, state) {
        if (state.commentSubmissionMomentId != widget.moment.id) {
          return;
        }
        if (state.commentSubmissionStatus ==
            MomentCommentSubmissionStatus.success) {
          setState(() {
            _isSubmittingComment = false;
            _commentController.clear();
            _replyToCommentId = null;
            _replyToUserId = null;
            _replyToUserName = null;
          });
          return;
        }
        if (state.commentSubmissionStatus ==
            MomentCommentSubmissionStatus.failure) {
          setState(() {
            _isSubmittingComment = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage ?? (s?.commonRetry ?? 'Retry')),
            ),
          );
        }
      },
      builder: (context, state) {
        // 始终从 Bloc 获取最新 moment 数据（响应点赞/评论变化）
        final moment = _getLatestMoment(context);
        if (moment == null) {
          return Scaffold(
            appBar: AppBar(title: Text(s?.momentMoment ?? 'Moment')),
            body: N42EmptyState.error(
              title: s?.commonLoadFailed ?? 'Failed to load',
              description: '',
              buttonText: s?.a11yBack ?? 'Back',
              onButtonPressed: () => Navigator.of(context).pop(),
            ),
          );
        }

        return Scaffold(
          backgroundColor: context.pageBackground,
          appBar: AppBar(
            scrolledUnderElevation: 0,
            title: Text(s?.momentMoment ?? 'Moment'),
            backgroundColor: context.navBarColor,
            actions: [
              IconButton(
                tooltip: s?.reportTitle ?? 'Report',
                icon: Icon(
                  Icons.flag_outlined,
                  color: AppColors.primaryOf(context),
                ),
                onPressed: () =>
                    showMomentReportDialog(context, moment: moment),
              ),
              IconButton(
                icon: Icon(
                  Icons.share_outlined,
                  color: AppColors.primaryOf(context),
                ),
                tooltip: s?.commonShare ?? 'Share',
                onPressed: () => MomentForwardSheet.show(context, moment),
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(child: _buildContent(context, moment, isDark, s)),

              // 评论输入框
              _buildCommentInput(isDark, s, moment),
            ],
          ),
        );
      },
    );
  }

  Widget _buildContent(
    BuildContext context,
    MomentEntity moment,
    bool isDark,
    S? s,
  ) {
    final friendIds = _getFriendIds();
    // 点赞与评论按可见性过滤
    final likes = moment.getVisibleLikes(
      currentUserId: _currentUserId,
      friendIds: friendIds,
    );
    final comments = moment.getVisibleComments(
      currentUserId: _currentUserId,
      friendIds: friendIds,
    );
    final heading = AppTextStyles.sectionHeader.copyWith(
      color: context.textSecondary,
    );

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.spacing,
            AppDimensions.spacingS,
            AppDimensions.spacing,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: _buildPost(context, moment, isDark),
          ),
        ),
        if (likes.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.spacing,
              AppDimensions.spacingS,
              AppDimensions.spacing,
              0,
            ),
            sliver: SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.all(AppDimensions.spacing),
                decoration: chatCardDecoration(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.favorite,
                          size: AppDimensions.iconSizeXSmall,
                          color: AppColors.error,
                        ),
                        const SizedBox(width: AppDimensions.spacingXS),
                        Expanded(
                          child: Text(
                            s?.momentLikesCount(likes.length) ??
                                '${likes.length} likes',
                            style: heading,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.spacingS),
                    Text(
                      likes.map((like) => like.userName).join(', '),
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: _nameColor(isDark),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.spacing * 2,
            AppDimensions.spacingXL,
            AppDimensions.spacing * 2,
            AppDimensions.spacingS,
          ),
          sliver: SliverToBoxAdapter(
            child: Text(
              s?.momentCommentsCount(comments.length) ??
                  '${comments.length} comments',
              style: heading,
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.spacing,
            0,
            AppDimensions.spacing,
            AppDimensions.spacingXL,
          ),
          sliver: DecoratedSliver(
            decoration: chatCardDecoration(context),
            sliver: comments.isEmpty
                ? SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(AppDimensions.spacingXL),
                      child: Text(
                        s?.momentNoComments ?? 'No comments yet',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: context.textSecondary,
                        ),
                      ),
                    ),
                  )
                : SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppDimensions.spacing,
                      AppDimensions.spacing,
                      AppDimensions.spacing,
                      AppDimensions.spacingXS,
                    ),
                    sliver: SliverList.builder(
                      itemCount: comments.length,
                      itemBuilder: (context, index) =>
                          _buildCommentItem(comments[index], isDark),
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildPost(BuildContext context, MomentEntity moment, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacing),
      decoration: chatCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 用户信息
          Row(
            children: [
              N42Avatar(
                name: moment.userName,
                imageUrl: moment.userAvatarUrl,
                size: 48,
                onTap: () => openMomentAuthor(
                  context,
                  userId: moment.userId,
                  displayName: moment.userName,
                  avatarUrl: moment.userAvatarUrl,
                ),
              ),
              const SizedBox(width: AppDimensions.spacingM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      moment.userName,
                      style: AppTextStyles.headlineSmall.copyWith(
                        color: _nameColor(isDark),
                      ),
                    ),
                    Text(
                      moment.formattedTime,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // 文字内容
          if (moment.hasContent) ...[
            const SizedBox(height: AppDimensions.spacingM),
            Text(
              moment.content!,
              style: AppTextStyles.bodyLarge.copyWith(
                color: context.textPrimary,
                height: 1.4,
              ),
            ),
          ],

          // 媒体内容
          if (moment.hasMedia) ...[
            const SizedBox(height: AppDimensions.spacingM),
            _buildMediaSection(moment),
          ],

          // 位置信息
          if (moment.hasLocation) ...[
            const SizedBox(height: AppDimensions.spacingM),
            Row(
              children: [
                Icon(
                  Icons.location_on,
                  size: AppDimensions.iconSizeXSmall,
                  color: context.textSecondary,
                ),
                const SizedBox(width: AppDimensions.spacingXS),
                Expanded(
                  child: Text(
                    moment.location!.displayText,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: context.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMediaSection(MomentEntity moment) {
    final mediaCount = moment.media.length;

    Widget tile(int index, Size size) {
      final media = moment.media[index];
      return GestureDetector(
        onTap: () => openMomentMedia(context, moment, index),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          child: Stack(
            fit: StackFit.expand,
            children: [
              MomentMediaImage(media: media, size: size),
              if (media.isVideo)
                Center(
                  child: Icon(
                    Icons.play_circle_filled,
                    color: AppColors.onMedia,
                    size: mediaCount == 1 ? 64 : 32,
                  ),
                ),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (mediaCount == 1) {
          final ratio = moment.media.first.aspectRatio ?? 1.0;
          return AspectRatio(
            aspectRatio: ratio,
            child: tile(0, Size(width, width / ratio)),
          );
        }
        final columns = mediaCount <= 4 ? 2 : 3;
        return GridView.builder(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 4,
            mainAxisSpacing: 4,
          ),
          itemCount: mediaCount,
          itemBuilder: (_, index) => tile(index, Size.square(width / columns)),
        );
      },
    );
  }

  Widget _buildCommentItem(MomentComment comment, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          N42Avatar(
            name: comment.userName,
            imageUrl: comment.userAvatarUrl,
            size: 36,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: GestureDetector(
              onTap: () => _setReplyTarget(comment),
              onLongPress: () {
                final moment = _getLatestMoment(context);
                if (moment == null) return;
                showMomentReportDialog(
                  context,
                  moment: moment,
                  comment: comment,
                );
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Wraps: two long names do not fit one line at large text.
                  Wrap(
                    children: [
                      Text(
                        comment.userName,
                        style: AppTextStyles.bodyMedium.medium.copyWith(
                          color: _nameColor(isDark),
                        ),
                      ),
                      if (comment.isReply) ...[
                        Text(
                          ' ▸ ',
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: context.textSecondary,
                          ),
                        ),
                        Text(
                          comment.replyToUserName ?? '',
                          style: AppTextStyles.bodyMedium.medium.copyWith(
                            color: _nameColor(isDark),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    comment.content,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: context.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatCommentTime(comment.timestamp),
                    style: AppTextStyles.bodySmall.copyWith(
                      color: context.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommentInput(bool isDark, S? s, MomentEntity moment) {
    return Container(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 8,
        bottom: MediaQuery.of(context).padding.bottom + 8,
      ),
      decoration: BoxDecoration(color: context.surfaceColor),
      child: Row(
        children: [
          // 点赞按钮
          IconButton(
            tooltip: moment.isLikedByMe
                ? (s?.momentUnlike ?? 'Unlike')
                : (s?.momentLike ?? 'Like'),
            onPressed: () {
              final bloc = context.read<MomentBloc>();
              if (moment.isLikedByMe) {
                bloc.add(UnlikeMoment(moment.id));
              } else {
                bloc.add(LikeMoment(moment.id));
              }
            },
            icon: Icon(
              moment.isLikedByMe ? Icons.favorite : Icons.favorite_border,
              color: moment.isLikedByMe ? AppColors.error : null,
            ),
          ),

          // 评论输入框
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.inputBgOf(isDark),
                borderRadius: BorderRadius.circular(AppDimensions.radiusXL),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      decoration: InputDecoration(
                        hintText: _replyToUserName != null
                            ? (s?.momentReplyTo(_replyToUserName!) ??
                                  'Reply to $_replyToUserName...')
                            : (s?.momentWriteComment ?? 'Write a comment...'),
                        hintStyle: TextStyle(color: context.textSecondary),
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                      maxLines: 1,
                    ),
                  ),
                  if (_replyToUserName != null)
                    IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      tooltip: s?.commonCancel ?? 'Cancel',
                      onPressed: _clearReplyTarget,
                    ),
                ],
              ),
            ),
          ),

          // 发送按钮
          IconButton(
            tooltip: s?.commonSend ?? 'Send',
            onPressed: _isSubmittingComment ? null : _sendComment,
            icon: Icon(Icons.send, color: AppColors.primaryOf(context)),
          ),
        ],
      ),
    );
  }

  /// Name link color: AppColors.info is 2.5:1 on white, so shade it to 4.5:1.
  Color _nameColor(bool isDark) => ChatContrast.onTint(
    AppColors.info,
    [context.surfaceColor],
    dark: isDark,
    alpha: 0,
  );

  void _setReplyTarget(MomentComment comment) {
    setState(() {
      _replyToCommentId = comment.id;
      _replyToUserId = comment.userId;
      _replyToUserName = comment.userName;
    });
  }

  void _clearReplyTarget() {
    setState(() {
      _replyToCommentId = null;
      _replyToUserId = null;
      _replyToUserName = null;
    });
  }

  void _sendComment() {
    final text = _commentController.text.trim();
    if (text.isEmpty || _isSubmittingComment) return;

    setState(() {
      _isSubmittingComment = true;
    });

    context.read<MomentBloc>().add(
      CommentMoment(
        momentId: widget.moment.id,
        content: text,
        replyToCommentId: _replyToCommentId,
        replyToUserId: _replyToUserId,
      ),
    );
  }

  String _formatCommentTime(DateTime timestamp) {
    final now = DateTime.now();
    final diff = now.difference(timestamp);
    final s = S.of(context);

    if (diff.inMinutes < 1) return s?.momentJustNow ?? 'just now';
    if (diff.inMinutes < 60) {
      return s?.momentMinutesAgo(diff.inMinutes) ?? '${diff.inMinutes}m ago';
    }
    if (diff.inHours < 24) {
      return s?.momentHoursAgo(diff.inHours) ?? '${diff.inHours}h ago';
    }
    if (diff.inDays < 7) {
      return s?.momentDaysAgo(diff.inDays) ?? '${diff.inDays}d ago';
    }

    return '${timestamp.month}/${timestamp.day}';
  }
}
