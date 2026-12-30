import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../domain/entities/message_entity.dart';
import '../../../domain/repositories/message_repository.dart';
import '../../blocs/thread/thread_bloc.dart';
import '../../blocs/thread/thread_event.dart';
import '../../blocs/thread/thread_state.dart';
import '../../widgets/common/common_widgets.dart';

/// 线程详情页
///
/// 全屏展示线程根消息及所有回复，底部有回复输入栏。
class ThreadDetailPage extends StatelessWidget {
  final String roomId;
  final String threadRootEventId;

  const ThreadDetailPage({
    super.key,
    required this.roomId,
    required this.threadRootEventId,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ThreadBloc(messageRepository: getIt<IMessageRepository>())
        ..add(
          InitializeThread(
            roomId: roomId,
            threadRootEventId: threadRootEventId,
          ),
        ),
      child: const _ThreadDetailView(),
    );
  }
}

class _ThreadDetailView extends StatefulWidget {
  const _ThreadDetailView();

  @override
  State<_ThreadDetailView> createState() => _ThreadDetailViewState();
}

class _ThreadDetailViewState extends State<_ThreadDetailView> {
  final _textController = TextEditingController();
  bool _sendPending = false;
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels <=
        _scrollController.position.minScrollExtent + 100) {
      context.read<ThreadBloc>().add(const LoadMoreThreadMessages());
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: s?.threadTitle ?? 'Thread',
        showBackButton: true,
        onBackPressed: () => Navigator.of(context).pop(),
      ),
      body: BlocBuilder<ThreadBloc, ThreadState>(
        builder: (context, state) {
          if (state.isLoading && state.replies.isEmpty) {
            return const _ThreadSkeleton();
          }

          final loadFailed =
              state.error != null &&
              state.rootMessage == null &&
              state.replies.isEmpty;

          return Column(
            children: [
              if (state.error != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimensions.spacing,
                    AppDimensions.spacing,
                    AppDimensions.spacing,
                    AppDimensions.spacingS,
                  ),
                  child: Text(
                    loadFailed
                        ? (s?.commonLoadFailed ?? state.error!)
                        : state.error!,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.errorTextOf(context),
                    ),
                  ),
                ),
              if (loadFailed &&
                  state.roomId != null &&
                  state.threadRootEventId != null)
                TextButton.icon(
                  key: const ValueKey('thread-retry-initialization'),
                  icon: const Icon(Icons.refresh),
                  label: Text(s?.commonRetry ?? 'Retry'),
                  onPressed: state.isLoading
                      ? null
                      : () => context.read<ThreadBloc>().add(
                          InitializeThread(
                            roomId: state.roomId!,
                            threadRootEventId: state.threadRootEventId!,
                            isRetry: true,
                          ),
                        ),
                ),
              Expanded(
                child: CustomScrollView(
                  controller: _scrollController,
                  slivers: [
                    if (state.hasMore && !state.isLoading)
                      SliverToBoxAdapter(
                        child: TextButton(
                          key: const ValueKey('thread-load-more'),
                          onPressed: () => context.read<ThreadBloc>().add(
                            const LoadMoreThreadMessages(),
                          ),
                          child: Text(
                            s?.chatCatchUpLoadMore ?? 'Load older messages',
                          ),
                        ),
                      ),
                    // 加载更多指示器
                    if (state.isLoading && state.replies.isNotEmpty)
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.all(AppDimensions.spacing),
                          child: Center(
                            child: SizedBox(
                              width: AppDimensions.spacingXL,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        ),
                      ),

                    // 根消息
                    if (state.rootMessage != null)
                      SliverToBoxAdapter(
                        child: _buildRootMessage(context, state.rootMessage!),
                      ),

                    // 回复计数
                    if (!loadFailed)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppDimensions.spacing,
                            vertical: AppDimensions.spacingS,
                          ),
                          child: Text(
                            state.replies.length == 1
                                ? (s?.threadReply ?? '1 reply')
                                : (s?.threadReplies(state.replies.length) ??
                                      '${state.replies.length} replies'),
                            style: AppTextStyles.bodySmall.copyWith(
                              color: context.textSupporting,
                            ),
                          ),
                        ),
                      ),

                    // 回复列表
                    SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final reply = state.replies[index];
                        return _buildReplyItem(context, reply);
                      }, childCount: state.replies.length),
                    ),

                    // 底部留白
                    const SliverToBoxAdapter(
                      child: SizedBox(height: AppDimensions.spacing),
                    ),
                  ],
                ),
              ),

              // 输入栏
              _buildInputBar(context, state),
            ],
          );
        },
      ),
    );
  }

  Widget _buildRootMessage(BuildContext context, MessageEntity message) {
    return Container(
      margin: const EdgeInsets.all(AppDimensions.spacing),
      padding: const EdgeInsets.all(AppDimensions.spacing),
      decoration: chatCardDecoration(context),
      child: _buildMessage(context, message),
    );
  }

  Widget _buildReplyItem(BuildContext context, MessageEntity reply) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spacingXXL,
        vertical: AppDimensions.spacingS,
      ),
      child: _buildMessage(context, reply),
    );
  }

  Widget _buildMessage(BuildContext context, MessageEntity message) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        N42Avatar(
          imageUrl: message.senderAvatarUrl,
          name: message.senderName,
          size: AppDimensions.avatarSizeChat,
          borderRadius: AppDimensions.radiusL,
        ),
        const SizedBox(width: AppDimensions.spacingM),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // The name gives way first, so the time is never pushed out.
                  Flexible(
                    child: Text(
                      message.senderName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        fontWeight: FontWeight.w600,
                        color: context.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppDimensions.spacingS),
                  Text(
                    _formatTime(message.timestamp),
                    style: AppTextStyles.caption.copyWith(
                      color: context.textSupporting,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.spacingXS),
              Text(
                message.content,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: context.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInputBar(BuildContext context, ThreadState state) {
    final s = S.of(context);

    return Padding(
      padding: EdgeInsets.only(
        left: AppDimensions.spacing,
        right: AppDimensions.spacingS,
        top: AppDimensions.spacingS,
        bottom: AppDimensions.spacingS + MediaQuery.of(context).padding.bottom,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: _textController,
              decoration: InputDecoration(
                hintText: s?.threadReplyPlaceholder ?? 'Reply in thread...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusXL),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: context.surfaceColor,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.spacing,
                  vertical: AppDimensions.spacingM,
                ),
                isDense: true,
              ),
              maxLines: 4,
              minLines: 1,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _sendMessage(),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.send),
            color: AppColors.primaryOf(context),
            disabledColor: context.textTertiary,
            tooltip: s?.commonSend ?? 'Send',
            onPressed: state.isSending ? null : _sendMessage,
          ),
        ],
      ),
    );
  }

  Future<void> _sendMessage() async {
    final rawText = _textController.text;
    final bloc = context.read<ThreadBloc>();
    if (rawText.trim().isEmpty ||
        _sendPending ||
        bloc.isClosed ||
        bloc.state.isSending)
      return;

    _sendPending = true;
    final completion = Completer<bool>();
    try {
      bloc.add(SendThreadTextMessage(rawText, completion: completion));
      final accepted = await completion.future;
      if (!mounted || !accepted) return;
      if (_textController.text == rawText) _textController.clear();
    } finally {
      _sendPending = false;
    }

    // 滚动到底部
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);

    if (diff.inDays > 0) {
      return '${time.month}/${time.day} ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    }
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
}

/// Placeholder with the shape of the loaded page: the root card, then replies.
class _ThreadSkeleton extends StatelessWidget {
  const _ThreadSkeleton();

  @override
  Widget build(BuildContext context) {
    final fill = AppColors.placeholderOf(context.isDarkMode);
    Widget block(double width, double height, double radius) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
    Widget message(double width) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        block(
          AppDimensions.avatarSizeChat,
          AppDimensions.avatarSizeChat,
          AppDimensions.radiusL,
        ),
        const SizedBox(width: AppDimensions.spacingM),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            block(72, 12, AppDimensions.radiusS),
            const SizedBox(height: AppDimensions.spacingS),
            block(width, 14, AppDimensions.radiusS),
          ],
        ),
      ],
    );
    return Semantics(
      label: S.of(context)?.commonLoading ?? 'Loading...',
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.all(AppDimensions.spacing),
              padding: const EdgeInsets.all(AppDimensions.spacing),
              decoration: chatCardDecoration(context),
              child: message(200),
            ),
            for (var i = 0; i < 6; i++)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.spacingXXL,
                  vertical: AppDimensions.spacingM,
                ),
                child: message(i.isEven ? 180 : 140),
              ),
          ],
        ),
      ),
    );
  }
}
