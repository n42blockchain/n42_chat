import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/group_entity.dart';
import '../../blocs/contact/contact_bloc.dart';
import '../../blocs/contact/contact_event.dart';
import '../../blocs/group/group_bloc.dart';
import '../../blocs/group/group_event.dart';
import '../../blocs/group/group_state.dart';
import '../../helpers/bloc_message_helper.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/community/community_parts.dart';
import '../../../n42_chat.dart';
import 'create_group_page.dart';
import 'group_settings_page.dart';
import '../../../core/theme/app_dimensions.dart';

/// 群聊列表页面
class GroupListPage extends StatefulWidget {
  const GroupListPage({super.key});

  @override
  State<GroupListPage> createState() => _GroupListPageState();
}

class _GroupListPageState extends State<GroupListPage> {
  @override
  void initState() {
    super.initState();
    context.read<GroupBloc>().add(const LoadGroups());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: S.of(context)?.commonGroupChat ?? 'Group Chat',
        actions: [
          IconButton(
            icon: Icon(Icons.add, color: AppColors.primaryOf(context)),
            tooltip: S.of(context)?.commonCreateGroup ?? 'Create Group',
            onPressed: () => _navigateToCreateGroup(),
          ),
        ],
      ),
      body: BlocConsumer<GroupBloc, GroupState>(
        listener: (context, state) {
          final route = ModalRoute.of(context);
          if (route?.isCurrent != true) {
            return;
          }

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
            previous.groups != current.groups ||
            previous.invites != current.invites,
        builder: (context, state) {
          // An action result (accepted, left, failed) must not hide the list.
          if (state.groups.isNotEmpty || state.invites.isNotEmpty) {
            return _buildGroupList(state);
          }
          if (state.isLoading || state.status == GroupStatus.initial) {
            return const CommunityListSkeleton();
          }
          if (state.status == GroupStatus.error) {
            return CommunityErrorState(
              onRetry: () => context.read<GroupBloc>().add(const LoadGroups()),
            );
          }
          return N42EmptyState(
            icon: Icons.group_outlined,
            iconSize: 56,
            title: S.of(context)?.commonNoGroups ?? 'No groups',
            description:
                S.of(context)?.groupCreateGroupToChat ??
                'Create a group to start chatting',
            buttonText: S.of(context)?.commonCreateGroup ?? 'Create Group',
            onButtonPressed: _navigateToCreateGroup,
          );
        },
      ),
    );
  }

  Widget _buildGroupList(GroupState state) {
    return RefreshIndicator(
      onRefresh: () async {
        final bloc = context.read<GroupBloc>();
        final refreshed = bloc.stream.first;
        bloc.add(const RefreshGroups());
        await refreshed.timeout(
          const Duration(seconds: 10),
          onTimeout: () => bloc.state,
        );
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (state.invites.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: CommunitySectionTitle(
                S.of(context)?.commonGroupInvites ?? 'Group Invites',
              ),
            ),
            CommunitySliverCard(
              itemCount: state.invites.length,
              dividerIndent: 76,
              itemBuilder: (context, index) =>
                  _buildInviteTile(state.invites[index]),
            ),
          ],
          if (state.groups.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: CommunitySectionTitle(
                S.of(context)?.commonMyGroups(state.groups.length) ??
                    'My Groups (${state.groups.length})',
              ),
            ),
            CommunitySliverCard(
              itemCount: state.groups.length,
              dividerIndent: 76,
              itemBuilder: (context, index) =>
                  _buildGroupTile(state.groups[index]),
            ),
          ],
          const SliverToBoxAdapter(
            child: SizedBox(height: AppDimensions.spacingXL),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupTile(GroupEntity group) {
    return CommunityRow(
      leading: N42Avatar(
        imageUrl: group.avatarUrl,
        name: group.name,
        size: AppDimensions.avatarSizeConversation,
      ),
      title: group.name,
      subtitle: group.invitedMemberCount > 0
          ? S
                .of(context)!
                .groupMembershipSummary(
                  group.joinedMemberCount,
                  group.invitedMemberCount,
                )
          : S.of(context)!.commonMemberCount(group.memberCount),
      trailing: group.isEncrypted
          ? Icon(
              Icons.lock_outline,
              size: AppDimensions.iconSizeXSmall,
              color: context.textSecondary,
              semanticLabel: S.of(context)?.commonEndToEndEncryption,
            )
          : null,
      onTap: () => _navigateToChat(group.roomId),
      onLongPress: () => _showGroupOptions(group),
    );
  }

  Widget _buildInviteTile(GroupEntity group) {
    return Column(
      children: [
        CommunityRow(
          leading: N42Avatar(
            imageUrl: group.avatarUrl,
            name: group.name,
            size: AppDimensions.avatarSizeConversation,
          ),
          title: group.name,
          subtitle:
              S.of(context)?.commonInvitedToJoinGroup ??
              'Invited to join group',
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            76,
            0,
            AppDimensions.spacing,
            AppDimensions.spacingM,
          ),
          child: Row(
            children: [
              Expanded(
                child: N42Button.secondary(
                  text: S.of(context)?.commonReject ?? 'Reject',
                  onPressed: () => context.read<GroupBloc>().add(
                    RejectGroupInvite(group.roomId),
                  ),
                ),
              ),
              const SizedBox(width: AppDimensions.spacingM),
              Expanded(
                child: N42Button.primary(
                  text: S.of(context)?.commonAccept ?? 'Accept',
                  onPressed: () => context.read<GroupBloc>().add(
                    AcceptGroupInvite(group.roomId),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _navigateToCreateGroup() async {
    final roomId = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (_) => getIt<ContactBloc>()..add(const LoadContacts()),
            ),
            BlocProvider(create: (_) => getIt<GroupBloc>()),
          ],
          child: const CreateGroupPage(),
        ),
      ),
    );
    if (roomId != null) {
      if (!mounted) return;
      context.read<GroupBloc>().add(const RefreshGroups());
      _navigateToChat(roomId);
    }
  }

  void _navigateToChat(String roomId) {
    N42Chat.openConversation(roomId, context: context);
  }

  void _showGroupOptions(GroupEntity group) {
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
            ListTile(
              leading: Icon(
                Icons.info_outline,
                color: AppColors.primaryOf(context),
              ),
              title: Text(S.of(context)?.groupProfile ?? 'Group Info'),
              onTap: () {
                Navigator.pop(context);
                Navigator.of(this.context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => BlocProvider.value(
                      value: this.context.read<GroupBloc>(),
                      child: GroupSettingsPage(roomId: group.roomId),
                    ),
                  ),
                );
              },
            ),
            if (group.isOwner)
              ListTile(
                leading: const Icon(
                  Icons.delete_outline,
                  color: AppColors.error,
                ),
                title: Text(
                  S.of(context)?.commonDissolveGroup ?? 'Dissolve Group',
                  style: TextStyle(color: AppColors.errorTextOf(context)),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _confirmDeleteGroup(group);
                },
              )
            else
              ListTile(
                leading: const Icon(Icons.exit_to_app, color: AppColors.error),
                title: Text(
                  S.of(context)?.commonLeaveGroup ?? 'Leave Group',
                  style: TextStyle(color: AppColors.errorTextOf(context)),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _confirmLeaveGroup(group);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _confirmLeaveGroup(GroupEntity group) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
        ),
        title: Text(S.of(context)?.commonLeaveGroup ?? 'Leave Group'),
        content: Text(
          S.of(context)?.commonConfirmLeaveGroup(group.name) ??
              'Are you sure you want to leave "${group.name}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              context.read<GroupBloc>().add(LeaveGroup(group.roomId));
            },
            child: Text(
              S.of(context)?.commonLeave ?? 'Leave',
              style: TextStyle(color: AppColors.errorTextOf(context)),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteGroup(GroupEntity group) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
        ),
        title: Text(S.of(context)?.commonDissolveGroup ?? 'Dissolve Group'),
        content: Text(
          S.of(context)?.commonConfirmDissolveGroup(group.name) ??
              'Are you sure you want to dissolve "${group.name}"? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              context.read<GroupBloc>().add(DeleteGroup(group.roomId));
            },
            child: Text(
              S.of(context)?.commonDissolve ?? 'Dissolve',
              style: TextStyle(color: AppColors.errorTextOf(context)),
            ),
          ),
        ],
      ),
    );
  }
}
