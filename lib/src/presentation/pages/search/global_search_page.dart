import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../domain/entities/search_result_entity.dart';
import '../../blocs/search/search_bloc.dart';
import '../../blocs/search/search_event.dart';
import '../../blocs/search/search_state.dart';
import '../../widgets/common/common_widgets.dart';
import 'search_result_tile.dart';
import 'search_message_filter_sheet.dart';
import '../../../n42_chat.dart';
import '../../../core/theme/app_dimensions.dart';

/// 全局搜索页面
class GlobalSearchPage extends StatefulWidget {
  const GlobalSearchPage({super.key});

  @override
  State<GlobalSearchPage> createState() => _GlobalSearchPageState();
}

class _GlobalSearchPageState extends State<GlobalSearchPage> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  MessageSearchFilter? _messageFilter;

  @override
  void initState() {
    super.initState();
    context.read<SearchBloc>().add(const LoadSearchHistory());
    _focusNode.requestFocus();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onSearch(String query) {
    context.read<SearchBloc>().add(
      PerformSearch(query, filter: _messageFilter),
    );
  }

  void _clearSearch() {
    _searchController.clear();
    context.read<SearchBloc>().add(const ClearSearch());
    _focusNode.requestFocus();
  }

  Future<void> _showFilters() async {
    final nextFilter = await showMessageSearchFilterSheet(
      context,
      currentFilter: _messageFilter ?? const MessageSearchFilter(),
    );
    if (!mounted) {
      return;
    }
    setState(() => _messageFilter = nextFilter);
    final query = _searchController.text.trim();
    if (query.isNotEmpty) {
      _onSearch(query);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey<String>('chat_global_search_page'),
      backgroundColor: context.pageBackground,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(56),
        child: SafeArea(child: _buildSearchBar()),
      ),
      body: BlocBuilder<SearchBloc, SearchState>(
        builder: (context, state) {
          if (state is SearchLoading) {
            return Center(
              child: CircularProgressIndicator(
                color: AppColors.primaryOf(context),
              ),
            );
          }

          if (state is SearchLoaded) {
            return _buildSearchResults(state);
          }

          if (state is SearchError) {
            return Center(
              child: N42EmptyState(
                icon: Icons.error_outline,
                title: S.of(context)?.searchError ?? 'Search Error',
                description: state.message,
              ),
            );
          }

          // SearchInitial
          if (state is SearchInitial) {
            return _buildSearchHistory(state);
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildSearchBar() {
    final accent = AppColors.primaryOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spacingS,
        vertical: AppDimensions.spacingS,
      ),
      color: context.navBarColor,
      child: Row(
        children: [
          // 工具性返回保持中性色
          IconButton(
            icon: Icon(AppIcons.back, color: context.textPrimary),
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => Navigator.pop(context),
          ),

          // V3 搜索框：8pt 圆角 + 中性描边，聚焦时品牌色描边
          Expanded(
            child: N42SearchBar(
              controller: _searchController,
              focusNode: _focusNode,
              hintText:
                  S.of(context)?.searchPlaceholder ??
                  'Search contacts, groups, messages',
              onChanged: _onSearch,
              onClear: _clearSearch,
              showCancelButton: false,
            ),
          ),

          const SizedBox(width: AppDimensions.spacingXS),
          IconButton(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(Icons.tune, color: accent),
                if (_messageFilter != null)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: AppColors.primaryFillOf(context),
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

  Widget _buildSearchHistory(SearchInitial state) {
    if (state.recentSearches.isEmpty) {
      return Center(
        child: N42EmptyState(
          icon: Icons.search,
          title:
              S.of(context)?.searchContactsGroupsMessages ??
              'Search contacts, groups and messages',
          description:
              S.of(context)?.searchEnterKeywordToSearch ??
              'Enter keyword to start searching',
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(AppDimensions.spacing),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              S.of(context)?.searchHistory ?? 'Search History',
              style: AppTextStyles.bodyMedium.copyWith(
                color: context.textSecondary,
              ),
            ),
            TextButton(
              onPressed: () async {
                final s = S.of(context);
                final bloc = context.read<SearchBloc>();
                final revision = bloc.contextRevision;
                final confirmed = await context.showConfirmDialog(
                  title: s?.searchHistory ?? 'Search History',
                  content:
                      s?.searchClearHistoryConfirm ??
                      'Clear all recent searches?',
                  confirmText: s?.searchClearHistory ?? 'Clear',
                  isDanger: true,
                );
                if (!confirmed ||
                    !mounted ||
                    bloc.isClosed ||
                    !identical(bloc, context.read<SearchBloc>()) ||
                    revision != bloc.contextRevision)
                  return;
                bloc.add(const ClearSearchHistory());
              },
              child: Text(S.of(context)?.searchClearHistory ?? 'Clear'),
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.spacingS),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: state.recentSearches.map((query) {
            return _buildHistoryChip(query);
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildHistoryChip(String query) {
    final radius = BorderRadius.circular(AppDimensions.radiusFull);
    return Material(
      color: AppColors.disabledBgOf(context.isDarkMode),
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: () {
          _searchController.text = query;
          _onSearch(query);
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: ChatFilterChip.minChipWidth,
            minHeight: AppDimensions.buttonHeight,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spacingS,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  query,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: context.textPrimary,
                  ),
                ),
                const SizedBox(width: AppDimensions.spacingXS),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 24,
                    minHeight: 24,
                  ),
                  icon: Icon(
                    Icons.close,
                    size: 16,
                    color: context.textSecondary,
                  ),
                  tooltip: S.of(context)?.commonDelete ?? 'Delete',
                  onPressed: () {
                    context.read<SearchBloc>().add(
                      DeleteSearchHistoryItem(query),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchResults(SearchLoaded state) {
    if (state.results.isEmpty) {
      return Center(
        child: N42EmptyState.noSearchResult(
          description:
              S.of(context)?.searchNoResultsForQuery(state.results.query) ??
              'No results found for "${state.results.query}"',
        ),
      );
    }

    return Column(
      children: [
        // 类型选择器
        _buildTypeSelector(state),
        if (state.results.messageFilter != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                S
                        .of(context)
                        ?.ui3MessageFiltersActive(
                          state.results.messageFilter!.activeCount,
                        ) ??
                    'Message filters active: ${state.results.messageFilter!.activeCount}',
                style: TextStyle(fontSize: 12, color: context.textSecondary),
              ),
            ),
          ),

        // 结果列表
        Expanded(child: _buildResultList(state)),
      ],
    );
  }

  Widget _buildTypeSelector(SearchLoaded state) {
    return Container(
      height: AppDimensions.buttonHeight + 8,
      color: context.navBarColor,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.screenPaddingH,
          vertical: 4,
        ),
        children: [
          _buildTypeChip(
            S.of(context)?.searchAllResults ?? 'All',
            SearchResultType.all,
            state.selectedType,
            state.results.totalCount,
          ),
          _buildTypeChip(
            S.of(context)?.commonContacts ?? 'Contacts',
            SearchResultType.contact,
            state.selectedType,
            state.results.contacts.length,
          ),
          _buildTypeChip(
            S.of(context)?.searchGroups ?? 'Groups',
            SearchResultType.group,
            state.selectedType,
            state.results.groups.length,
          ),
          _buildTypeChip(
            S.of(context)?.commonMessages ?? 'Messages',
            SearchResultType.message,
            state.selectedType,
            state.results.messages.length,
          ),
        ],
      ),
    );
  }

  Widget _buildTypeChip(
    String label,
    SearchResultType type,
    SearchResultType selectedType,
    int count,
  ) {
    return Padding(
      padding: const EdgeInsets.only(right: AppDimensions.spacingS),
      child: ChatFilterChip(
        label: count > 0 ? '$label ($count)' : label,
        selected: type == selectedType,
        onSelected: (_) {
          context.read<SearchBloc>().add(ChangeSearchType(type));
        },
      ),
    );
  }

  Widget _buildResultList(SearchLoaded state) {
    final results = state.filteredResults;

    if (results.isEmpty) {
      return Center(
        child: N42EmptyState(
          icon: Icons.search_off,
          title: S.of(context)?.searchNoResults ?? 'No Results',
        ),
      );
    }

    return ListView.builder(
      itemCount: results.length,
      itemBuilder: (context, index) {
        final item = results[index];
        return SearchResultTile(item: item, onTap: () => _onResultTap(item));
      },
    );
  }

  void _onResultTap(SearchResultItem item) {
    switch (item.type) {
      case SearchResultType.contact:
        N42Chat.openUserProfile(item.id, context: context);
        break;
      case SearchResultType.group:
      case SearchResultType.conversation:
        N42Chat.openConversation(item.roomId ?? item.id, context: context);
        break;
      case SearchResultType.message:
        if (item.roomId != null) {
          N42Chat.openConversation(
            item.roomId!,
            context: context,
            targetMessageId: item.id,
          );
        }
        break;
      case SearchResultType.all:
        break;
    }
  }
}
