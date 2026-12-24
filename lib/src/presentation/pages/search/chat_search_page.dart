import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../domain/entities/message_entity.dart';
import '../../../domain/entities/search_result_entity.dart';
import '../../blocs/search/search_bloc.dart';
import '../../blocs/search/search_event.dart';
import '../../blocs/search/search_state.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/detail_group.dart';
import 'search_message_filter_sheet.dart';
import 'search_result_tile.dart';
import '../../../n42_chat.dart';
import '../../../core/theme/app_dimensions.dart';

/// 房间内搜索页面
class ChatSearchPage extends StatefulWidget {
  final String roomId;
  final String initialQuery;
  final bool returnSelectedMessageId;

  const ChatSearchPage({
    super.key,
    required this.roomId,
    this.initialQuery = '',
    this.returnSelectedMessageId = false,
  });

  @override
  State<ChatSearchPage> createState() => _ChatSearchPageState();
}

class _ChatSearchPageState extends State<ChatSearchPage> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  MessageSearchFilter? _messageFilter;

  @override
  void initState() {
    super.initState();
    final initialQuery = widget.initialQuery.trim();
    if (initialQuery.isNotEmpty) {
      _searchController.text = initialQuery;
      _searchController.selection = TextSelection.collapsed(
        offset: initialQuery.length,
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _focusNode.requestFocus();
      if (initialQuery.isNotEmpty) {
        _onSearchChanged(initialQuery);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    context.read<SearchBloc>().add(
      SearchInChat(widget.roomId, query, filter: _messageFilter),
    );
  }

  Future<void> _showFilters() async {
    final nextFilter = await showMessageSearchFilterSheet(
      context,
      currentFilter: _messageFilter ?? const MessageSearchFilter(),
    );
    if (!mounted || nextFilter == null) return;
    setState(() => _messageFilter = nextFilter.isEmpty ? null : nextFilter);
    final query = _searchController.text.trim();
    if (query.isNotEmpty) {
      _onSearchChanged(query);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(56),
        child: SafeArea(child: _buildSearchBar()),
      ),
      body: BlocBuilder<SearchBloc, SearchState>(
        builder: (context, state) {
          if (state is SearchError) {
            return N42EmptyState.error(
              title: S.of(context)?.searchError ?? 'Search Error',
              description: S.of(context)?.ui3CheckNetworkRetry,
              buttonText: S.of(context)?.commonRetry,
              onButtonPressed: () => _onSearchChanged(_searchController.text),
            );
          }

          if (state is ChatSearchState) {
            return _buildResults(state);
          }

          return _buildInitialState();
        },
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spacingS,
        vertical: AppDimensions.spacingS,
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(AppIcons.back, color: context.textPrimary),
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => Navigator.pop(context),
          ),
          Expanded(
            child: N42SearchBar(
              controller: _searchController,
              focusNode: _focusNode,
              hintText: S.of(context)?.chatSearchHint ?? 'Search messages',
              onChanged: _onSearchChanged,
              onClear: _focusNode.requestFocus,
              showCancelButton: false,
            ),
          ),
          const SizedBox(width: AppDimensions.spacingS),
          IconButton(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  Icons.tune,
                  color: _messageFilter == null
                      ? context.textPrimary
                      : AppColors.primaryOf(context),
                ),
                if (_messageFilter != null)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: AppColors.primaryOf(context),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            tooltip: S.of(context)?.mediaEditorFilter ?? 'Filter',
            onPressed: _showFilters,
          ),
        ],
      ),
    );
  }

  Widget _buildInitialState() {
    return Center(
      child: N42EmptyState(
        icon: Icons.search,
        title: S.of(context)?.searchMessageLabel ?? 'Search Messages',
        description:
            S.of(context)?.searchEnterKeywordToSearch ??
            'Enter keyword to start searching',
      ),
    );
  }

  Widget _buildResults(ChatSearchState state) {
    final results = state.results;
    if (results.query.isEmpty) {
      return _buildInitialState();
    }

    if (results.isEmpty) {
      if (state.isSearching) return const PeopleListSkeleton();
      return Center(
        child: N42EmptyState.noSearchResult(
          title: S.of(context)?.searchNoResults ?? 'No results',
          description:
              S.of(context)?.ui3TryDifferentKeywords ??
              'Try different keywords',
        ),
      );
    }

    return Column(
      children: [
        if (state.isSearching) const LinearProgressIndicator(minHeight: 2),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spacingXL,
            vertical: AppDimensions.spacingS,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              [
                '${results.totalCount}${results.hasMore ? '+' : ''} '
                    '${S.of(context)?.searchMessageLabel ?? 'messages'}',
                if (results.filter case final filter?)
                  S.of(context)?.ui3FiltersActive(filter.activeCount) ??
                      'Filters active: ${filter.activeCount}',
              ].join(' · '),
              style: AppTextStyles.bodySmall.copyWith(
                color: context.textSecondary,
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.spacing,
              0,
              AppDimensions.spacing,
              AppDimensions.spacingXL,
            ),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            itemCount: results.messages.length + (results.hasMore ? 1 : 0),
            itemBuilder: (context, index) {
              if (index >= results.messages.length) {
                return Padding(
                  padding: const EdgeInsets.only(top: AppDimensions.spacingS),
                  child: TextButton(
                    onPressed: state.isSearching
                        ? null
                        : () => context.read<SearchBloc>().add(
                            const LoadMoreChatResults(),
                          ),
                    child: Text(S.of(context)?.ui3LoadMore ?? 'Load more'),
                  ),
                );
              }
              return LazyCardRow(
                isFirst: index == 0,
                isLast: index == results.messages.length - 1,
                dividerIndent: AppDimensions.spacing,
                child: _buildMessageTile(
                  results.messages[index],
                  results.query,
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMessageTile(MessageEntity message, String query) {
    final preview = _messagePreview(message);
    // The tile paints on the nearest Material, so give it one inside the
    // rounded card.
    return Material(
      color: context.surfaceColor,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spacing,
          vertical: 6,
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                message.senderName.isNotEmpty
                    ? message.senderName
                    : message.senderId,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  color: context.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: AppDimensions.spacingM),
            Text(
              DateFormat('MM-dd HH:mm').format(message.timestamp),
              style: AppTextStyles.conversationTime.copyWith(
                color: context.textSupporting,
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: AppDimensions.spacingXS),
          child: HighlightedText(
            preview,
            keyword: query,
            maxLines: 2,
            style: AppTextStyles.bodyMedium.copyWith(
              color: context.textSupporting,
            ),
          ),
        ),
        onTap: () {
          if (widget.returnSelectedMessageId) {
            Navigator.pop(context, message.id);
            return;
          }
          N42Chat.openConversation(
            widget.roomId,
            context: context,
            targetMessageId: message.id,
          );
        },
      ),
    );
  }

  String _messagePreview(MessageEntity message) {
    if (message.content.trim().isNotEmpty) {
      return message.content;
    }

    final l10n = S.of(context);
    return switch (message.type) {
      MessageType.image => l10n?.commonImage ?? '[Image]',
      MessageType.video => l10n?.chatVideo ?? '[Video]',
      MessageType.voice || MessageType.audio => l10n?.chatVoice ?? '[Voice]',
      MessageType.file => l10n?.commonFile ?? '[File]',
      MessageType.location => l10n?.chatLocation ?? '[Location]',
      _ => '[${l10n?.searchMessageLabel ?? 'Message'}]',
    };
  }
}
