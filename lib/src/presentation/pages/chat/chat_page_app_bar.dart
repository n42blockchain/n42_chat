// ignore_for_file: invalid_use_of_protected_member
part of 'chat_page.dart';

/// AppBar 构建相关方法
extension _ChatPageAppBarMethods on _ChatPageState {
  PreferredSizeWidget _buildAppBar() {
    // 多选模式下显示特殊的工具栏
    if (_isMultiSelectMode) {
      return _buildMultiSelectAppBar();
    }

    // 检测桥接平台
    final bridgePlatform = BridgeDetectionUtils.detectFromConversation(
      widget.conversation,
    );
    final memberCount =
        _groupMemberCountOverride ?? widget.conversation.memberCount;

    final hasAi = getIt.isRegistered<IAiRepository>();
    final compact = hasAi && MediaQuery.sizeOf(context).width < 360;
    final accent = AppColors.primaryOf(context);
    void openAi() {
      if (_inputController.text.trim().isNotEmpty) {
        _showAiRewriteBar();
      } else {
        _openAiAssistant();
      }
    }

    return N42AppBar(
      leadingWidth: 44,
      titleSpacing: 4,
      titleWidget: BlocBuilder<ChatBloc, ChatState>(
        buildWhen: (prev, curr) => prev.isChannel != curr.isChannel,
        builder: (context, chatState) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (chatState.isChannel)
                    Padding(
                      padding: const EdgeInsets.only(
                        right: AppDimensions.spacingXS,
                      ),
                      child: Icon(
                        Icons.campaign,
                        size: 18,
                        color: context.textPrimary,
                      ),
                    ),
                  // 桥接平台小图标
                  if (bridgePlatform != null)
                    Padding(
                      padding: const EdgeInsets.only(
                        right: AppDimensions.spacingXS,
                      ),
                      child: Icon(
                        BridgePlatformRegistry.getInfo(bridgePlatform).icon,
                        size: 16,
                        color: BridgePlatformRegistry.getInfo(bridgePlatform)
                            .brandColor,
                      ),
                    ),
                  Flexible(
                    child: Text(
                      _getDisplayName(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.headlineSmall.copyWith(
                        color: context.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              if (widget.conversation.type == ConversationType.group)
                Text(
                  chatState.isChannel
                      ? '$memberCount ${S.of(context)?.channelSubscribers ?? 'subscribers'}'
                      : (S.of(context)?.commonMemberCount(memberCount) ??
                            '$memberCount members'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.captionSmall.copyWith(
                    color: context.textSecondary,
                    fontSize: 12,
                  ),
                ),
            ],
          );
        },
      ),
      showBackButton: true,
      centerTitle: false,
      onBackPressed: widget.onBack,
      actions: [
        if (widget.conversation.isGroup)
          IconButton(
            icon: Icon(Icons.mark_chat_unread_outlined, color: accent),
            tooltip: S.of(context)!.chatCatchUp,
            onPressed: () async {
              final id = await showModalBottomSheet<String>(
                context: context,
                isScrollControlled: true,
                builder: (_) => BlocProvider.value(
                  value: context.read<ChatBloc>(),
                  child: ChatCatchUpSheet(
                    roomId: widget.conversation.id,
                    userId: _currentUserId,
                    onShareHistory: getIt.isRegistered<IChatCatchUpRepository>()
                        ? () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => HistorySharePage(
                                  roomId: widget.conversation.id,
                                  messages: context
                                      .read<ChatBloc>()
                                      .state
                                      .messages,
                                  repository: getIt<IChatCatchUpRepository>(),
                                  conversations:
                                      getIt<IConversationRepository>(),
                                ),
                              ),
                            );
                          }
                        : null,
                  ),
                ),
              );
              if (mounted && id != null) await _scrollToMessage(id);
            },
          ),
        // 私聊显示通话按钮
        if (!widget.conversation.isGroup) ...[
          IconButton(
            icon: Icon(Icons.phone_outlined, color: accent),
            onPressed: _startVoiceCall,
            tooltip: S.of(context)?.commonVoiceCall ?? 'Voice Call',
          ),
          IconButton(
            icon: Icon(Icons.videocam_outlined, color: accent),
            onPressed: _startVideoCall,
            tooltip: S.of(context)?.chatVideoCall ?? 'Video Call',
          ),
        ],
        // 群聊：话题按钮（如果有子频道）
        if (widget.conversation.isGroup)
          IconButton(
            icon: Icon(Icons.forum_outlined, color: accent),
            tooltip: S.of(context)?.groupTopics ?? 'Topics',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      GroupTopicsPage(roomId: widget.conversation.id),
                ),
              );
            },
          ),
        if (compact)
          PopupMenuButton<VoidCallback>(
            icon: Icon(Icons.search, color: accent),
            tooltip:
                '${S.of(context)?.commonSearch ?? 'Search'} / ${S.of(context)?.aiAssistant ?? 'AI Assistant'}',
            onSelected: (action) => action(),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _toggleSearch,
                child: Text(S.of(context)?.commonSearch ?? 'Search'),
              ),
              PopupMenuItem(
                value: openAi,
                child: Text(S.of(context)?.aiAssistant ?? 'AI Assistant'),
              ),
            ],
          )
        else ...[
          if (hasAi)
            IconButton(
              icon: Icon(Icons.auto_awesome_outlined, color: accent),
              onPressed: openAi,
              tooltip: S.of(context)?.aiAssistant ?? 'AI Assistant',
            ),
          IconButton(
            icon: Icon(Icons.search, color: accent),
            onPressed: _toggleSearch,
            tooltip: S.of(context)?.commonSearch ?? 'Search',
          ),
        ],
        IconButton(
          icon: Icon(Icons.more_horiz, color: accent),
          onPressed: widget.onMorePressed ?? _openChatSettings,
          tooltip: S.of(context)?.commonMore ?? 'More',
        ),
      ].map((button) => SizedBox(width: 44, child: button)).toList(),
    );
  }

  /// 构建多选模式下的 AppBar
  PreferredSizeWidget _buildMultiSelectAppBar() {
    final fgColor = context.textPrimary;
    return AppBar(
      backgroundColor: context.navBarColor,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        icon: Icon(AppIcons.close, color: fgColor),
        tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
        onPressed: _exitMultiSelectMode,
      ),
      title: Text(
        _selectedMessageIds.isEmpty
            ? (S.of(context)?.chatSelectMessages ?? 'Select messages')
            : (S.of(context)?.chatSelectedCount(_selectedMessageIds.length) ??
                  'Selected ${_selectedMessageIds.length}'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.headlineSmall.copyWith(color: fgColor),
      ),
      centerTitle: true,
      actions: [
        TextButton(
          onPressed: _selectAllMessages,
          child: Text(
            S.of(context)?.chatSelectAll ?? 'Select All',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.primaryOf(context),
            ),
          ),
        ),
      ],
    );
  }

  /// 全选消息
  void _selectAllMessages() {
    final state = context.read<ChatBloc>().state;
    setState(() {
      if (_selectedMessageIds.length == state.messages.length) {
        // 如果全部已选中，则取消全选
        _selectedMessageIds.clear();
      } else {
        // 全选
        _selectedMessageIds.clear();
        for (final message in state.messages) {
          _selectedMessageIds.add(message.id);
        }
      }
    });
  }
}
