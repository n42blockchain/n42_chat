import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/theme/chat_colors.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../../domain/entities/ai_assistant_entity.dart';
import '../../../domain/repositories/ai_repository.dart';
import '../../blocs/ai_assistant/ai_assistant_bloc.dart';
import '../../blocs/ai_assistant/ai_assistant_event.dart';
import '../../blocs/ai_assistant/ai_assistant_state.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/profile/card_list_skeleton.dart';
import 'ai_assistant_settings_page.dart';

/// AI 助手聊天页面
class AiAssistantPage extends StatelessWidget {
  final String? assistantId;
  final bool showSettings;

  const AiAssistantPage({
    super.key,
    this.assistantId,
    this.showSettings = false,
  });

  @override
  Widget build(BuildContext context) {
    if (!getIt.isRegistered<IAiRepository>()) {
      return Scaffold(
        appBar: N42AppBar(title: S.of(context)?.aiAssistant ?? 'AI Assistant'),
        backgroundColor: context.pageBackground,
        body: N42EmptyState(
          icon: Icons.smart_toy_outlined,
          iconSize: 64,
          title:
              S.of(context)?.aiAssistantNotConfigured ??
              'AI service not configured',
        ),
      );
    }
    return BlocProvider(
      create: (_) =>
          (getIt.isRegistered<AiAssistantBloc>()
                ? getIt<AiAssistantBloc>()
                : AiAssistantBloc(aiRepository: getIt<IAiRepository>()))
            ..add(InitializeAiAssistant(assistantId: assistantId)),
      child: showSettings
          ? const AiAssistantSettingsPage()
          : _AiAssistantView(assistantId: assistantId),
    );
  }
}

class _AiAssistantView extends StatefulWidget {
  const _AiAssistantView({this.assistantId});

  final String? assistantId;

  @override
  State<_AiAssistantView> createState() => _AiAssistantViewState();
}

class _AiAssistantViewState extends State<_AiAssistantView> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  String? _lastShownError;

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  /// Keeps the growing answer in view, unless the user scrolled up to read.
  void _followStream() {
    if (!_scrollController.hasClients ||
        _scrollController.position.extentAfter > 80) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  void _sendMessage() {
    final blocState = context.read<AiAssistantBloc>().state;
    if (!_canSend(blocState)) return;

    final text = _textController.text.trim();

    context.read<AiAssistantBloc>().add(SendAiMessage(text));
    _textController.clear();
    _scrollToBottom();
  }

  bool _canSend(AiAssistantState state) {
    return state.isAvailable &&
        !state.isGenerating &&
        _textController.text.trim().isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final l10n = S.of(context);

    return BlocConsumer<AiAssistantBloc, AiAssistantState>(
      listenWhen: (previous, current) =>
          previous.error != current.error ||
          previous.isGenerating != current.isGenerating ||
          previous.streamingText != current.streamingText ||
          previous.messages != current.messages,
      listener: (context, state) {
        if (state.isGenerating && state.streamingText.isNotEmpty) {
          _followStream();
          return;
        }
        if (state.error == null) {
          _lastShownError = null;
        } else if (state.assistant != null && state.error != _lastShownError) {
          _lastShownError = state.error;
          ScaffoldMessenger.maybeOf(context)
              ?.showSnackBar(SnackBar(content: Text(state.error!)));
        }
        if (state.isGenerating || state.messages.isNotEmpty) {
          _scrollToBottom();
        }
      },
      // Streamed text rebuilds only the last bubble, see _buildStreamingBubble.
      buildWhen: (previous, current) =>
          previous.assistant != current.assistant ||
          previous.messages != current.messages ||
          previous.isLoading != current.isLoading ||
          previous.isGenerating != current.isGenerating ||
          previous.isAvailable != current.isAvailable ||
          previous.error != current.error,
      builder: (context, state) {
        final assistantName = state.assistant?.name ?? 'N42 AI';

        return Scaffold(
          backgroundColor: context.pageBackground,
          appBar: N42AppBar(
            title: assistantName,
            actions: [
              IconButton(
                icon: Icon(
                  Icons.settings_outlined,
                  size: AppDimensions.iconSize,
                  color: AppColors.primaryOf(context),
                ),
                tooltip: l10n?.aiAssistantSettings ?? 'AI Settings',
                onPressed: () => _openSettings(context),
              ),
              IconButton(
                icon: Icon(
                  Icons.delete_outline,
                  size: AppDimensions.iconSize,
                  color: AppColors.errorTextOf(context),
                ),
                tooltip: l10n?.aiAssistantClearHistory ?? 'Clear chat history',
                onPressed: () => _confirmClearHistory(context, l10n),
              ),
            ],
          ),
          body: Column(
            children: [
              // 消息列表
              Expanded(
                child: state.isLoading
                    ? Semantics(
                        label: l10n?.commonLoading ?? 'Loading...',
                        child: const CardListSkeleton(itemCount: 4, lines: 2),
                      )
                    : state.assistant == null && state.error != null
                    ? N42EmptyState(
                        icon: Icons.cloud_off_outlined,
                        iconSize: 64,
                        title: l10n?.commonLoadFailed ?? 'Failed to load',
                        buttonText: l10n?.commonRetry ?? 'Retry',
                        onButtonPressed: () =>
                            context.read<AiAssistantBloc>().add(
                              InitializeAiAssistant(
                                assistantId: widget.assistantId,
                              ),
                            ),
                      )
                    : _buildMessageList(context, state, isDark),
              ),
              // 输入栏
              _buildInputBar(context, state),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMessageList(
    BuildContext context,
    AiAssistantState state,
    bool isDark,
  ) {
    final allMessages = state.messages;

    if (allMessages.isEmpty && !state.isGenerating) {
      return _buildWelcome(context, state, isDark);
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spacing,
        vertical: AppDimensions.spacingS,
      ),
      itemCount: allMessages.length + (state.isGenerating ? 1 : 0),
      itemBuilder: (context, index) {
        if (index < allMessages.length) {
          return _buildMessageBubble(allMessages[index], isDark);
        }
        // 流式响应中的消息
        return BlocSelector<AiAssistantBloc, AiAssistantState, String>(
          selector: (state) => state.streamingText,
          builder: (context, text) => _buildStreamingBubble(text),
        );
      },
    );
  }

  Widget _buildWelcome(
    BuildContext context,
    AiAssistantState state,
    bool isDark,
  ) {
    final l10n = S.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.spacing),
        child: Column(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: chatCircleDecoration(
                context,
                color: ChatColors.of(context)
                    .brandTint(AppColors.primaryOf(context)),
              ),
              child: Icon(
                Icons.smart_toy_outlined,
                size: 36,
                color: AppColors.primaryOf(context),
              ),
            ),
            const SizedBox(height: AppDimensions.spacingM),
            Text(
              state.assistant?.name ?? 'N42 AI',
              textAlign: TextAlign.center,
              style: AppTextStyles.headlineMedium.copyWith(
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: AppDimensions.spacingS),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Text(
                l10n?.aiAssistantWelcome ?? 'Ask me anything! I can help with questions, writing, analysis, and more.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: context.textSecondary,
                ),
              ),
            ),
            if (!state.isAvailable) ...[
              const SizedBox(height: AppDimensions.spacingXL),
              Container(
                padding: const EdgeInsets.all(AppDimensions.spacing),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
                ),
                child: Text(
                  l10n?.aiAssistantNotConfigured ?? 'AI service not configured. Please set API key in settings.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMedium.copyWith(
                    // Orange shade that reaches 4.5:1 on its 10% tint.
                    color: ChatContrast.onTint(
                      AppColors.warning,
                      [context.pageBackground],
                      dark: isDark,
                      alpha: 0.1,
                    ),
                  ),
                ),
              ),
            ],
            // Web3 快捷建议 chips
            if (state.isAvailable) ...[
              const SizedBox(height: AppDimensions.spacingXL),
              Wrap(
                spacing: AppDimensions.spacingS,
                runSpacing: AppDimensions.spacingS,
                alignment: WrapAlignment.center,
                children: [
                  _buildSuggestionChip(
                    context,
                    l10n?.aiSuggestionGasFee ?? 'What is Gas fee?',
                    Icons.local_gas_station_outlined,
                  ),
                  _buildSuggestionChip(
                    context,
                    l10n?.aiSuggestionDefi ?? 'DeFi Beginner Guide',
                    Icons.account_balance_outlined,
                  ),
                  _buildSuggestionChip(
                    context,
                    l10n?.aiSuggestionSecurity ??
                        'How to check contract security',
                    Icons.security_outlined,
                  ),
                  _buildSuggestionChip(
                    context,
                    l10n?.aiSuggestionBridge ?? 'Cross-chain bridging',
                    Icons.swap_horiz_outlined,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionChip(
    BuildContext context,
    String label,
    IconData icon,
  ) {
    final accent = AppColors.primaryOf(context);
    final radius = BorderRadius.circular(AppDimensions.radiusFull);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          context.read<AiAssistantBloc>().add(SendAiMessage(label));
        },
        borderRadius: radius,
        child: Ink(
          decoration: BoxDecoration(
            color: ChatColors.of(context).brandTint(accent),
            borderRadius: radius,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppDimensions.buttonHeight,
            ),
            // Row(mainAxisSize.min) keeps the chip compact inside Wrap.
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.spacingM,
                vertical: AppDimensions.spacingS,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: AppDimensions.iconSizeSmall, color: accent),
                  const SizedBox(width: AppDimensions.spacingXS + 2),
                  Flexible(
                    child: Text(
                      label,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: context.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMessageBubble(AiChatMessage message, bool isDark) {
    final isUser = message.isUser;
    final body = AppTextStyles.bodyMedium.copyWith(
      color: isUser ? Colors.white : context.textPrimary,
      height: 1.5,
    );
    final colors = ChatColors.of(context);

    return _buildBubble(
      isUser: isUser,
      child: GestureDetector(
        onLongPress: () => _copyMessage(message.content),
        child: isUser
            ? SelectableText(message.content, style: body)
            : MarkdownBody(
                data: message.content,
                selectable: true,
                styleSheet: MarkdownStyleSheet(
                  p: body,
                  code: AppTextStyles.bodySmall.copyWith(
                    color: colors.codeText,
                    backgroundColor: colors.codeBlockBg,
                    fontFamily: 'monospace',
                  ),
                  codeblockDecoration: BoxDecoration(
                    color: colors.codeBlockBg,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                  ),
                  listBullet: body,
                  strong: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
      ),
    );
  }

  Widget _buildStreamingBubble(String text) {
    return _buildBubble(
      isUser: false,
      child: text.isEmpty
          ? _buildTypingIndicator()
          : SelectableText(
              text,
              style: AppTextStyles.bodyMedium.copyWith(
                color: context.textPrimary,
                height: 1.5,
              ),
            ),
    );
  }

  /// The side and the fill tell who is speaking, so no avatars are needed.
  Widget _buildBubble({required bool isUser, required Widget child}) {
    const radius = Radius.circular(AppDimensions.cardRadius);
    const tail = Radius.circular(AppDimensions.radiusXS);
    return Align(
      alignment: isUser
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        margin: EdgeInsetsDirectional.only(
          start: isUser ? AppDimensions.spacingXXL : 0,
          end: isUser ? 0 : AppDimensions.spacingXL,
          top: AppDimensions.spacingXS,
          bottom: AppDimensions.spacingXS,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spacing,
          vertical: AppDimensions.spacingM,
        ),
        decoration:
            chatCardDecoration(
              context,
              // Fill shade keeps the white user text at 4.5:1.
              color: isUser
                  ? AppColors.primaryFillOf(context)
                  : context.surfaceColor,
            ).copyWith(
              borderRadius: BorderRadiusDirectional.only(
                topStart: isUser ? radius : tail,
                topEnd: isUser ? tail : radius,
                bottomStart: radius,
                bottomEnd: radius,
              ),
            ),
        child: child,
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (i) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: _TypingDot(delay: i * 200),
        );
      }),
    );
  }

  Widget _buildInputBar(BuildContext context, AiAssistantState state) {
    final l10n = S.of(context);

    const noBorder = InputBorder.none;
    return Container(
      padding: EdgeInsets.only(
        left: AppDimensions.spacing,
        right: AppDimensions.spacing,
        top: AppDimensions.spacingS,
        bottom: MediaQuery.of(context).padding.bottom + AppDimensions.spacingS,
      ),
      color: context.pageBackground,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Container(
              constraints: const BoxConstraints(maxHeight: 120),
              decoration: BoxDecoration(
                color: context.surfaceColor,
                borderRadius: BorderRadius.circular(AppDimensions.buttonRadius),
              ),
              child: TextField(
                controller: _textController,
                focusNode: _focusNode,
                maxLines: null,
                textInputAction: TextInputAction.newline,
                enabled: state.isAvailable && !state.isGenerating,
                decoration: InputDecoration(
                  hintText: l10n?.callTypeMessage ?? 'Type a message...',
                  hintStyle: AppTextStyles.bodyMedium.copyWith(
                    color: context.textSecondary,
                  ),
                  filled: false,
                  border: noBorder,
                  enabledBorder: noBorder,
                  focusedBorder: noBorder,
                  disabledBorder: noBorder,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.spacing,
                    vertical: 10,
                  ),
                ),
                style: AppTextStyles.bodyMedium.copyWith(
                  color: context.textPrimary,
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
          ),
          const SizedBox(width: AppDimensions.spacingS),
          if (state.isGenerating)
            IconButton(
              tooltip: l10n?.aiAssistantStopGenerating ?? 'Stop generating',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(
                minWidth: AppDimensions.buttonHeight,
                minHeight: AppDimensions.buttonHeight,
              ),
              onPressed: () =>
                  context.read<AiAssistantBloc>().add(const StopAiGeneration()),
              icon: Container(
                width: AppDimensions.buttonHeight,
                height: AppDimensions.buttonHeight,
                decoration: BoxDecoration(
                  color: AppColors.errorFill,
                  borderRadius: BorderRadius.circular(
                    AppDimensions.buttonRadius,
                  ),
                ),
                child: const Icon(Icons.stop, color: Colors.white, size: 20),
              ),
            )
          else
            // Typing rebuilds only this button, not the conversation.
            ListenableBuilder(
              listenable: _textController,
              builder: (context, _) {
                final canSend = _canSend(state);
                return IconButton(
                  tooltip: l10n?.commonSend ?? 'Send',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: AppDimensions.buttonHeight,
                    minHeight: AppDimensions.buttonHeight,
                  ),
                  onPressed: canSend ? _sendMessage : null,
                  icon: Container(
                    width: AppDimensions.buttonHeight,
                    height: AppDimensions.buttonHeight,
                    decoration: BoxDecoration(
                      color: canSend
                          ? AppColors.primaryFillOf(context)
                          : AppColors.primaryFillOf(context)
                                .withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(
                        AppDimensions.buttonRadius,
                      ),
                    ),
                    child: const Icon(
                      Icons.arrow_upward,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  void _copyMessage(String text) {
    Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(S.of(context)?.chatCopied ?? 'Copied'),
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  void _openSettings(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: context.read<AiAssistantBloc>(),
          child: const AiAssistantSettingsPage(),
        ),
      ),
    );
  }

  void _confirmClearHistory(BuildContext context, S? l10n) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: dialogContext.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
        ),
        title: Text(
          l10n?.aiAssistantClearHistory ?? 'Clear History',
          style: TextStyle(color: dialogContext.textPrimary),
        ),
        content: Text(
          l10n?.aiAssistantClearHistoryConfirm ??
              'Are you sure you want to clear all chat history?',
          style: TextStyle(color: dialogContext.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              l10n?.commonCancel ?? 'Cancel',
              style: TextStyle(color: dialogContext.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              context.read<AiAssistantBloc>().add(const ClearAiChatHistory());
            },
            child: Text(
              l10n?.commonDelete ?? 'Delete',
              style: TextStyle(
                color: AppColors.errorTextOf(dialogContext),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 打字动画圆点
class _TypingDot extends StatefulWidget {
  final int delay;

  const _TypingDot({required this.delay});

  @override
  State<_TypingDot> createState() => _TypingDotState();
}

class _TypingDotState extends State<_TypingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _animation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _controller.repeat(reverse: true);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Opacity(
          opacity: 0.3 + (_animation.value * 0.7),
          child: Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: AppColors.primaryOf(context),
              shape: BoxShape.circle,
            ),
          ),
        );
      },
    );
  }
}
