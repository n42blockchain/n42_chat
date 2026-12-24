import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../domain/entities/conversation_entity.dart';
import '../../../domain/repositories/chat_catch_up_repository.dart';
import '../../widgets/common/common_widgets.dart';

class UnreadAttentionPage extends StatefulWidget {
  final IChatCatchUpRepository repository;
  final List<ConversationEntity> conversations;
  final void Function(ConversationEntity) onOpen;
  const UnreadAttentionPage({
    super.key,
    required this.repository,
    required this.conversations,
    required this.onOpen,
  });
  @override
  State<UnreadAttentionPage> createState() => _UnreadAttentionPageState();
}

class _UnreadAttentionPageState extends State<UnreadAttentionPage> {
  final _results = <String, UnreadAttention>{};
  bool _loading = true;
  int _run = 0;
  @override
  void initState() {
    super.initState();
    _scan();
  }

  Future<void> _scan() async {
    final run = ++_run;
    setState(() {
      _loading = true;
      _results.clear();
    });
    for (final room in widget.conversations.where(
      (c) => c.isGroup && !c.isInvite && !c.isHidden,
    )) {
      if (!mounted || run != _run) return;
      UnreadAttention result;
      try {
        result = await widget.repository.unreadAttention(
          room.id,
          isCancelled: () => !mounted || run != _run,
        );
      } catch (_) {
        result = const UnreadAttention();
      }
      if (!mounted || run != _run) return;
      final shown =
          !result.complete ||
          result.mentions.isNotEmpty ||
          result.replies.isNotEmpty;
      if (shown) {
        setState(() => _results[room.id] = result);
      }
    }
    if (mounted && run == _run) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = S.of(context)!;
    final visible = widget.conversations
        .where((c) => _results.containsKey(c.id))
        .toList();
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: l.chatUnreadAttention,
        actions: [
          IconButton(
            onPressed: _loading ? null : _scan,
            icon: const Icon(Icons.refresh),
            tooltip: l.chatScanAgain,
          ),
        ],
      ),
      body: Column(
        children: [
          // Keeps its height so results do not jump when the scan ends.
          SizedBox(
            height: 2,
            child: _loading ? const LinearProgressIndicator() : null,
          ),
          Expanded(
            child: !_loading && visible.isEmpty
                ? N42EmptyState.noData(
                    title: l.chatNoMessages,
                    description: l.chatUnreadScope,
                    buttonText: l.chatScanAgain,
                    onButtonPressed: _scan,
                  )
                : _buildResults(l, visible),
          ),
        ],
      ),
    );
  }

  Widget _buildResults(S l, List<ConversationEntity> visible) {
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.spacing,
            AppDimensions.spacingM,
            AppDimensions.spacing,
            AppDimensions.spacing,
          ),
          sliver: SliverToBoxAdapter(
            child: Text(
              l.chatUnreadScope,
              style: AppTextStyles.bodySmall.copyWith(
                color: context.textSecondary,
              ),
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
          sliver: SliverList.separated(
            itemCount: visible.length,
            separatorBuilder: (_, _) =>
                const SizedBox(height: AppDimensions.spacingS),
            itemBuilder: (_, index) {
              final room = visible[index];
              return _AttentionTile(
                key: ValueKey(room.id),
                room: room,
                result: _results[room.id]!,
                onTap: () {
                  Navigator.pop(context);
                  widget.onOpen(room);
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _AttentionTile extends StatelessWidget {
  final ConversationEntity room;
  final UnreadAttention result;
  final VoidCallback onTap;

  const _AttentionTile({
    super.key,
    required this.room,
    required this.result,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l = S.of(context)!;
    final counts = [
      if (result.mentions.isNotEmpty)
        '${l.chatCatchUpMentions} ${result.mentions.length}',
      if (result.replies.isNotEmpty)
        '${l.chatCatchUpReplies} ${result.replies.length}',
    ].join(' · ');
    final avatars = room.memberAvatarUrls;
    return DecoratedBox(
      decoration: chatCardDecoration(context),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.spacing),
            child: Row(
              children: [
                if (avatars != null && avatars.length >= 3)
                  N42GroupAvatar(
                    memberAvatars: avatars,
                    memberNames: room.memberNames,
                    size: AppDimensions.avatarSizeConversation,
                    borderRadius: AppDimensions.radiusL,
                  )
                else
                  N42Avatar(
                    imageUrl: room.avatarUrl,
                    name: room.name,
                    size: AppDimensions.avatarSizeConversation,
                    borderRadius: AppDimensions.radiusL,
                  ),
                const SizedBox(width: AppDimensions.spacingM),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        room.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.conversationName.copyWith(
                          color: context.textPrimary,
                        ),
                      ),
                      if (counts.isNotEmpty)
                        Text(
                          counts,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.primaryOnTintOf(context),
                          ),
                        ),
                      if (!result.complete)
                        Text(
                          l.chatScanIncomplete,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: context.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppDimensions.spacingS),
                Icon(Icons.chevron_right, color: context.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
