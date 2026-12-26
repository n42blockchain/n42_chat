import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../../domain/entities/group_entity.dart';
import '../../blocs/group/group_bloc.dart';
import '../../blocs/group/group_event.dart';
import '../../blocs/group/group_state.dart';
import '../../helpers/bloc_message_helper.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/community/community_parts.dart';
import '../../../n42_chat.dart';
import '../../../core/theme/app_dimensions.dart';

/// 群成员管理页面
class GroupMembersPage extends StatefulWidget {
  final String roomId;

  const GroupMembersPage({super.key, required this.roomId});

  @override
  State<GroupMembersPage> createState() => _GroupMembersPageState();
}

class _GroupMembersPageState extends State<GroupMembersPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  List<GroupMember>? _sortedSource;
  List<GroupMember> _sorted = const [];

  @override
  void initState() {
    super.initState();
    context.read<GroupBloc>().add(LoadGroupDetails(widget.roomId));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: S.of(context)?.groupMembersTitle ?? 'Group Members',
      ),
      body: BlocConsumer<GroupBloc, GroupState>(
        listener: (context, state) {
          if (state.status == GroupStatus.error && state.errorMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(resolveBlocMessage(context, state.errorMessage!)),
              ),
            );
          } else if (state.status == GroupStatus.success &&
              state.successMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  resolveBlocMessage(context, state.successMessage!),
                ),
              ),
            );
          }
        },
        buildWhen: (previous, current) =>
            previous.status != current.status ||
            previous.currentGroup != current.currentGroup ||
            previous.members != current.members,
        builder: (context, state) {
          final group = state.currentGroup;
          // Reloads keep the list, its scroll offset and the search on screen.
          if (group != null && group.roomId == widget.roomId) {
            return _buildBody(group, state.members);
          }
          if (state.status == GroupStatus.error) {
            return CommunityErrorState(
              onRetry: () => context.read<GroupBloc>().add(
                LoadGroupDetails(widget.roomId),
              ),
            );
          }
          return const CommunityListSkeleton();
        },
      ),
    );
  }

  static int _roleRank(GroupMember member) =>
      member.isOwner ? 0 : (member.isAdmin ? 1 : 2);

  List<GroupMember> _visibleMembers(List<GroupMember> members) {
    if (!identical(members, _sortedSource)) {
      _sortedSource = members;
      _sorted = [...members]
        ..sort((a, b) {
          final byRole = _roleRank(a).compareTo(_roleRank(b));
          return byRole != 0
              ? byRole
              : a.displayName.toLowerCase().compareTo(
                  b.displayName.toLowerCase(),
                );
        });
    }
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return _sorted;
    return [
      for (final member in _sorted)
        if (member.displayName.toLowerCase().contains(query) ||
            member.userId.toLowerCase().contains(query))
          member,
    ];
  }

  Widget _buildBody(GroupEntity group, List<GroupMember> allMembers) {
    final l10n = S.of(context);
    final members = _visibleMembers(allMembers);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.spacing,
            AppDimensions.spacingM,
            AppDimensions.spacing,
            0,
          ),
          child: N42SearchBar(
            controller: _searchController,
            hintText: l10n?.groupSearchMembers ?? 'Search members',
            onChanged: (query) => setState(() => _searchQuery = query),
          ),
        ),
        Expanded(
          child: members.isEmpty && _searchQuery.isNotEmpty
              ? N42EmptyState(
                  icon: Icons.search_off,
                  iconSize: 56,
                  title: l10n?.searchNoResults ?? 'No Results',
                  description:
                      l10n?.ui3TryDifferentKeywords ?? 'Try different keywords',
                )
              : CustomScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    SliverToBoxAdapter(
                      child: CommunitySectionTitle(
                        l10n?.groupTotalMembers(group.memberCount) ??
                            '${group.memberCount} members',
                      ),
                    ),
                    CommunitySliverCard(
                      itemCount: members.length,
                      itemBuilder: (context, index) =>
                          _buildMemberTile(members[index], group),
                    ),
                    const SliverToBoxAdapter(
                      child: SizedBox(height: AppDimensions.spacingXL),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildMemberTile(GroupMember member, GroupEntity group) {
    return CommunityRow(
      leading: N42Avatar(
        imageUrl: member.avatarUrl,
        name: member.displayName,
        size: AppDimensions.avatarSizeChat,
      ),
      title: member.displayName,
      subtitle: member.userId,
      subtitleMaxLines: 2,
      trailing: member.isOwner
          ? CommunityTag(
              S.of(context)?.commonGroupOwner ?? 'Owner',
              emphasized: true,
            )
          : member.isAdmin
          ? CommunityTag(S.of(context)?.commonGroupAdmin ?? 'Admin')
          : null,
      onTap: () => _showMemberOptions(member, group),
    );
  }

  void _showMemberOptions(GroupMember member, GroupEntity group) {
    final myUserId = MatrixClientManager.instance.client?.userID;
    final isSelf = member.userId == myUserId;
    final canManage = _canManageMember(group, member, isSelf: isSelf);
    final canSetAdmin = group.isOwner && !member.isOwner && !isSelf;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.surfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.dialogRadius),
        ),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 查看资料
            ListTile(
              leading: Icon(
                Icons.person_outline,
                color: AppColors.primaryOf(context),
              ),
              title: Text(
                S.of(this.context)?.groupViewProfile ?? 'View Profile',
              ),
              onTap: () {
                Navigator.pop(context);
                N42Chat.openUserProfile(member.userId, context: this.context);
              },
            ),

            // 发送消息
            ListTile(
              leading: Icon(
                Icons.chat_bubble_outline,
                color: AppColors.primaryOf(context),
              ),
              title: Text(
                S.of(this.context)?.commonSendMessage ?? 'Send Message',
              ),
              onTap: () async {
                final pageContext = this.context;
                final messenger = ScaffoldMessenger.of(pageContext);
                final l10n = S.of(pageContext);
                Navigator.pop(context);
                try {
                  final roomId = await N42Chat.createDirectMessage(
                    member.userId,
                  );
                  if (!mounted || !pageContext.mounted) return;
                  await N42Chat.openConversation(roomId, context: pageContext);
                } catch (e) {
                  if (!mounted || !pageContext.mounted) return;
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        l10n?.contactOpenChatFailed(e.toString()) ??
                            'Failed to open chat: $e',
                      ),
                    ),
                  );
                }
              },
            ),

            // 设置/取消管理员
            if (canSetAdmin)
              ListTile(
                leading: Icon(
                  member.isAdmin ? Icons.remove_moderator : Icons.add_moderator,
                ),
                title: Text(
                  member.isAdmin
                      ? (S.of(this.context)?.groupRemoveAdmin ?? 'Remove Admin')
                      : (S.of(this.context)?.groupSetAsAdmin ?? 'Set as Admin'),
                ),
                onTap: () {
                  Navigator.pop(context);
                  if (member.isAdmin) {
                    this.context.read<GroupBloc>().add(
                      RemoveAdmin(widget.roomId, member.userId),
                    );
                  } else {
                    this.context.read<GroupBloc>().add(
                      SetAsAdmin(widget.roomId, member.userId),
                    );
                  }
                },
              ),

            // 移出群聊
            if (canManage)
              ListTile(
                leading: const Icon(
                  Icons.person_remove,
                  color: AppColors.error,
                ),
                title: Text(
                  S.of(this.context)?.chatRemoveFromGroup ??
                      'Remove from Group',
                  style: TextStyle(color: AppColors.errorTextOf(context)),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _confirmKickMember(member);
                },
              ),
          ],
        ),
      ),
    );
  }

  bool _canManageMember(
    GroupEntity group,
    GroupMember member, {
    required bool isSelf,
  }) {
    if (!group.canKick || isSelf || member.isOwner) {
      return false;
    }

    if (group.isOwner) {
      return true;
    }

    return !member.isAdmin;
  }

  void _confirmKickMember(GroupMember member) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
        ),
        title: Text(S.of(context)?.groupRemoveMember ?? 'Remove Member'),
        content: Text(
          S.of(context)?.groupConfirmRemoveMember(member.displayName) ??
              'Are you sure you want to remove "${member.displayName}" from the group?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              context.read<GroupBloc>().add(
                KickMember(widget.roomId, member.userId),
              );
            },
            child: Text(
              S.of(context)?.commonRemove ?? 'Remove',
              style: TextStyle(color: AppColors.errorTextOf(context)),
            ),
          ),
        ],
      ),
    );
  }
}
