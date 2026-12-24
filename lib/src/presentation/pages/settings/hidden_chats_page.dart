import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../domain/entities/conversation_entity.dart';
import '../../blocs/conversation/conversation_bloc.dart';
import '../../blocs/conversation/conversation_event.dart';
import '../../blocs/conversation/conversation_state.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/settings/settings_hub_widgets.dart';
import '../../../core/theme/app_dimensions.dart';

/// 隐藏聊天列表页面
class HiddenChatsPage extends StatefulWidget {
  /// 点击会话回调（进入聊天）
  final void Function(ConversationEntity conversation)? onConversationTap;

  const HiddenChatsPage({super.key, this.onConversationTap});

  @override
  State<HiddenChatsPage> createState() => _HiddenChatsPageState();
}

class _HiddenChatsPageState extends State<HiddenChatsPage> {
  bool _loadFailed = false;
  List<ConversationEntity>? _listBefore;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final bloc = context.read<ConversationBloc>();
    _listBefore = bloc.state.hiddenConversations;
    bloc.add(const LoadHiddenConversations());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: l10n?.settingsHiddenChats ?? 'Hidden Chats',
        showBackButton: true,
        onBackPressed: () => Navigator.pop(context),
      ),
      body: BlocConsumer<ConversationBloc, ConversationState>(
        listenWhen: (previous, current) =>
            previous.isLoadingHidden && !current.isLoadingHidden,
        // Only a successful load replaces the list, and `error` also holds
        // unrelated conversation errors.
        listener: (context, state) => setState(
          () => _loadFailed = identical(_listBefore, state.hiddenConversations),
        ),
        // Shared with the conversation list, whose sync updates are frequent.
        buildWhen: (previous, current) =>
            previous.isLoadingHidden != current.isLoadingHidden ||
            previous.hiddenConversations != current.hiddenConversations,
        builder: (context, state) {
          // Keep the rows while a refresh runs.
          if (state.isLoadingHidden && state.hiddenConversations.isEmpty) {
            return const SettingsSkeleton(groups: [1, 1, 1, 1]);
          }

          if (state.hiddenConversations.isEmpty && _loadFailed) {
            return N42EmptyState.error(
              title: l10n?.commonLoadFailed ?? 'Failed to load',
              description:
                  l10n?.ui3CheckNetworkRetry ??
                  'Please check your network and try again',
              buttonText: l10n?.commonRetry ?? 'Retry',
              onButtonPressed: _load,
            );
          }

          if (state.hiddenConversations.isEmpty) {
            return N42EmptyState.noData(
              title: l10n?.settingsNoHiddenChats ?? 'No hidden chats',
              description:
                  l10n?.settingsNoHiddenChatsDescription ??
                  'Chats you hide will appear here',
            );
          }

          return ListView.separated(
            padding: settingsPagePadding(context),
            itemCount: state.hiddenConversations.length,
            separatorBuilder: (_, _) =>
                const SizedBox(height: AppDimensions.spacingM),
            itemBuilder: (context, index) {
              final conversation = state.hiddenConversations[index];
              return _buildConversationTile(context, conversation);
            },
          );
        },
      ),
    );
  }

  Widget _buildConversationTile(
    BuildContext context,
    ConversationEntity conversation,
  ) {
    final l10n = S.of(context);

    return Container(
      decoration: chatCardDecoration(context),
      clipBehavior: Clip.antiAlias,
      // The row's ink needs a Material above the card color.
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          leading: N42Avatar(
            imageUrl: conversation.avatarUrl,
            name: conversation.name,
            size: 48,
          ),
          title: Text(
            conversation.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.conversationName.copyWith(
              color: context.textPrimary,
            ),
          ),
          subtitle: conversation.lastMessage != null
              ? Text(
                  conversation.lastMessage!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.listSubtitle.copyWith(
                    color: context.textSecondary,
                  ),
                )
              : null,
          trailing: TextButton(
            onPressed: () => _unhideChat(context, conversation),
            child: Text(
              l10n?.settingsUnhideChat ?? 'Unhide',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.buttonText.copyWith(
                color: AppColors.primaryOnTintOf(context),
              ),
            ),
          ),
          onTap: () => widget.onConversationTap?.call(conversation),
          onLongPress: () => _showOptions(context, conversation),
        ),
      ),
    );
  }

  void _unhideChat(BuildContext context, ConversationEntity conversation) {
    context.read<ConversationBloc>().add(
      SetConversationHidden(conversationId: conversation.id, hidden: false),
    );
  }

  void _showOptions(BuildContext context, ConversationEntity conversation) {
    final l10n = S.of(context);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      showDragHandle: false,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: ctx.surfaceColor,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppDimensions.dialogRadius),
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 拖动指示器
              Container(
                margin: const EdgeInsets.symmetric(
                  vertical: AppDimensions.spacingM,
                ),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: ctx.dividerThin,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusXS),
                ),
              ),

              // 取消隐藏
              ListTile(
                leading: Icon(
                  Icons.visibility_outlined,
                  color: AppColors.primaryOf(ctx),
                ),
                title: Text(
                  l10n?.settingsUnhideChat ?? 'Unhide',
                  style: TextStyle(color: ctx.textPrimary),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _unhideChat(context, conversation);
                },
              ),

              // 进入聊天
              ListTile(
                leading: Icon(
                  Icons.chat_outlined,
                  color: AppColors.primaryOf(ctx),
                ),
                title: Text(
                  l10n?.commonChat ?? 'Chat',
                  style: TextStyle(color: context.textPrimary),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  widget.onConversationTap?.call(conversation);
                },
              ),

              const SizedBox(height: AppDimensions.spacingS),
            ],
          ),
        ),
      ),
    );
  }
}
