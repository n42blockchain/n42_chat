import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../domain/entities/space_entity.dart';
import '../../blocs/space/space_bloc.dart';
import '../../blocs/space/space_event.dart';
import '../../blocs/space/space_state.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/community/community_parts.dart';
import 'space_create_page.dart';
import 'space_detail_page.dart';
import 'space_feedback.dart';

/// 社区/Space 列表页面
///
/// 自主加载数据（不依赖外部参数），通过 [SpaceBloc] 管理状态。
/// 展示用户已加入的所有 Space（社区）和可发现的公共 Space。
class SpaceListPage extends StatelessWidget {
  const SpaceListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SpaceBloc>(
      create: (_) => GetIt.I<SpaceBloc>()
        ..add(const LoadJoinedSpaces())
        ..add(const DiscoverPublicSpaces()),
      child: const _SpaceListView(),
    );
  }
}

class _SpaceListView extends StatefulWidget {
  const _SpaceListView();

  @override
  State<_SpaceListView> createState() => _SpaceListViewState();
}

class _SpaceListViewState extends State<_SpaceListView> {
  final _searchController = TextEditingController();
  int _tabIndex = 0;

  /// The detail page reports its own results while it is open.
  bool _detailOpen = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    setState(() => _tabIndex = index);
    if (index == 1) {
      final bloc = context.read<SpaceBloc>();
      if (bloc.state.publicSpaces.isEmpty && !bloc.state.isDiscovering) {
        bloc.add(const DiscoverPublicSpaces());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);

    return BlocListener<SpaceBloc, SpaceState>(
      listenWhen: (prev, curr) =>
          curr.errorMessage != null && prev.errorMessage != curr.errorMessage ||
          curr.operationSuccess != null &&
              prev.operationSuccess != curr.operationSuccess,
      listener: (context, state) {
        if (_detailOpen) return;
        // A failed list has its own full-page state.
        if (state.errorMessage != null &&
            (state.discoverFailed ||
                state.hasError && state.joinedSpaces.isEmpty)) {
          context.read<SpaceBloc>().add(const ClearSpaceError());
          return;
        }
        showSpaceFeedback(context, state);
      },
      child: Scaffold(
        backgroundColor: context.pageBackground,
        appBar: N42AppBar(
          title: l10n?.spacesTitle ?? 'Communities',
          showBackButton: true,
          onBackPressed: () => Navigator.pop(context),
          actions: [
            IconButton(
              icon: Icon(Icons.add, color: AppColors.primaryOf(context)),
              tooltip: l10n?.spacesCreate ?? 'Create Community',
              onPressed: () => _showCreateSpacePage(context),
            ),
          ],
        ),
        body: Column(
          children: [
            CommunityFilterBar(
              labels: [
                l10n?.spacesJoined ?? 'Joined',
                l10n?.spacesDiscover ?? 'Discover',
              ],
              selectedIndex: _tabIndex,
              onSelected: _selectTab,
            ),
            Expanded(
              child: _tabIndex == 0
                  ? _JoinedSpacesTab(
                      onExplore: () => _selectTab(1),
                      onOpen: _openSpace,
                    )
                  : _DiscoverSpacesTab(
                      searchController: _searchController,
                      onOpen: _openSpace,
                      onSearch: (query) {
                        context.read<SpaceBloc>().add(
                          DiscoverPublicSpaces(
                            searchQuery: query.isEmpty ? null : query,
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openSpace(SpaceEntity space) async {
    final bloc = context.read<SpaceBloc>();
    _detailOpen = true;
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: bloc,
          child: SpaceDetailPage(spaceId: space.id),
        ),
      ),
    );
    _detailOpen = false;
    // 返回后刷新列表
    if (mounted) bloc.add(const LoadJoinedSpaces());
  }

  void _showCreateSpacePage(BuildContext context) {
    final bloc = context.read<SpaceBloc>();
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            BlocProvider.value(value: bloc, child: const SpaceCreatePage()),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// 已加入 Space 列表标签
// ──────────────────────────────────────────────────────────────

class _JoinedSpacesTab extends StatelessWidget {
  final VoidCallback onExplore;
  final ValueChanged<SpaceEntity> onOpen;

  const _JoinedSpacesTab({required this.onExplore, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SpaceBloc, SpaceState>(
      buildWhen: (prev, curr) =>
          prev.joinedSpaces != curr.joinedSpaces || prev.status != curr.status,
      builder: (context, state) {
        if (state.joinedSpaces.isEmpty) {
          if (state.isLoading || state.status == SpaceStatus.initial) {
            return const CommunityListSkeleton();
          }
          if (state.hasError) {
            return CommunityErrorState(
              onRetry: () =>
                  context.read<SpaceBloc>().add(const LoadJoinedSpaces()),
            );
          }
          return N42EmptyState(
            icon: Icons.groups_outlined,
            iconSize: 56,
            title: S.of(context)?.spacesNoJoined ?? 'No communities joined yet',
            buttonText: S.of(context)?.spacesExplore ?? 'Explore Communities',
            onButtonPressed: onExplore,
          );
        }

        return RefreshIndicator(
          color: AppColors.primaryOf(context),
          onRefresh: () async {
            context.read<SpaceBloc>().add(const LoadJoinedSpaces());
          },
          child: _SpaceList(spaces: state.joinedSpaces, onOpen: onOpen),
        );
      },
    );
  }
}

// ──────────────────────────────────────────────────────────────
// 发现 Space 列表标签
// ──────────────────────────────────────────────────────────────

class _DiscoverSpacesTab extends StatelessWidget {
  final TextEditingController searchController;
  final ValueChanged<String> onSearch;
  final ValueChanged<SpaceEntity> onOpen;

  const _DiscoverSpacesTab({
    required this.searchController,
    required this.onSearch,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.screenPaddingH,
            0,
            AppDimensions.screenPaddingH,
            AppDimensions.spacingM,
          ),
          child: N42SearchBar(
            controller: searchController,
            hintText: S.of(context)?.spacesSearch ?? 'Search communities...',
            onSubmitted: onSearch,
            // Clearing the field, by button or by keyboard, shows all again.
            onChanged: (query) {
              if (query.isEmpty) onSearch('');
            },
            showCancelButton: false,
          ),
        ),
        Expanded(
          child: BlocBuilder<SpaceBloc, SpaceState>(
            buildWhen: (prev, curr) =>
                prev.publicSpaces != curr.publicSpaces ||
                prev.joinedSpaces != curr.joinedSpaces ||
                prev.isOperating != curr.isOperating ||
                prev.discoverFailed != curr.discoverFailed ||
                prev.isDiscovering != curr.isDiscovering,
            builder: (context, state) {
              if (state.isDiscovering) return const CommunityListSkeleton();
              if (state.discoverFailed) {
                return CommunityErrorState(
                  onRetry: () => onSearch(searchController.text.trim()),
                );
              }
              if (state.publicSpaces.isEmpty) {
                return N42EmptyState(
                  icon: Icons.explore_outlined,
                  iconSize: 56,
                  title:
                      S.of(context)?.spacesNoPublic ??
                      'No public communities found',
                );
              }
              final joined = {for (final space in state.joinedSpaces) space.id};
              return _SpaceList(
                spaces: state.publicSpaces,
                onOpen: onOpen,
                trailing: (space) => space.isJoined || joined.contains(space.id)
                    ? CommunityTag(S.of(context)?.spacesJoined ?? 'Joined')
                    : N42Button.primary(
                        text: S.of(context)?.spacesJoin ?? 'Join',
                        expanded: false,
                        onPressed: state.isOperating
                            ? null
                            : () => context.read<SpaceBloc>().add(
                                JoinSpace(space.id),
                              ),
                      ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// One card of communities; [trailing] replaces the chevron.
class _SpaceList extends StatelessWidget {
  const _SpaceList({required this.spaces, required this.onOpen, this.trailing});

  final List<SpaceEntity> spaces;
  final ValueChanged<SpaceEntity> onOpen;
  final Widget Function(SpaceEntity space)? trailing;

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        CommunitySliverCard(
          itemCount: spaces.length,
          dividerIndent: 76,
          itemBuilder: (context, index) {
            final space = spaces[index];
            final counts = [
              l10n?.spacesMembersCount(space.memberCount) ??
                  '${space.memberCount} members',
              l10n?.spacesChannelsCount(space.channelCount) ??
                  '${space.channelCount} channels',
            ].join(' · ');
            return CommunityRow(
              leading: N42Avatar(
                imageUrl: space.avatarUrl,
                name: space.name,
                size: AppDimensions.avatarSizeConversation,
                borderRadius: AppDimensions.radiusL,
              ),
              title: space.name,
              subtitle: [
                if (space.description?.isNotEmpty ?? false) space.description!,
                counts,
              ].join('\n'),
              subtitleMaxLines: 3,
              trailing: trailing?.call(space),
              showChevron: trailing == null,
              onTap: () => onOpen(space),
            );
          },
        ),
        const SliverToBoxAdapter(
          child: SizedBox(height: AppDimensions.spacingXL),
        ),
      ],
    );
  }
}
