// ignore_for_file: invalid_use_of_protected_member
part of 'chat_page.dart';

/// 消息列表构建相关方法
extension _ChatPageMessageListMethods on _ChatPageState {
  Widget _buildMessageList() {
    return BlocConsumer<ChatBloc, ChatState>(
      buildWhen: (prev, curr) =>
          prev.messages != curr.messages ||
          prev.isLoading != curr.isLoading ||
          prev.isLoadingMore != curr.isLoadingMore ||
          prev.typingUsers != curr.typingUsers ||
          prev.translatedMessages != curr.translatedMessages ||
          prev.translatingMessageIds != curr.translatingMessageIds ||
          prev.detectedSourceLanguages != curr.detectedSourceLanguages ||
          prev.smartReplyOriginals != curr.smartReplyOriginals,
      listener: (context, state) {
        if (state.isSendingText && _pendingEncryptedDraft != null) {
          _pendingEncryptedDraftStarted = true;
        }
        final encryptionFailure =
            state.error?.contains(EncryptedSendNotReady.code) == true;
        if (_pendingEncryptedDraftStarted && !state.isSendingText) {
          if ((encryptionFailure ||
                  state.error?.contains(DirectFriendshipNotReady.code) ==
                      true) &&
              _inputController.text.isEmpty &&
              _pendingEncryptedDraft != null) {
            _inputController.text = _pendingEncryptedDraft!;
          }
          _pendingEncryptedDraft = null;
          _pendingEncryptedDraftStarted = false;
        }
        // 显示错误
        // An error stays in the state while typing, sync and receipts keep
        // emitting; show it when it appears, not on every emission.
        final isNewError = state.error != _shownError;
        _shownError = state.error;
        if (state.error != null && isNewError) {
          // Acknowledged, so the same failure can be reported again.
          context.read<ChatBloc>().add(const ClearChatError());
          final reportSucceeded = state.error == 'success:report';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                reportSucceeded
                    ? (S.of(context)?.chatReportSuccess ?? 'Report submitted')
                    : state.error?.contains(
                            EncryptedSendNotReady.recipientMissingCode,
                          ) ==
                          true
                    ? S.of(context)!.chatRecipientKeysMissing
                    : encryptionFailure
                    ? (S.of(context)?.chatEncryptionNotReady ??
                          'Secure connection is not ready. Message not sent. Check connection and device verification, then retry.')
                    : state.error?.contains(DirectFriendshipNotReady.code) ==
                          true
                    ? (S.of(context)?.chatFriendRequestPending ??
                          'Friendship is not confirmed. Check Contacts > New Friends before sending.')
                    : state.error!,
              ),
              backgroundColor: reportSucceeded
                  ? ChatContrast.fillForWhiteText(AppColors.success)
                  : AppColors.errorFill,
            ),
          );
        }
      },
      builder: (context, state) {
        if (state.isLoading) {
          return const _MessageListSkeleton();
        }

        if (state.isEmpty) {
          return LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.hasBoundedHeight
                      ? constraints.maxHeight
                      : 0,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildEncryptionNotice(),
                    const SizedBox(height: AppDimensions.spacing),
                    N42EmptyState.noData(
                      title: S.of(context)?.chatNoMessages ?? 'No messages',
                      description:
                          S.of(context)?.chatSendFirstMessage ??
                          'Send first message to start chatting',
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        // 清理不再显示的消息 keys，防止无限增长
        if (_messageKeys.length > state.messages.length + 50) {
          final validIds = state.messages.map((m) => m.id).toSet();
          _messageKeys.removeWhere((id, _) => !validIds.contains(id));
          _messageRows.removeWhere((id, _) => !validIds.contains(id));
        }
        final indexById = {
          for (var i = 0; i < state.messages.length; i++)
            state.messages[i].id: i,
        };
        final aiAvailable = aiServiceAvailable();
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);

        // 额外项数：输入状态(可选) + 加密提示(1) + 加载更多指示器(可选)
        final typingExtraItems = state.hasTypingUsers ? 1 : 0;
        final extraItems = typingExtraItems + 1 + (state.isLoadingMore ? 1 : 0);

        return ListView.builder(
          controller: _scrollController,
          reverse: true, // 从底部开始显示
          padding: const EdgeInsets.symmetric(vertical: AppDimensions.spacingS),
          itemCount: state.messages.length + extraItems,
          // Web 端长会话性能（#32）：聊天项无需在滚出视口后保活内部状态，
          // 关掉 keepAlive 降内存/重建开销；语义索引对消息流也无意义。
          // (每项的 RepaintBoundary 由 ListView 默认 addRepaintBoundaries 提供。)
          addAutomaticKeepAlives: false,
          addSemanticIndexes: false,
          // Keeps mounted rows when a new message or the typing row shifts
          // every index.
          findChildIndexCallback: (key) {
            final index = key is ValueKey<String> ? indexById[key.value] : null;
            return index == null ? null : index + typingExtraItems;
          },
          itemBuilder: (context, index) {
            if (state.hasTypingUsers && index == 0) {
              return TypingIndicator(
                userName: state.typingUsers.length == 1
                    ? state.typingUsers.first
                    : null,
              );
            }

            final messageIndex = index - typingExtraItems;

            // 加载更多指示器（列表顶部，index 最大）
            if (state.isLoadingMore &&
                messageIndex == state.messages.length + 1) {
              return const Padding(
                padding: EdgeInsets.all(AppDimensions.spacing),
                child: N42Loading(),
              );
            }

            // 端对端加密提示 + 群聊 AI 摘要（在所有消息之上）
            if (messageIndex == state.messages.length) {
              final isGroup =
                  widget.conversation.type == ConversationType.group;
              return Column(
                children: [
                  _buildEncryptionNotice(),
                  if (isGroup &&
                      aiAvailable &&
                      state.messages
                              .where(
                                (m) =>
                                    m.type == MessageType.text &&
                                    !m.isSelfDestructing &&
                                    m.content.trim().isNotEmpty,
                              )
                              .length >
                          1) ...[
                    if (_aiSummaryResult != null || _isAiSummarizing)
                      AiSummaryBubble(
                        summary: _aiSummaryResult ?? '',
                        messageCount: _aiSummaryMessageCount,
                        isLoading: _isAiSummarizing,
                        onDismiss: () => setState(() {
                          _aiSummaryResult = null;
                        }),
                      )
                    else
                      AiSummarizeButton(
                        unreadCount: state.messages
                            .where(
                              (m) =>
                                  m.type == MessageType.text &&
                                  !m.isSelfDestructing &&
                                  m.content.trim().isNotEmpty,
                            )
                            .take(50)
                            .length,
                        onTap: _summarizeRecentMessages,
                      ),
                  ],
                ],
              );
            }

            final message = state.messages[messageIndex];
            final previousMessage = messageIndex < state.messages.length - 1
                ? state.messages[messageIndex + 1]
                : null;

            // 判断是否显示时间分隔器
            final showTimeSeparator = _shouldShowTimeSeparator(
              message,
              previousMessage,
            );

            // 群聊中判断是否需要显示发送者名称
            // 如果与上一条消息发送者不同，或者时间间隔较大，则显示名称
            final isGroupChat =
                widget.conversation.type == ConversationType.group;
            final showSenderName =
                isGroupChat &&
                !message.isFromMe &&
                (previousMessage == null ||
                    previousMessage.senderId != message.senderId ||
                    _shouldShowTimeSeparator(message, previousMessage));

            // 检查消息是否被撤回：
            // 1. BLoC state 中已是 redacted 类型（服务端确认或乐观更新）
            // 2. 本会话中通过长按菜单撤回的消息（_recalledMessageIds 追踪）
            // 两个条件满足任意一个即显示"已撤回"提示；
            // 长按菜单撤回的消息（最后一条）额外显示"重新编辑"按钮。
            final isRecalled =
                message.type == MessageType.redacted ||
                _recalledMessageIds.contains(message.id);
            if (isRecalled) {
              // 仅对本会话内通过长按菜单撤回的最后一条消息提供"重新编辑"
              final canReEdit =
                  message.isFromMe &&
                  _recalledMessageIds.contains(message.id) &&
                  _lastRecalledContent != null;
              return Column(
                key: ValueKey(message.id),
                children: [
                  if (showTimeSeparator)
                    TimeSeparator(dateTime: message.timestamp),
                  RecalledMessageWidget(
                    isFromMe: message.isFromMe,
                    onReEdit: canReEdit
                        ? () => _onReEditRecalledMessage()
                        : null,
                  ),
                ],
              );
            }

            // 为消息创建/获取 GlobalKey
            _messageKeys.putIfAbsent(message.id, () => GlobalKey());
            final messageKey = _messageKeys[message.id]!;

            // 翻译状态
            final translatedText = state.translatedMessages[message.id];
            final isTranslatingMsg = state.translatingMessageIds.contains(
              message.id,
            );
            final detectedLang = state.detectedSourceLanguages[message.id];
            final hasTranslation = translatedText != null || isTranslatingMsg;
            final smartReplyOriginal = message.isFromMe
                ? state.smartReplyOriginals[message.id]
                : null;

            // Consecutive messages of one sender read as a block.
            final isGrouped =
                !showTimeSeparator &&
                previousMessage != null &&
                previousMessage.senderId == message.senderId &&
                previousMessage.type != MessageType.system &&
                previousMessage.type != MessageType.notice &&
                previousMessage.type != MessageType.redacted &&
                !_recalledMessageIds.contains(previousMessage.id);

            // Everything a row shows. While it is unchanged the same widget
            // instance is returned and the framework skips the row. Rows that
            // depend on the clock are always rebuilt.
            final canReuse =
                !_isMultiSelectMode &&
                !message.isSelfDestructing &&
                !message.isScheduled &&
                message.type != MessageType.paymentRequest;
            final inputs = (
              message,
              messageKey,
              (showTimeSeparator, isGrouped, showSenderName, today),
              (message.id == _highlightedMessageId, _currentUserId),
              (_messageFontSize, _showLinkPreviews, aiAvailable),
              (translatedText, isTranslatingMsg, detectedLang),
              smartReplyOriginal,
              RemarkService.instance.getRemark(message.senderId),
            );
            if (canReuse) {
              final cached = _messageRows[message.id];
              if (cached != null && cached.$1 == inputs) return cached.$2;
            }

            final row = Column(
              // 稳定 key：加载更多在列表「顶部」插入历史消息时，让 Flutter 按
              // 消息 id 复用 element 而非整体重建（#32 Web 长会话）。
              key: ValueKey(message.id),
              children: [
                if (showTimeSeparator)
                  TimeSeparator(dateTime: message.timestamp),
                // 多选模式下显示复选框
                _isMultiSelectMode
                    ? _buildMultiSelectMessageItem(
                        message: message,
                        messageKey: messageKey,
                        isGroupChat: isGroupChat,
                        showSenderName: showSenderName,
                        isGrouped: isGrouped,
                      )
                    : Container(
                        key: messageKey,
                        child: MessageItem(
                          message: message,
                          isHighlighted: message.id == _highlightedMessageId,
                          onTap: () => _onMessageTap(message),
                          onLongPress: () =>
                              _showWeChatMessageMenu(message, messageKey),
                          onAvatarTap: () => _onAvatarTap(message),
                          onAvatarDoubleTap: () => _onAvatarDoubleTap(message),
                          onResend: () => _onResend(message),
                          isGroupChat: isGroupChat,
                          showSenderName: showSenderName,
                          isGrouped: isGrouped,
                          currentUserId: _currentUserId,
                          onReactionTap: (emoji) =>
                              _addReaction(message, emoji),
                          onPollVote:
                              (
                                pollEventId,
                                optionId,
                                currentVotes,
                                maxSelections,
                              ) => _onPollVote(
                                pollEventId,
                                optionId,
                                currentVotes,
                                maxSelections,
                              ),
                          onEndPoll: (pollEventId) => _onEndPoll(pollEventId),
                          onRedPacketTap: _onRedPacketTap,
                          onContactCardTap: _onContactCardTap,
                          onReplyQuoteTap: _scrollToMessage,
                          onThreadTap: _navigateToThread,
                          messageFontSize: _messageFontSize,
                          showLinkPreview: _showLinkPreviews,
                        ),
                      ),
                // 微信风格：翻译结果显示在消息气泡下方
                if (hasTranslation && !_isMultiSelectMode)
                  TranslatedMessageWidget(
                    translatedText: translatedText ?? '',
                    detectedSourceLanguage: detectedLang,
                    isTranslating: isTranslatingMsg,
                    isFromMe: message.isFromMe,
                  ),
                // 智能回复翻译：显示原文
                if (smartReplyOriginal != null && !_isMultiSelectMode)
                  TranslatedMessageWidget(
                    translatedText: smartReplyOriginal,
                    isFromMe: true,
                    isOriginalDisplay: true,
                  ),
              ],
            );
            if (canReuse) {
              _messageRows[message.id] = (inputs, row);
            } else {
              _messageRows.remove(message.id);
            }
            return row;
          },
        );
      },
    );
  }

  /// 构建多选模式下的消息项
  Widget _buildMultiSelectMessageItem({
    required MessageEntity message,
    required GlobalKey messageKey,
    required bool isGroupChat,
    required bool showSenderName,
    required bool isGrouped,
  }) {
    final isRedacted = message.type == MessageType.redacted;
    final isSelected = !isRedacted && _selectedMessageIds.contains(message.id);

    return Semantics(
      checked: isRedacted ? null : isSelected,
      child: GestureDetector(
        onTap: isRedacted ? null : () => _toggleMessageSelection(message.id),
        child: Container(
          key: messageKey,
          color: isSelected
              ? ChatColors.of(context).messageSelectedBg
              : Colors.transparent,
          child: Row(
            children: [
              // 复选框（已撤回的消息显示禁用状态）
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.spacingS,
                ),
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isRedacted
                        ? context.dividerColor
                        : (isSelected
                              ? AppColors.primaryOf(context)
                              : Colors.transparent),
                    border: Border.all(
                      // redacted 用 textTertiary（淡，禁用语义）；可选中状态用 textSecondary
                      // 保证未选中圆圈在白底上仍清晰可见。
                      color: isRedacted
                          ? context.textTertiary
                          : (isSelected
                                ? AppColors.primaryOf(context)
                                : context.textSecondary),
                      width: 2,
                    ),
                  ),
                  child: isRedacted
                      ? Icon(Icons.block, size: 14, color: context.textTertiary)
                      : (isSelected
                            ? const Icon(
                                Icons.check,
                                size: 16,
                                color: Colors.white,
                              )
                            : null),
                ),
              ),
              // 消息内容
              Expanded(
                child: IgnorePointer(
                  child: MessageItem(
                    message: message,
                    isHighlighted: message.id == _highlightedMessageId,
                    onTap: () {},
                    onLongPress: () {},
                    onAvatarTap: () {},
                    onResend: () {},
                    isGroupChat: isGroupChat,
                    showSenderName: showSenderName,
                    isGrouped: isGrouped,
                    currentUserId: _currentUserId,
                    onReactionTap: null, // 多选模式下不响应表情点击
                    onRedPacketTap: null, // 多选模式下不响应红包点击
                    messageFontSize: _messageFontSize,
                    showLinkPreview: _showLinkPreviews,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 构建端对端加密提示
  Widget _buildEncryptionNotice() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: AppDimensions.spacing,
        horizontal: AppDimensions.spacingXL,
      ),
      child: Text.rich(
        TextSpan(
          children: [
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(
                  end: AppDimensions.spacingXS,
                ),
                child: Icon(
                  Icons.lock_outline,
                  size: 14,
                  color: ChatColors.of(context).timeSeparatorText,
                ),
              ),
            ),
            TextSpan(
              text:
                  S.of(context)?.chatEncryptionNotice ??
                  'This chat is end-to-end encrypted. Only you and the recipient can read the messages.',
            ),
          ],
        ),
        textAlign: TextAlign.center,
        style: AppTextStyles.caption.copyWith(
          color: ChatColors.of(context).timeSeparatorText,
        ),
      ),
    );
  }

  /// 构建置顶消息横幅
  Widget _buildPinnedMessageBanner() {
    return BlocBuilder<ChatBloc, ChatState>(
      buildWhen: (prev, curr) =>
          prev.pinnedMessages != curr.pinnedMessages ||
          prev.currentPinnedIndex != curr.currentPinnedIndex,
      builder: (context, state) {
        if (state.pinnedMessages.isEmpty) {
          return const SizedBox.shrink();
        }

        final msg = state.currentPinnedMessage;
        if (msg == null) return const SizedBox.shrink();

        final bgColor = context.surfaceColor;
        final textColor = context.textPrimary;
        final secondaryTextColor = context.textSecondary;

        return Material(
          color: bgColor,
          child: InkWell(
            onTap: () => _scrollToMessage(msg.id),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.spacingM,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: context.dividerColor, width: 0.5),
                ),
              ),
              child: Row(
                children: [
                  // 置顶图标
                  Icon(
                    Icons.push_pin,
                    size: 16,
                    color: AppColors.primaryOf(context),
                  ),
                  const SizedBox(width: AppDimensions.spacingS),
                  // 消息内容预览
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          msg.senderName,
                          style: AppTextStyles.caption.copyWith(
                            fontWeight: FontWeight.w500,
                            color: AppColors.primaryOnTintOf(context),
                          ),
                        ),
                        Text(
                          _getPinnedMessagePreview(msg),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: textColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // 多条置顶时显示计数和导航
                  if (state.pinnedMessages.length > 1) ...[
                    const SizedBox(width: AppDimensions.spacingS),
                    N42TapArea(
                      onTap: () {
                        context.read<ChatBloc>().add(
                          const NavigatePinnedMessage(1),
                        );
                      },
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusL,
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppDimensions.spacingS,
                          vertical: AppDimensions.spacingXS,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryOf(context)
                              .withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(
                            AppDimensions.radiusL,
                          ),
                        ),
                        child: Text(
                          '${state.currentPinnedIndex + 1}/${state.pinnedMessages.length}',
                          style: AppTextStyles.captionSmall.copyWith(
                            color: AppColors.primaryOnTintOf(context),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                  // 关闭按钮（如果有权限可以取消置顶）
                  if (state.canPinMessages)
                    IconButton(
                      icon: Icon(
                        Icons.close,
                        size: 16,
                        color: secondaryTextColor,
                      ),
                      padding: EdgeInsets.zero,
                      tooltip: S.of(context)?.conversationUnpin ?? 'Unpin',
                      onPressed: () {
                        context.read<ChatBloc>().add(UnpinMessage(msg.id));
                      },
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// 获取置顶消息预览文本
  String _getPinnedMessagePreview(MessageEntity msg) {
    switch (msg.type) {
      case MessageType.text:
        return msg.content;
      case MessageType.image:
        return '[${S.of(context)?.commonImage ?? 'Image'}]';
      case MessageType.video:
        return '[${S.of(context)?.chatVideoTitle ?? 'Video'}]';
      case MessageType.audio:
        return '[${S.of(context)?.chatVoiceMessage ?? 'Voice'}]';
      case MessageType.file:
        return '[${S.of(context)?.commonFile ?? 'File'}] ${msg.metadata?.fileName ?? ''}';
      case MessageType.location:
        return '[${S.of(context)?.chatLocation ?? 'Location'}]';
      default:
        return msg.content.isNotEmpty
            ? msg.content
            : '[${S.of(context)?.chatMessage ?? 'Message'}]';
    }
  }

  Widget _buildReplyPreview() {
    // 预先从父级 context 获取本地化，避免 BlocBuilder 内部 context 语言不正确
    final l10n = S.of(context);

    return BlocBuilder<ChatBloc, ChatState>(
      buildWhen: (prev, curr) => prev.replyTarget != curr.replyTarget,
      builder: (_, state) {
        if (state.replyTarget == null) {
          return const SizedBox.shrink();
        }

        final replyToText =
            l10n?.chatReplyTo(state.replyTarget!.senderName) ??
            'Reply to ${state.replyTarget!.senderName}';

        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spacing,
            vertical: AppDimensions.spacingS,
          ),
          decoration: BoxDecoration(
            color: context.surfaceColor,
            border: Border(
              top: BorderSide(color: context.dividerColor, width: 0.5),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.primaryOf(context),
                  borderRadius: BorderRadius.circular(1.5),
                ),
              ),
              const SizedBox(width: AppDimensions.spacingS),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      replyToText,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.primaryOnTintOf(context),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      state.replyTarget!.content,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 18),
                padding: EdgeInsets.zero,
                tooltip: l10n?.commonCancel ?? 'Cancel',
                onPressed: () {
                  context.read<ChatBloc>().add(const SetReplyTarget(null));
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEditPreview() {
    final l10n = S.of(context);

    return BlocBuilder<ChatBloc, ChatState>(
      buildWhen: (prev, curr) => prev.editingMessage != curr.editingMessage,
      builder: (_, state) {
        if (state.editingMessage == null) {
          return const SizedBox.shrink();
        }

        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spacing,
            vertical: AppDimensions.spacingS,
          ),
          decoration: BoxDecoration(
            color: context.surfaceColor,
            border: Border(
              top: BorderSide(color: context.dividerColor, width: 0.5),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.warning,
                  borderRadius: BorderRadius.circular(1.5),
                ),
              ),
              const SizedBox(width: AppDimensions.spacingS),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n?.commonEdit ?? 'Edit',
                      style: AppTextStyles.caption.copyWith(
                        color: ChatContrast.onTint(
                          AppColors.warning,
                          [context.surfaceColor],
                          dark: context.isDarkMode,
                        ),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      state.editingMessage!.content,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 18),
                padding: EdgeInsets.zero,
                tooltip: l10n?.commonCancel ?? 'Cancel',
                onPressed: () {
                  context.read<ChatBloc>().add(const SetEditTarget(null));
                  _inputController.clear();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  /// 构建多选模式底部工具栏
  Widget _buildMultiSelectBottomBar() {
    final hasSelection = _selectedMessageIds.isNotEmpty;

    // 是否有可撤回的消息（自己发的、未被撤回的）
    final stateMessages = context.read<ChatBloc>().state.messages;
    final hasOwnSelection =
        hasSelection &&
        stateMessages.any(
          (m) =>
              _selectedMessageIds.contains(m.id) &&
              m.isFromMe &&
              m.type != MessageType.redacted,
        );

    return Container(
      padding: EdgeInsets.only(
        left: AppDimensions.spacing,
        right: AppDimensions.spacing,
        top: AppDimensions.spacingM,
        bottom: MediaQuery.of(context).padding.bottom + 12,
      ),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        border: Border(
          top: BorderSide(color: context.dividerColor, width: 0.5),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildMultiSelectAction(
            icon: Icons.forward,
            label: S.of(context)?.chatMultiForward ?? 'Forward',
            enabled: hasSelection,
            onTap: hasSelection ? _forwardSelectedMessages : null,
          ),
          _buildMultiSelectAction(
            icon: Icons.star_border,
            label: S.of(context)?.chatCollect ?? 'Collect',
            enabled: hasSelection,
            onTap: hasSelection ? _favoriteSelectedMessages : null,
          ),
          _buildMultiSelectAction(
            icon: Icons.undo,
            label: S.of(context)?.chatRecall ?? 'Recall',
            enabled: hasOwnSelection,
            onTap: hasOwnSelection ? _recallSelectedMessages : null,
            isDestructive: true,
          ),
          _buildMultiSelectAction(
            icon: Icons.delete_outline,
            label: S.of(context)?.commonDelete ?? 'Delete',
            enabled: hasSelection,
            onTap: hasSelection ? _deleteSelectedMessages : null,
            isDestructive: true,
          ),
        ],
      ),
    );
  }

  Widget _buildMultiSelectAction({
    required IconData icon,
    required String label,
    required bool enabled,
    VoidCallback? onTap,
    bool isDestructive = false,
  }) {
    final color = !enabled
        ? context.textTertiary
        : isDestructive
        ? (context.isDarkMode ? AppColors.error : AppColors.errorFill)
        : context.textPrimary;

    // Equal shares keep four localized labels inside a 320pt-wide bar.
    return Expanded(
      child: N42TapArea(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spacingXS,
            vertical: AppDimensions.spacingS,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: AppDimensions.spacingXS),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption.copyWith(color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// First-load placeholder shaped like a conversation.
class _MessageListSkeleton extends StatelessWidget {
  const _MessageListSkeleton();

  // Fraction of the row width; negative values are own messages.
  static const _widths = [.42, .6, -.36, -.52, .5, -.3, .56, .34, -.48];

  @override
  Widget build(BuildContext context) {
    final fill = AppColors.placeholderOf(context.isDarkMode);
    return Semantics(
      label: S.of(context)?.commonLoading ?? 'Loading...',
      child: ListView.builder(
        reverse: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spacing,
          vertical: AppDimensions.spacingM,
        ),
        itemCount: _widths.length,
        itemBuilder: (_, index) => Padding(
          padding: const EdgeInsets.symmetric(vertical: AppDimensions.spacingS),
          child: FractionallySizedBox(
            widthFactor: _widths[index].abs(),
            alignment: _widths[index] < 0
                ? AlignmentDirectional.centerEnd
                : AlignmentDirectional.centerStart,
            child: Container(
              height: 40,
              decoration: BoxDecoration(
                color: fill,
                borderRadius: BorderRadius.circular(AppDimensions.radiusL),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
