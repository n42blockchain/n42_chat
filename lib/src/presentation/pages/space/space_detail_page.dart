import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../../domain/entities/conversation_entity.dart';
import '../../../domain/entities/group_entity.dart' show GroupMember, GroupRole;
import '../../../domain/entities/space_entity.dart';
import '../../../domain/repositories/space_repository.dart';
import '../../blocs/chat/chat_bloc.dart';
import '../../blocs/contact/contact_bloc.dart';
import '../../blocs/contact/contact_event.dart';
import '../../blocs/governance/governance_bloc.dart';
import '../../blocs/space/space_bloc.dart';
import '../../blocs/space/space_event.dart';
import '../../blocs/space/space_state.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/me_style_widgets.dart';
import '../../widgets/community/community_parts.dart';
import '../chat/chat_page.dart';
import '../governance/proposals_list_page.dart';
import 'space_feedback.dart';
import '../../../core/theme/app_dimensions.dart';

enum _PendingSpaceNavigationAction { leave, delete }

/// 社区详情页面
///
/// 通过 [spaceId] 从 [SpaceBloc] 加载 Space 详情，
/// 支持频道管理、成员管理和 Space 设置（管理员）。
class SpaceDetailPage extends StatefulWidget {
  /// Space 的 Matrix 房间 ID
  final String spaceId;

  const SpaceDetailPage({super.key, required this.spaceId});

  @override
  State<SpaceDetailPage> createState() => _SpaceDetailPageState();
}

class _SpaceDetailPageState extends State<SpaceDetailPage> {
  _PendingSpaceNavigationAction? _pendingNavigationAction;

  /// Last content of this page. The bloc is shared with the sub-communities
  /// opened from here, so its current Space may belong to one of them.
  SpaceEntity? _space;
  List<GroupMember> _members = const [];
  bool _childOpen = false;

  @override
  void initState() {
    super.initState();
    // 进入页面时加载详情（含子频道层级）
    _load();
  }

  void _load() {
    context.read<SpaceBloc>()
      ..add(LoadSpaceDetail(widget.spaceId))
      ..add(LoadSpaceMembers(widget.spaceId));
  }

  Future<void> _openSubSpace(SpaceChild child) async {
    final bloc = context.read<SpaceBloc>();
    _childOpen = true;
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: bloc,
          child: SpaceDetailPage(spaceId: child.roomId),
        ),
      ),
    );
    _childOpen = false;
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SpaceBloc, SpaceState>(
      listenWhen: (prev, curr) =>
          curr.errorMessage != null && prev.errorMessage != curr.errorMessage ||
          curr.operationSuccess != null &&
              prev.operationSuccess != curr.operationSuccess,
      listener: (context, state) {
        if (_childOpen) return;
        if (state.errorMessage != null) {
          _pendingNavigationAction = null;
          // A failed first load has its own full-page state.
          if (state.detailFailed && _space == null) {
            context.read<SpaceBloc>().add(const ClearSpaceError());
            return;
          }
        }
        showSpaceFeedback(context, state);
        if (state.operationSuccess != null &&
            _pendingNavigationAction != null) {
          _pendingNavigationAction = null;
          Navigator.of(context).maybePop();
        }
      },
      buildWhen: (_, _) => !_childOpen,
      builder: (context, state) {
        final isMine = state.detailSpaceId == widget.spaceId;
        if (isMine && state.currentSpace?.id == widget.spaceId) {
          _space = state.currentSpace;
          _members = state.currentMembers;
        }

        final space = _space;
        if (space == null) {
          return Scaffold(
            backgroundColor: context.pageBackground,
            appBar: const N42AppBar(),
            body: !isMine || state.isLoadingDetail
                ? const CommunityListSkeleton()
                : state.detailFailed
                ? CommunityErrorState(onRetry: _load)
                : N42EmptyState(
                    icon: Icons.groups_outlined,
                    iconSize: 56,
                    title:
                        S.of(context)?.spacesNotFound ?? 'Community not found',
                  ),
          );
        }

        return _SpaceDetailScaffold(
          space: space,
          // Joining updates the joined list, not the loaded detail.
          isJoined:
              space.isJoined || state.joinedSpaces.any((s) => s.id == space.id),
          members: _members,
          isOperating: state.isOperating,
          isLoadingMembers: state.isLoadingMembers && _members.isEmpty,
          onOpenSubSpace: _openSubSpace,
          onLeaveConfirmed: _handleLeaveConfirmed,
          onDeleteConfirmed: _handleDeleteConfirmed,
        );
      },
    );
  }

  void _handleLeaveConfirmed() {
    _pendingNavigationAction = _PendingSpaceNavigationAction.leave;
    context.read<SpaceBloc>().add(LeaveSpace(widget.spaceId));
  }

  void _handleDeleteConfirmed() {
    _pendingNavigationAction = _PendingSpaceNavigationAction.delete;
    context.read<SpaceBloc>().add(DeleteSpace(widget.spaceId));
  }
}

// ──────────────────────────────────────────────────────────────
// 详情页主体（已有数据时渲染）
// ──────────────────────────────────────────────────────────────

class _SpaceDetailScaffold extends StatelessWidget {
  final SpaceEntity space;
  final bool isJoined;
  final List<GroupMember> members;
  final bool isOperating;
  final bool isLoadingMembers;
  final ValueChanged<SpaceChild> onOpenSubSpace;
  final VoidCallback onLeaveConfirmed;
  final VoidCallback onDeleteConfirmed;

  const _SpaceDetailScaffold({
    required this.space,
    required this.isJoined,
    required this.members,
    required this.isOperating,
    required this.isLoadingMembers,
    required this.onOpenSubSpace,
    required this.onLeaveConfirmed,
    required this.onDeleteConfirmed,
  });

  bool get _isAdmin {
    final myId = MatrixClientManager.instance.client?.userID;
    if (myId == null) return false;
    return members.any(
      (m) =>
          m.userId == myId &&
          (m.role == GroupRole.admin || m.role == GroupRole.owner),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    final isAdmin = _isAdmin;

    final channels =
        space.children.where((c) => c.type == SpaceChildType.channel).toList()
          ..sort((a, b) => a.order.compareTo(b.order));

    final subSpaces =
        space.children.where((c) => c.type == SpaceChildType.subSpace).toList()
          ..sort((a, b) => a.order.compareTo(b.order));

    return Scaffold(
      backgroundColor: context.pageBackground,
      body: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              slivers: [
                _buildAppBar(context, isAdmin),
                SliverToBoxAdapter(child: _buildIdentity(context)),

                // 子 Space 区域
                if (subSpaces.isNotEmpty) ...[
                  _buildSectionHeader(
                    context,
                    title: l10n?.spacesSubSpaces ?? 'Sub-Communities',
                    count: subSpaces.length,
                  ),
                  CommunitySliverCard(
                    itemCount: subSpaces.length,
                    itemBuilder: (context, index) => CommunityRow(
                      leading: meIconBox(context, Icons.folder_outlined),
                      title: subSpaces[index].name,
                      subtitle: subSpaces[index].description,
                      showChevron: true,
                      onTap: () => onOpenSubSpace(subSpaces[index]),
                    ),
                  ),
                ],

                // 频道区域（含管理员「新建频道」按钮）
                _buildSectionHeader(
                  context,
                  title: l10n?.spacesChannels ?? 'Channels',
                  count: channels.length,
                  trailing: isAdmin
                      ? IconButton(
                          icon: Icon(
                            Icons.add,
                            color: AppColors.primaryOf(context),
                          ),
                          onPressed: () => _showCreateChannelDialog(context),
                          tooltip: l10n?.spacesCreateChannel ?? 'Add Channel',
                        )
                      : null,
                ),
                if (channels.isEmpty)
                  SliverToBoxAdapter(
                    child: _card(
                      context,
                      Text(
                        l10n?.spacesNoChannels ?? 'No channels yet',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: context.textSecondary,
                        ),
                      ),
                    ),
                  )
                else
                  CommunitySliverCard(
                    itemCount: channels.length,
                    itemBuilder: (context, index) =>
                        _buildChannelItem(context, channels[index], isAdmin),
                  ),

                // 成员区域
                _buildSectionHeader(
                  context,
                  title: l10n?.spacesMembers ?? 'Members',
                  count: space.memberCount,
                ),
                SliverToBoxAdapter(
                  child: _card(context, _buildMembersPreview(context)),
                ),
                const SliverToBoxAdapter(
                  child: SizedBox(height: AppDimensions.spacingXL),
                ),
              ],
            ),
          ),
          if (!isJoined)
            CommunityBottomBar(
              child: N42Button.primary(
                text: l10n?.spacesJoin ?? 'Join Community',
                size: N42ButtonSize.large,
                isLoading: isOperating,
                onPressed: () =>
                    context.read<SpaceBloc>().add(JoinSpace(space.id)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, Widget child) => Container(
    width: double.infinity,
    margin: const EdgeInsets.symmetric(horizontal: AppDimensions.spacing),
    padding: const EdgeInsets.all(AppDimensions.spacing),
    decoration: chatCardDecoration(context),
    child: child,
  );

  Widget _buildIdentity(BuildContext context) {
    final l10n = S.of(context);
    final isPublic = space.type == SpaceType.public;
    final note = AppTextStyles.bodySmall.copyWith(color: context.textSecondary);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.spacing,
        AppDimensions.spacingS,
        AppDimensions.spacing,
        AppDimensions.spacingS,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              N42Avatar(
                imageUrl: space.avatarUrl,
                name: space.name,
                size: 72,
                borderRadius: AppDimensions.cardRadius,
              ),
              const SizedBox(width: AppDimensions.spacing),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      space.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.headlineLarge.copyWith(
                        color: context.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spacingXS),
                    Row(
                      children: [
                        Icon(
                          isPublic ? Icons.public : Icons.lock_outline,
                          size: AppDimensions.iconSizeXSmall,
                          color: context.textSecondary,
                        ),
                        const SizedBox(width: AppDimensions.spacingXS),
                        Flexible(
                          child: Text(
                            [
                              isPublic
                                  ? l10n?.spacesPublic ?? 'Public'
                                  : l10n?.spacesPrivate ?? 'Private',
                              l10n?.spacesMembersCount(space.memberCount) ??
                                  '${space.memberCount} members',
                            ].join(' · '),
                            style: note,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (space.description?.isNotEmpty ?? false) ...[
            const SizedBox(height: AppDimensions.spacing),
            Text(
              space.description!,
              maxLines: 6,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodyMedium.copyWith(
                color: context.textSecondary,
              ),
            ),
          ],
          if (space.topics.isNotEmpty) ...[
            const SizedBox(height: AppDimensions.spacingM),
            Wrap(
              spacing: AppDimensions.spacingS,
              runSpacing: AppDimensions.spacingS,
              children: [for (final topic in space.topics) CommunityTag(topic)],
            ),
          ],
          const SizedBox(height: AppDimensions.spacing),
          Row(
            children: [
              Expanded(
                child: N42Button.secondary(
                  text: l10n?.commonShare ?? 'Share',
                  icon: Icons.share_outlined,
                  onPressed: () => _showSpaceLinkActions(context),
                ),
              ),
              if (isJoined) ...[
                const SizedBox(width: AppDimensions.spacingM),
                Expanded(
                  child: N42Button(
                    type: N42ButtonType.text,
                    text: l10n?.spacesLeave ?? 'Leave Community',
                    icon: Icons.exit_to_app,
                    foregroundColor: AppColors.errorTextOf(context),
                    isLoading: isOperating,
                    onPressed: () => _confirmLeave(context),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar(BuildContext context, bool isAdmin) {
    return SliverAppBar(
      pinned: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: context.navBarColor,
      foregroundColor: context.textPrimary,
      actions: [
        // 治理提案入口：GovernanceBloc/三页面/数据层此前全部就位，但全仓
        // 零导航入口（附录 C 误标 ✅，2026-08-15 复核发现）——在此接线。
        // 必须与 DI 注册成对判断：GovernanceBloc 仅在宿主开
        // enableGovernance 时注册，八测真机证实无条件显示图标会在点击时
        // 抛 GetIt not registered。未启用时隐藏图标而非崩溃。
        if (getIt.isRegistered<GovernanceBloc>())
          IconButton(
            // 与 ProposalsListPage 的 AppBar 同款硬编码（governance 尚无 l10n key）
            tooltip: S.of(context)?.a11yGovernance ?? 'Governance',
            icon: Icon(
              Icons.how_to_vote_outlined,
              color: AppColors.primaryOf(context),
            ),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => BlocProvider(
                  create: (_) => getIt<GovernanceBloc>(),
                  child: ProposalsListPage(spaceId: space.id),
                ),
              ),
            ),
          ),
        if (isAdmin)
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, color: AppColors.primaryOf(context)),
            onSelected: (action) => _handleAdminAction(context, action),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'edit_name',
                child: Text(S.of(context)?.spacesEditName ?? 'Edit Name'),
              ),
              PopupMenuItem(
                value: 'edit_desc',
                child: Text(
                  S.of(context)?.spacesEditDescription ?? 'Edit Description',
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'delete',
                child: Text(
                  S.of(context)?.spacesDelete ?? 'Delete Community',
                  style: TextStyle(color: AppColors.errorTextOf(context)),
                ),
              ),
            ],
          ),
      ],
    );
  }

  Future<void> _showSpaceLinkActions(BuildContext context) async {
    await showResolvedShareableLinkActions(
      context,
      resolveLink: () => getIt<ISpaceRepository>().getSpaceInviteLink(space.id),
      presentation: ShareableLinkPresentation(
        entityName: space.name,
        linkLabel: S.of(context)?.ui3CommunityLink ?? 'Community Link',
        qrCodeTitle: S.of(context)?.ui3CommunityQrCode ?? 'Community QR Code',
        qrCodeSubtitle:
            S.of(context)?.ui3CommunityQrSubtitle ??
            'Scan to join this community and browse its channels',
        errorPrefix:
            S.of(context)?.ui3CommunityLinkLoadFailed ??
            'Failed to load community link',
        copySuccessMessage:
            S.of(context)?.ui3CommunityLinkCopied ?? 'Community link copied',
        icon: Icons.hub_outlined,
      ),
    );
  }

  Widget _buildMembersPreview(BuildContext context) {
    if (isLoadingMembers) {
      return const N42Loading(size: AppDimensions.iconSize);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (members.isEmpty)
          Text(
            S.of(context)?.spacesMembersCount(space.memberCount) ??
                '${space.memberCount} members',
            style: AppTextStyles.bodyMedium.copyWith(
              color: context.textSecondary,
            ),
          )
        else
          Wrap(
            spacing: AppDimensions.spacingS,
            runSpacing: AppDimensions.spacingS,
            children: [
              for (final member in members.take(6))
                Tooltip(
                  message: _memberName(member),
                  child: N42Avatar(
                    imageUrl: member.avatarUrl,
                    name: _memberName(member),
                    size: AppDimensions.avatarSizeChat,
                  ),
                ),
            ],
          ),
        // Admins manage members from the full list, however short it is.
        if (members.length > 6 || (_isAdmin && members.isNotEmpty))
          N42Button.text(
            text:
                S.of(context)?.spacesViewAllMembers(members.length) ??
                'View all ${members.length} members',
            onPressed: () => _showAllMembers(context),
          ),
      ],
    );
  }

  Widget _buildSectionHeader(
    BuildContext context, {
    required String title,
    required int count,
    Widget? trailing,
  }) {
    return SliverToBoxAdapter(
      child: CommunitySectionTitle(
        title,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '($count)',
              style: AppTextStyles.bodySmall.copyWith(
                color: context.textSecondary,
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }

  Widget _buildChannelItem(
    BuildContext context,
    SpaceChild child,
    bool isAdmin,
  ) {
    return CommunityRow(
      leading: meIconBox(context, Icons.tag),
      title: child.name,
      subtitle: child.description,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (child.isSuggested)
            CommunityTag(
              S.of(context)?.spacesSuggested ?? 'Suggested',
              emphasized: true,
            ),
          if (isAdmin)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              color: AppColors.errorTextOf(context),
              tooltip: S.of(context)?.spacesDeleteChannel ?? 'Delete Channel',
              onPressed: () => _confirmDeleteChannel(context, child),
            ),
        ],
      ),
      showChevron: true,
      onTap: () => _navigateToChannelChat(context, child),
    );
  }

  // ──────────────────────────────────────────────
  // 对话框 / 操作方法
  // ──────────────────────────────────────────────

  void _showCreateChannelDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final topicCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
        ),
        title: Text(S.of(context)?.spacesCreateChannel ?? 'Create Channel'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(
                labelText: S.of(context)?.spacesChannelName ?? 'Channel Name',
                border: InputBorder.none,
              ),
            ),
            const SizedBox(height: AppDimensions.spacingS),
            TextField(
              controller: topicCtrl,
              decoration: InputDecoration(
                labelText:
                    S.of(context)?.spacesChannelTopic ?? 'Topic (optional)',
                border: InputBorder.none,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryFillOf(ctx),
            ),
            onPressed: () {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              context.read<SpaceBloc>().add(
                CreateChannel(
                  spaceId: space.id,
                  name: name,
                  topic: topicCtrl.text.trim().isEmpty
                      ? null
                      : topicCtrl.text.trim(),
                ),
              );
              Navigator.pop(ctx);
            },
            child: Text(S.of(context)?.spacesCreate ?? 'Create'),
          ),
        ],
      ),
    ).whenComplete(() {
      nameCtrl.dispose();
      topicCtrl.dispose();
    });
  }

  void _confirmDeleteChannel(BuildContext context, SpaceChild child) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
        ),
        title: Text(S.of(context)?.spacesDeleteChannel ?? 'Delete Channel'),
        content: Text(
          S.of(context)?.spacesDeleteChannelConfirm(child.name) ??
              'Are you sure you want to delete "#${child.name}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.errorFill),
            onPressed: () {
              context.read<SpaceBloc>().add(
                DeleteChannel(space.id, child.roomId),
              );
              Navigator.pop(ctx);
            },
            child: Text(S.of(context)?.commonDelete ?? 'Delete'),
          ),
        ],
      ),
    );
  }

  void _confirmLeave(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
        ),
        title: Text(S.of(context)?.spacesLeave ?? 'Leave Community'),
        content: Text(
          S.of(context)?.spacesLeaveConfirm(space.name) ??
              'Are you sure you want to leave "${space.name}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.errorFill),
            onPressed: () {
              Navigator.pop(ctx);
              onLeaveConfirmed();
            },
            child: Text(S.of(context)?.spacesLeave ?? 'Leave'),
          ),
        ],
      ),
    );
  }

  void _handleAdminAction(BuildContext context, String action) {
    switch (action) {
      case 'edit_name':
        _showEditTextDialog(
          context,
          title: S.of(context)?.spacesEditName ?? 'Edit Name',
          initialValue: space.name,
          onConfirm: (value) =>
              context.read<SpaceBloc>().add(UpdateSpaceName(space.id, value)),
        );
      case 'edit_desc':
        _showEditTextDialog(
          context,
          title: S.of(context)?.spacesEditDescription ?? 'Edit Description',
          initialValue: space.description ?? '',
          multiline: true,
          onConfirm: (value) => context.read<SpaceBloc>().add(
            UpdateSpaceDescription(space.id, value),
          ),
        );
      case 'delete':
        _confirmDelete(context);
    }
  }

  void _showEditTextDialog(
    BuildContext context, {
    required String title,
    required String initialValue,
    bool multiline = false,
    required void Function(String) onConfirm,
  }) {
    final ctrl = TextEditingController(text: initialValue);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
        ),
        title: Text(title),
        content: TextField(
          controller: ctrl,
          maxLines: multiline ? 4 : 1,
          decoration: const InputDecoration(border: InputBorder.none),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryFillOf(ctx),
            ),
            onPressed: () {
              final value = ctrl.text.trim();
              if (value.isEmpty) return;
              onConfirm(value);
              Navigator.pop(ctx);
            },
            child: Text(S.of(context)?.commonSave ?? 'Save'),
          ),
        ],
      ),
    ).whenComplete(ctrl.dispose);
  }

  void _confirmDelete(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
        ),
        title: Text(S.of(context)?.spacesDelete ?? 'Delete Community'),
        content: Text(
          S.of(context)?.spacesDeleteConfirm(space.name) ??
              'This will permanently delete "${space.name}" and all its channels. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.errorFill),
            onPressed: () {
              Navigator.pop(ctx);
              onDeleteConfirmed();
            },
            child: Text(S.of(context)?.commonDelete ?? 'Delete'),
          ),
        ],
      ),
    );
  }

  void _showAllMembers(BuildContext context) {
    // 展示成员列表底部弹出
    final bloc = context.read<SpaceBloc>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        expand: false,
        // The sheet is its own route, above this page's provider.
        builder: (ctx, scrollCtrl) => BlocProvider.value(
          value: bloc,
          child: _MembersBottomSheet(
            members: members,
            spaceId: space.id,
            isAdmin: _isAdmin,
            scrollController: scrollCtrl,
          ),
        ),
      ),
    );
  }

  /// 进入频道聊天室
  void _navigateToChannelChat(BuildContext context, SpaceChild channel) {
    final conversation = ConversationEntity(
      id: channel.roomId,
      name: channel.name,
      avatarUrl: channel.avatarUrl,
      type: ConversationType.group,
      memberCount: channel.memberCount,
      topic: channel.description,
    );
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => getIt<ChatBloc>()),
            BlocProvider(
              create: (_) => getIt<ContactBloc>()..add(const LoadContacts()),
            ),
          ],
          child: ChatPage(
            conversation: conversation,
            onBack: () => Navigator.of(context).pop(),
          ),
        ),
      ),
    );
  }
}

String _memberName(GroupMember member) =>
    member.displayName.isNotEmpty ? member.displayName : member.userId;

// ──────────────────────────────────────────────────────────────
// 成员列表底部弹窗
// ──────────────────────────────────────────────────────────────

class _MembersBottomSheet extends StatelessWidget {
  final List<GroupMember> members;
  final String spaceId;
  final bool isAdmin;
  final ScrollController scrollController;

  const _MembersBottomSheet({
    required this.members,
    required this.spaceId,
    required this.isAdmin,
    required this.scrollController,
  });

  GroupMember? get _currentUser {
    final myId = MatrixClientManager.instance.client?.userID;
    if (myId == null) return null;
    for (final member in members) {
      if (member.userId == myId) {
        return member;
      }
    }
    return null;
  }

  bool _canManageMember(GroupMember member) {
    final currentUser = _currentUser;
    final myId = currentUser?.userId;
    if (!isAdmin ||
        currentUser == null ||
        member.userId == myId ||
        member.isOwner) {
      return false;
    }

    if (currentUser.isOwner) {
      return true;
    }

    return !member.isAdmin;
  }

  bool _canPromoteToAdmin(GroupMember member) {
    final currentUser = _currentUser;
    return currentUser?.isOwner == true &&
        member.role == GroupRole.member &&
        member.userId != currentUser?.userId;
  }

  bool _canDemoteAdmin(GroupMember member) {
    final currentUser = _currentUser;
    return currentUser?.isOwner == true &&
        member.role == GroupRole.admin &&
        member.userId != currentUser?.userId;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppDimensions.dialogRadius),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.symmetric(
              vertical: AppDimensions.spacingM,
            ),
            decoration: BoxDecoration(
              color: context.dividerThin,
              borderRadius: BorderRadius.circular(AppDimensions.radiusXS),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spacing,
              vertical: AppDimensions.spacingXS,
            ),
            child: Row(
              children: [
                Text(
                  S.of(context)?.spacesMembers ?? 'Members',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.headlineMedium.copyWith(
                    color: context.textPrimary,
                  ),
                ),
                const SizedBox(width: AppDimensions.spacingS),
                Text(
                  '(${members.length})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(height: 1.3, color: context.textSecondary),
                ),
                const Spacer(),
                if (isAdmin)
                  IconButton(
                    icon: const Icon(Icons.person_add_outlined),
                    tooltip:
                        S.of(context)?.spacesInviteMember ?? 'Invite Member',
                    onPressed: () => _showInviteDialog(context),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: scrollController,
              itemCount: members.length,
              itemBuilder: (ctx, i) {
                final m = members[i];
                final canAct =
                    _canManageMember(m) ||
                    _canPromoteToAdmin(m) ||
                    _canDemoteAdmin(m);
                void showActions() => _showMemberActions(ctx, m);
                return CommunityRow(
                  leading: N42Avatar(
                    imageUrl: m.avatarUrl,
                    name: _memberName(m),
                    size: AppDimensions.avatarSizeChat,
                  ),
                  title: _memberName(m),
                  subtitle: m.userId,
                  subtitleMaxLines: 2,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (m.role == GroupRole.owner)
                        CommunityTag(
                          S.of(context)?.groupOwner ?? 'Owner',
                          emphasized: true,
                        )
                      else if (m.role == GroupRole.admin)
                        CommunityTag(S.of(context)?.groupAdmin ?? 'Admin'),
                      if (canAct)
                        IconButton(
                          icon: Icon(
                            Icons.more_horiz,
                            color: context.textSecondary,
                          ),
                          tooltip: S.of(context)?.commonMore ?? 'More',
                          onPressed: showActions,
                        ),
                    ],
                  ),
                  onLongPress: canAct ? showActions : null,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // [context] stays the member list's own, which has the SpaceBloc.
  void _showMemberActions(BuildContext context, GroupMember member) {
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 设为/撤销管理员
            if (_canPromoteToAdmin(member))
              ListTile(
                leading: const Icon(Icons.star_outline, color: AppColors.info),
                title: Text(
                  S.of(context)?.spacesPromoteAdmin ?? 'Promote to Admin',
                ),
                onTap: () {
                  context.read<SpaceBloc>().add(
                    SetMemberPowerLevel(spaceId, member.userId, 50),
                  );
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
              )
            else if (_canDemoteAdmin(member))
              ListTile(
                leading: const Icon(Icons.star, color: AppColors.warning),
                title: Text(S.of(context)?.spacesDemoteAdmin ?? 'Remove Admin'),
                onTap: () {
                  context.read<SpaceBloc>().add(
                    SetMemberPowerLevel(spaceId, member.userId, 0),
                  );
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
              ),
            // 踢出
            if (_canManageMember(member))
              ListTile(
                leading: const Icon(
                  Icons.person_remove_outlined,
                  color: AppColors.warning,
                ),
                title: Text(
                  S
                          .of(context)
                          ?.spacesKickMemberTitle(
                            member.displayName.isNotEmpty
                                ? member.displayName
                                : member.userId,
                          ) ??
                      'Kick ${member.displayName.isNotEmpty ? member.displayName : member.userId}',
                ),
                onTap: () async {
                  final confirmed = await context.showConfirmDialog(
                    title:
                        S
                            .of(context)
                            ?.spacesKickMemberTitle(_memberName(member)) ??
                        'Kick ${_memberName(member)}',
                    content:
                        S
                            .of(context)
                            ?.ui3KickMemberConfirm(_memberName(member)) ??
                        '${_memberName(member)} will be removed from this '
                            'community.',
                    isDanger: true,
                  );
                  if (!confirmed || !context.mounted) return;
                  context.read<SpaceBloc>().add(
                    KickMember(spaceId, member.userId),
                  );
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
              ),
            // 封禁
            if (_canManageMember(member))
              ListTile(
                leading: const Icon(Icons.block, color: AppColors.error),
                title: Text(
                  S
                          .of(context)
                          ?.spacesBanMemberTitle(
                            member.displayName.isNotEmpty
                                ? member.displayName
                                : member.userId,
                          ) ??
                      'Ban ${member.displayName.isNotEmpty ? member.displayName : member.userId}',
                ),
                onTap: () async {
                  final confirmed = await context.showConfirmDialog(
                    title:
                        S
                            .of(context)
                            ?.spacesBanMemberTitle(_memberName(member)) ??
                        'Ban ${_memberName(member)}',
                    content:
                        S
                            .of(context)
                            ?.ui3BanMemberConfirm(_memberName(member)) ??
                        '${_memberName(member)} will be removed and cannot '
                            'rejoin.',
                    isDanger: true,
                  );
                  if (!confirmed || !context.mounted) return;
                  context.read<SpaceBloc>().add(
                    BanMember(spaceId, member.userId),
                  );
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showInviteDialog(BuildContext context) {
    final ctrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
        ),
        title: Text(S.of(context)?.spacesInviteMember ?? 'Invite Member'),
        content: TextField(
          controller: ctrl,
          decoration: InputDecoration(
            labelText:
                S.of(context)?.spacesInviteMemberUserId ??
                'User ID (e.g. @user:server.com)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryFillOf(ctx),
            ),
            onPressed: () {
              final userId = ctrl.text.trim();
              if (userId.isEmpty) return;
              context.read<SpaceBloc>().add(InviteMember(spaceId, userId));
              Navigator.pop(ctx);
            },
            child: Text(S.of(context)?.spacesInviteMember ?? 'Invite'),
          ),
        ],
      ),
    ).whenComplete(ctrl.dispose);
  }
}
