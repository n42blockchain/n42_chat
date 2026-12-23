import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../../domain/entities/space_entity.dart';
import '../../blocs/space/space_bloc.dart';
import '../../blocs/space/space_event.dart';
import '../../blocs/space/space_state.dart';
import '../../widgets/common/common_widgets.dart';
import 'space_create_page.dart';
import 'space_detail_page.dart';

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
        if (state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage!),
              backgroundColor: AppColors.errorFill,
            ),
          );
          context.read<SpaceBloc>().add(const ClearSpaceError());
        }
        if (state.operationSuccess != null) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(state.operationSuccess!)));
          context.read<SpaceBloc>().add(const ClearSpaceError());
        }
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
            DecoratedBox(
              decoration: BoxDecoration(
                color: context.pageBackground,
                border: Border(
                  bottom: BorderSide(
                    color: context.dividerThin,
                    width: AppDimensions.dividerThickness,
                  ),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.screenPaddingH,
                  vertical: AppDimensions.spacingS,
                ),
                child: Row(
                  children: [
                    ChatFilterChip(
                      label: l10n?.spacesJoined ?? 'Joined',
                      selected: _tabIndex == 0,
                      onSelected: (_) => _selectTab(0),
                    ),
                    const SizedBox(width: AppDimensions.spacingS),
                    ChatFilterChip(
                      label: l10n?.spacesDiscover ?? 'Discover',
                      selected: _tabIndex == 1,
                      onSelected: (_) => _selectTab(1),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: _tabIndex == 0
                  ? _JoinedSpacesTab(onExplore: () => _selectTab(1))
                  : _DiscoverSpacesTab(
                      searchController: _searchController,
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

  const _JoinedSpacesTab({required this.onExplore});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SpaceBloc, SpaceState>(
      buildWhen: (prev, curr) =>
          prev.joinedSpaces != curr.joinedSpaces || prev.status != curr.status,
      builder: (context, state) {
        if (state.isLoading) {
          return const N42Loading();
        }

        if (state.joinedSpaces.isEmpty) {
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
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.screenPaddingH,
              AppDimensions.spacingS,
              AppDimensions.screenPaddingH,
              AppDimensions.spacingL,
            ),
            itemCount: state.joinedSpaces.length,
            itemBuilder: (context, index) => _SpaceListItem(
              space: state.joinedSpaces[index],
              showJoinButton: false,
            ),
          ),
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

  const _DiscoverSpacesTab({
    required this.searchController,
    required this.onSearch,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SpaceBloc, SpaceState>(
      buildWhen: (prev, curr) =>
          prev.publicSpaces != curr.publicSpaces ||
          prev.isDiscovering != curr.isDiscovering,
      builder: (context, state) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.screenPaddingH,
                vertical: AppDimensions.spacingS,
              ),
              child: N42SearchBar(
                controller: searchController,
                hintText:
                    S.of(context)?.spacesSearch ?? 'Search communities...',
                onSubmitted: onSearch,
                onClear: () => onSearch(''),
                showCancelButton: false,
              ),
            ),
            Expanded(
              child: state.isDiscovering
                  ? const N42Loading()
                  : state.publicSpaces.isEmpty
                  ? N42EmptyState(
                      icon: Icons.explore_outlined,
                      iconSize: 56,
                      title:
                          S.of(context)?.spacesNoPublic ??
                          'No public communities found',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        AppDimensions.screenPaddingH,
                        AppDimensions.spacingXS,
                        AppDimensions.screenPaddingH,
                        AppDimensions.spacingL,
                      ),
                      itemCount: state.publicSpaces.length,
                      itemBuilder: (context, index) => _SpaceListItem(
                        space: state.publicSpaces[index],
                        showJoinButton: true,
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Space 列表项
// ──────────────────────────────────────────────────────────────

class _SpaceListItem extends StatelessWidget {
  final SpaceEntity space;
  final bool showJoinButton;

  const _SpaceListItem({required this.space, required this.showJoinButton});

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    final accessToken = MatrixClientManager.instance.client?.accessToken;
    final headers = <String, String>{};
    if (accessToken != null) {
      headers['Authorization'] = 'Bearer $accessToken';
    }
    final radius = BorderRadius.circular(AppDimensions.cardRadius);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.spacingS),
      child: DecoratedBox(
        decoration: chatCardDecoration(context),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: () {
              final bloc = context.read<SpaceBloc>();
              Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => BlocProvider.value(
                    value: bloc,
                    child: SpaceDetailPage(spaceId: space.id),
                  ),
                ),
              ).then((_) {
                // 返回后刷新列表
                if (context.mounted) {
                  context.read<SpaceBloc>().add(const LoadJoinedSpaces());
                }
              });
            },
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.spacingM),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColorPalettes.getAvatarColor(space.name),
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusL,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: space.avatarUrl != null
                        ? CachedNetworkImage(
                            imageUrl: space.avatarUrl!,
                            fit: BoxFit.cover,
                            httpHeaders: headers,
                            errorWidget: (_, _, _) => _buildInitialIcon(),
                          )
                        : _buildInitialIcon(),
                  ),
                  const SizedBox(width: AppDimensions.spacingM),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          space.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                            color: context.textPrimary,
                          ),
                        ),
                        if (space.description != null) ...[
                          const SizedBox(height: AppDimensions.spacingXS),
                          Text(
                            space.description!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: context.textSecondary,
                            ),
                          ),
                        ],
                        const SizedBox(height: AppDimensions.spacingXS),
                        Row(
                          children: [
                            Icon(
                              Icons.people_outline,
                              size: 14,
                              color: context.textSupporting,
                            ),
                            const SizedBox(width: AppDimensions.spacingXS),
                            Text(
                              '${space.memberCount}',
                              style: AppTextStyles.caption.copyWith(
                                color: context.textSupporting,
                              ),
                            ),
                            const SizedBox(width: AppDimensions.spacingM),
                            Icon(
                              Icons.tag,
                              size: 14,
                              color: context.textSupporting,
                            ),
                            const SizedBox(width: AppDimensions.spacingXS),
                            Text(
                              l10n?.spacesChannelsCount(space.channelCount) ??
                                  '${space.channelCount} channels',
                              style: AppTextStyles.caption.copyWith(
                                color: context.textSupporting,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppDimensions.spacingS),
                  if (showJoinButton && !space.isJoined)
                    BlocBuilder<SpaceBloc, SpaceState>(
                      buildWhen: (p, c) => p.isOperating != c.isOperating,
                      builder: (context, state) => N42Button.primary(
                        text: l10n?.spacesJoin ?? 'Join',
                        onPressed: state.isOperating
                            ? null
                            : () => context.read<SpaceBloc>().add(
                                JoinSpace(space.id),
                              ),
                        expanded: false,
                      ),
                    )
                  else
                    Icon(AppIcons.chevron, color: context.textSecondary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInitialIcon() {
    return Center(
      child: Text(
        space.name.isNotEmpty ? space.name[0].toUpperCase() : '?',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
