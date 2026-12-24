import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../domain/entities/group_entity.dart';
import '../../../domain/repositories/group_repository.dart';
import '../../blocs/group/group_bloc.dart';
import '../../blocs/group/group_event.dart';
import '../../blocs/group/group_state.dart';
import '../../blocs/search/search_bloc.dart';
import '../../blocs/contact/contact_bloc.dart';
import '../../helpers/bloc_message_helper.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/me_style_widgets.dart';
import '../../widgets/community/community_parts.dart';
import '../../widgets/common/user_report_dialog.dart';
import '../../widgets/chat/group_points_entry.dart';
import '../search/chat_search_page.dart';
import 'bot_settings_page.dart';
import 'content_filter_settings_page.dart';
import 'group_members_page.dart';
import 'group_media_hub_page.dart';
import 'group_topics_page.dart';
import 'invite_members_page.dart';
import 'token_gate_settings_page.dart';
import '../../../n42_chat.dart';
import '../../../core/theme/app_dimensions.dart';

/// 群设置页面
class GroupSettingsPage extends StatefulWidget {
  final String roomId;
  final VoidCallback? onClearHistory;

  const GroupSettingsPage({
    super.key,
    required this.roomId,
    this.onClearHistory,
  });

  @override
  State<GroupSettingsPage> createState() => _GroupSettingsPageState();
}

class _GroupSettingsPageState extends State<GroupSettingsPage> {
  @override
  void initState() {
    super.initState();
    context.read<GroupBloc>().add(LoadGroupDetails(widget.roomId));
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<GroupBloc, GroupState>(
      buildWhen: (previous, current) =>
          previous.status != current.status ||
          previous.currentGroup != current.currentGroup ||
          previous.members != current.members,
      listener: (context, state) {
        final route = ModalRoute.of(context);
        if (route?.isCurrent != true) {
          return;
        }

        if (state.status == GroupStatus.error && state.errorMessage != null) {
          final s = S.of(context);
          String message = state.errorMessage!;
          if (message.contains('do not have permission') ||
              message.contains('permission')) {
            message = s?.chatNoPermissionToModify ?? message;
          } else {
            message = resolveBlocMessage(context, message);
          }
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(message),
              backgroundColor: AppColors.errorFill,
            ),
          );
        } else if (state.status == GroupStatus.success &&
            state.successMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(resolveBlocMessage(context, state.successMessage!)),
              backgroundColor: ChatContrast.fillForWhiteText(AppColors.success),
            ),
          );
        }
      },
      builder: (context, state) {
        final group = state.currentGroup;
        if (group != null && group.roomId == widget.roomId) {
          return _buildBody(group, state.members);
        }

        return Scaffold(
          backgroundColor: context.pageBackground,
          appBar: N42AppBar(title: S.of(context)?.groupProfile ?? 'Group Info'),
          body: state.status == GroupStatus.error
              ? CommunityErrorState(
                  onRetry: () => context.read<GroupBloc>().add(
                    LoadGroupDetails(widget.roomId),
                  ),
                )
              : const CommunityListSkeleton(),
        );
      },
    );
  }

  Widget _buildBody(GroupEntity group, List<GroupMember> members) {
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: S.of(context)?.groupProfile ?? 'Group Info',
        actions: [
          IconButton(
            icon: Icon(Icons.more_horiz, color: AppColors.primaryOf(context)),
            tooltip: S.of(context)?.commonMore ?? 'More',
            onPressed: () => _showMoreOptions(group),
          ),
        ],
      ),
      body: CommunityTileTheme(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.spacing,
            0,
            AppDimensions.spacing,
            AppDimensions.spacingXXL,
          ),
          child: Column(
            children: [
              _buildGroupHeader(group),
              _buildMembersSection(group, members),
              for (final tiles in _settingsGroups(group)) ...[
                const SizedBox(height: AppDimensions.spacing),
                meGroupCard(
                  context,
                  children: [
                    for (var i = 0; i < tiles.length; i++) ...[
                      // The points entry renders nothing when points are off.
                      if (i > 0 && tiles[i - 1] is! GroupPointsEntry)
                        _buildDivider(tiles[i - 1]),
                      tiles[i],
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDivider(Widget above) => Divider(
    height: AppDimensions.dividerThickness,
    thickness: AppDimensions.dividerThickness,
    indent: above is ListTile && above.leading != null ? 56 : 16,
    color: context.dividerThin,
  );

  Widget _buildGroupHeader(GroupEntity group) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppDimensions.spacingL),
      child: Column(
        children: [
          N42TapArea(
            onTap: group.canEditAvatar ? () => _changeAvatar() : null,
            semanticLabel: group.canEditAvatar
                ? S.of(context)?.profileAvatar ?? 'Avatar'
                : null,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                N42Avatar(
                  imageUrl: group.avatarUrl,
                  name: group.name,
                  size: 80,
                ),
                if (group.canEditAvatar)
                  Positioned(
                    right: -4,
                    bottom: -4,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.primaryFillOf(context),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.camera_alt,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.spacingS),
          N42TapArea(
            onTap: () {
              if (group.canEditName) {
                _editGroupName(group);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      S.of(context)?.groupNoPermissionToEditGroupName ??
                          'You do not have permission to edit group name',
                    ),
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    group.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.headlineLarge.copyWith(
                      color: context.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: AppDimensions.spacingS),
                Icon(
                  group.canEditName ? Icons.edit_outlined : Icons.lock_outline,
                  size: AppDimensions.iconSizeXSmall,
                  color: context.textSecondary,
                ),
              ],
            ),
          ),
          N42TapArea(
            onTap: () {
              Clipboard.setData(ClipboardData(text: group.roomId));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    S.of(context)?.groupIdCopied ?? 'Group ID copied',
                  ),
                ),
              );
            },
            child: Text(
              S.of(context)?.groupMemberCountClickToCopy(group.memberCount) ??
                  '${group.memberCount} members - Click to copy group ID',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(
                color: context.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMembersSection(GroupEntity group, List<GroupMember> members) {
    // Two rows of five, the last cell being the invite button.
    final showMembers = members.take(group.canInvite ? 9 : 10);

    return meGroupCard(
      context,
      children: [
        ListTile(
          title: Text(
            S.of(context)?.commonGroupMembers(group.memberCount) ??
                'Group Members (${group.memberCount})',
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                S.of(context)?.groupViewAll ?? 'View All',
                style: AppTextStyles.bodySmall.copyWith(
                  color: context.textSecondary,
                ),
              ),
              const Icon(AppIcons.chevron),
            ],
          ),
          onTap: () => _navigateToMemberList(group),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.spacingS,
            0,
            AppDimensions.spacingS,
            AppDimensions.spacingM,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth / 5;
              return Wrap(
                runSpacing: AppDimensions.spacingM,
                children: [
                  for (final member in showMembers)
                    SizedBox(width: width, child: _buildMemberItem(member)),
                  if (group.canInvite)
                    SizedBox(width: width, child: _buildAddMemberButton()),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMemberItem(GroupMember member) {
    final role = member.isOwner
        ? S.of(context)?.commonGroupOwner ?? 'Owner'
        : member.isAdmin
        ? S.of(context)?.commonGroupAdmin ?? 'Admin'
        : null;
    return _MemberCell(
      onTap: () => N42Chat.openUserProfile(member.userId, context: context),
      avatar: N42Avatar(
        imageUrl: member.avatarUrl,
        name: member.displayName,
        size: 44,
      ),
      label: member.displayName,
      role: role,
    );
  }

  Widget _buildAddMemberButton() {
    return _MemberCell(
      onTap: _inviteMembers,
      avatar: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: AppColors.disabledBgOf(context.isDarkMode),
          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        ),
        child: Icon(Icons.add, color: context.textSecondary),
      ),
      label: S.of(context)?.groupInvite ?? 'Invite',
    );
  }

  /// One inner list per card.
  List<List<Widget>> _settingsGroups(GroupEntity group) {
    final contentTiles = <Widget>[
      GroupPointsEntry(
        roomId: widget.roomId,
        userId: N42Chat.currentUser?.userId,
        isAdmin: group.isAdmin,
      ),
      // 聊天文件
      ListTile(
        leading: const Icon(Icons.folder_outlined),
        title: Text(S.of(context)?.groupChatFiles ?? 'Chat Files'),
        trailing: const Icon(AppIcons.chevron),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (context) => GroupMediaHubPage(
                roomId: widget.roomId,
                groupName: group.name,
              ),
            ),
          );
        },
      ),
      ListTile(
        leading: const Icon(Icons.link_outlined),
        title: Text(S.of(context)?.ui3InviteLink ?? 'Invite Link'),
        subtitle: Text(
          group.isPublic
              ? S.of(context)?.ui3ShareJoinLink ??
                    'Share a join link for this room'
              : S.of(context)?.ui3ShareRoomReference ??
                    'Share a room reference with invited members',
        ),
        trailing: const Icon(AppIcons.chevron),
        onTap: () => _showInviteLinkActions(group),
      ),
      ListTile(
        leading: const Icon(Icons.forum_outlined),
        title: Text(S.of(context)?.groupChannels ?? 'Topic Channels'),
        trailing: const Icon(AppIcons.chevron),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => BlocProvider.value(
                value: context.read<GroupBloc>(),
                child: GroupTopicsPage(roomId: widget.roomId),
              ),
            ),
          );
        },
      ),
    ];

    final aboutTiles = <Widget>[
      // 群公告
      ListTile(
        title: Text(
          S.of(context)?.commonGroupAnnouncement ?? 'Group Announcement',
        ),
        subtitle: Text(
          group.announcement?.isNotEmpty == true
              ? group.announcement!
              : S.of(context)?.commonNotSet ?? 'Not set',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(AppIcons.chevron),
        onTap: group.canEditDescription ? () => _editAnnouncement(group) : null,
      ),
      // 群描述
      ListTile(
        title: Text(S.of(context)?.groupDescription ?? 'Group Description'),
        subtitle: Text(
          group.topic?.isNotEmpty == true
              ? group.topic!
              : S.of(context)?.commonNotSet ?? 'Not set',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(AppIcons.chevron),
        onTap: group.canEditDescription ? () => _editTopic(group) : null,
      ),
    ];

    final managementTiles = <Widget>[
      if (group.canChangeVisibility)
        SwitchListTile(
          title: Text(S.of(context)?.groupPublicGroup ?? 'Public Group'),
          subtitle: Text(
            S.of(context)?.groupAllowOthersToSearchAndJoin ??
                'Allow others to search and join',
          ),
          value: group.isPublic,
          onChanged: (value) {
            context.read<GroupBloc>().add(
              UpdateGroupVisibility(widget.roomId, value),
            );
          },
        ),
      if (group.canManageBot)
        ListTile(
          leading: const Icon(Icons.smart_toy_outlined),
          title: Text(S.of(context)?.groupBotSettings ?? 'Bot Settings'),
          trailing: const Icon(AppIcons.chevron),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => BlocProvider.value(
                  value: context.read<GroupBloc>(),
                  child: BotSettingsPage(roomId: widget.roomId),
                ),
              ),
            );
          },
        ),
      if (group.canManageContentFilter)
        ListTile(
          leading: const Icon(Icons.filter_list),
          title: Text(S.of(context)?.groupContentFilter ?? 'Content Filter'),
          trailing: const Icon(AppIcons.chevron),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => BlocProvider.value(
                  value: context.read<GroupBloc>(),
                  child: ContentFilterSettingsPage(roomId: widget.roomId),
                ),
              ),
            );
          },
        ),
      if (group.canManageMemberLimit)
        ListTile(
          leading: const Icon(Icons.people_outline),
          title: Text(S.of(context)?.groupMaxMembers ?? 'Member Limit'),
          subtitle: Text(
            group.maxMembers == null
                ? (S.of(context)?.groupMaxMembersUnlimited ?? 'Unlimited')
                : '${group.memberCount} / ${group.maxMembers}',
          ),
          trailing: const Icon(AppIcons.chevron),
          onTap: () => _showMaxMembersDialog(group),
        ),
      if (group.canManageTokenGate)
        ListTile(
          leading: Icon(
            Icons.token,
            color: group.tokenGate?.enabled == true
                ? AppColors.primaryOf(context)
                : null,
          ),
          title: Text(S.of(context)?.tokenGateTitle ?? 'Token Gate'),
          subtitle: Text(
            group.tokenGate?.enabled == true
                ? ('${group.tokenGate!.rules.length} ${S.of(context)?.tokenGateRulesActive ?? 'rules active'}')
                : (S.of(context)?.tokenGateDisabled ?? 'Disabled'),
          ),
          trailing: const Icon(AppIcons.chevron),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<bool>(
                builder: (_) => BlocProvider.value(
                  value: context.read<GroupBloc>(),
                  child: TokenGateSettingsPage(
                    roomId: widget.roomId,
                    currentConfig: group.tokenGate,
                  ),
                ),
              ),
            );
          },
        ),
    ];

    final actionTiles = <Widget>[
      // 清空聊天记录
      ListTile(
        title: Text(
          S.of(context)?.commonClearChatHistory ?? 'Clear Chat History',
        ),
        trailing: const Icon(AppIcons.chevron),
        onTap: () => _clearChatHistory(),
      ),

      // 退出/解散群聊
      ListTile(
        title: Text(
          group.isOwner
              ? (S.of(context)?.commonDissolveGroup ?? 'Dissolve Group')
              : (S.of(context)?.commonLeaveGroup ?? 'Leave Group'),
          style: TextStyle(color: AppColors.errorTextOf(context)),
        ),
        onTap: () {
          if (group.isOwner) {
            _confirmDeleteGroup(group);
          } else {
            _confirmLeaveGroup(group);
          }
        },
      ),
    ];

    return [
      contentTiles,
      aboutTiles,
      if (managementTiles.isNotEmpty) managementTiles,
      actionTiles,
    ];
  }

  void _changeAvatar() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      final bytes = await image.readAsBytes();
      if (!mounted) return;
      context.read<GroupBloc>().add(UpdateGroupAvatar(widget.roomId, bytes));
    }
  }

  void _editGroupName(GroupEntity group) {
    showDialog<String>(
      context: context,
      builder: (_) => _GroupTextEditorDialog(
        title: S.of(context)?.groupChangeGroupName ?? 'Change Group Name',
        initialText: group.name,
        hintText: S.of(context)?.commonEnterGroupName ?? 'Enter group name',
        confirmText: S.of(context)?.commonConfirm ?? 'OK',
        allowEmpty: false,
      ),
    ).then((name) {
      if (!mounted || name == null || name.isEmpty) return;
      context.read<GroupBloc>().add(UpdateGroupName(widget.roomId, name));
    });
  }

  void _editTopic(GroupEntity group) {
    showDialog<String>(
      context: context,
      builder: (_) => _GroupTextEditorDialog(
        title:
            S.of(context)?.groupEditGroupDescription ??
            'Edit Group Description',
        initialText: group.topic ?? '',
        hintText:
            S.of(context)?.groupEnterGroupDescription ??
            'Enter group description',
        confirmText: S.of(context)?.commonConfirm ?? 'OK',
        maxLines: 3,
      ),
    ).then((topic) {
      if (!mounted || topic == null) return;
      context.read<GroupBloc>().add(UpdateGroupTopic(widget.roomId, topic));
    });
  }

  void _editAnnouncement(GroupEntity group) {
    showDialog<String>(
      context: context,
      builder: (_) => _GroupTextEditorDialog(
        title:
            S.of(context)?.groupEditGroupAnnouncement ??
            'Edit Group Announcement',
        initialText: group.announcement ?? '',
        hintText:
            S.of(context)?.groupEnterGroupAnnouncement ??
            'Enter group announcement',
        confirmText: S.of(context)?.groupPublish ?? 'Publish',
        maxLines: 5,
      ),
    ).then((announcement) {
      if (!mounted || announcement == null) return;
      context.read<GroupBloc>().add(
        UpdateGroupAnnouncement(widget.roomId, announcement),
      );
    });
  }

  void _showMaxMembersDialog(GroupEntity group) {
    showDialog<String>(
      context: context,
      builder: (_) => _GroupTextEditorDialog(
        title: S.of(context)?.groupMaxMembers ?? 'Member Limit',
        initialText: group.maxMembers?.toString() ?? '',
        hintText:
            S.of(context)?.groupMaxMembersHint ??
            'Enter limit (leave empty for unlimited)',
        confirmText: S.of(context)?.commonConfirm ?? 'OK',
        keyboardType: TextInputType.number,
      ),
    ).then((text) {
      if (!mounted || text == null) return;
      final value = text.isEmpty ? null : int.tryParse(text);
      // Only an empty field means unlimited; anything unusable is ignored.
      if (text.isNotEmpty && (value == null || value <= 0)) return;
      context.read<GroupBloc>().add(SetMaxMembers(widget.roomId, value));
    });
  }

  void _navigateToMemberList(GroupEntity group) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: context.read<GroupBloc>(),
          child: GroupMembersPage(roomId: group.roomId),
        ),
      ),
    );
  }

  void _inviteMembers() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider.value(value: context.read<GroupBloc>()),
            BlocProvider(create: (_) => getIt<ContactBloc>()),
          ],
          child: InviteMembersPage(roomId: widget.roomId),
        ),
      ),
    );
  }

  Future<void> _showInviteLinkActions(GroupEntity group) async {
    await showResolvedShareableLinkActions(
      context,
      resolveLink: () => _resolveGroupInviteLink(group),
      presentation: _buildGroupInvitePresentation(group),
    );
  }

  Future<String> _resolveGroupInviteLink(GroupEntity group) {
    return getIt<IGroupRepository>().getGroupInviteLink(group.roomId);
  }

  ShareableLinkPresentation _buildGroupInvitePresentation(GroupEntity group) {
    return ShareableLinkPresentation(
      entityName: group.name,
      linkLabel: S.of(context)?.ui3InviteLink ?? 'Invite Link',
      qrCodeTitle: S.of(context)?.groupQrCode ?? 'Group QR Code',
      qrCodeSubtitle: group.isPublic
          ? S.of(context)?.ui3ScanToJoinGroup ??
                'Scan to join this group directly'
          : S.of(context)?.ui3ScanToShareRoomReference ??
                'Scan to share this room reference with invited members',
      errorPrefix:
          S.of(context)?.ui3InviteLinkLoadFailed ??
          'Failed to load invite link',
      copySuccessMessage:
          S.of(context)?.ui3InviteLinkCopied ?? 'Invite link copied',
      icon: group.isChannel ? Icons.campaign_outlined : Icons.group_outlined,
    );
  }

  void _clearChatHistory() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          S.of(context)?.commonClearChatHistory ?? 'Clear Chat History',
        ),
        content: Text(
          S.of(context)?.groupConfirmClearChatHistory ?? 'Are you sure you want to clear chat history? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              widget.onClearHistory?.call();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    S.of(context)?.commonChatHistoryCleared ??
                        'Chat history cleared',
                  ),
                ),
              );
            },
            child: Text(
              S.of(context)?.commonClear ?? 'Clear',
              style: TextStyle(color: AppColors.errorTextOf(context)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _searchChatHistory() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider<SearchBloc>(
          create: (_) => getIt<SearchBloc>(),
          child: ChatSearchPage(roomId: widget.roomId),
        ),
      ),
    );
  }

  void _confirmLeaveGroup(GroupEntity group) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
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
              context.read<GroupBloc>().add(LeaveGroup(widget.roomId));
              Navigator.of(context).pop();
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
              context.read<GroupBloc>().add(DeleteGroup(widget.roomId));
              Navigator.of(context).pop();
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

  void _showMoreOptions(GroupEntity group) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.qr_code),
              title: Text(S.of(context)?.groupQrCode ?? 'Group QR Code'),
              onTap: () async {
                Navigator.pop(sheetContext);
                await showResolvedShareableLinkQrPage(
                  context,
                  resolveLink: () => _resolveGroupInviteLink(group),
                  presentation: _buildGroupInvitePresentation(group),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.search),
              title: Text(
                S.of(context)?.commonSearchChatHistory ?? 'Search Chat History',
              ),
              onTap: () async {
                Navigator.pop(sheetContext);
                await _searchChatHistory();
              },
            ),
            ListTile(
              leading: const Icon(Icons.report_outlined),
              title: Text(S.of(context)?.commonReport ?? 'Report'),
              onTap: () async {
                Navigator.pop(sheetContext);
                await showRoomReportDialog(context, roomId: widget.roomId);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _MemberCell extends StatelessWidget {
  const _MemberCell({
    required this.onTap,
    required this.avatar,
    required this.label,
    this.role,
  });

  final VoidCallback onTap;
  final Widget avatar;
  final String label;
  final String? role;

  @override
  Widget build(BuildContext context) {
    return N42TapArea(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spacingXS,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            avatar,
            const SizedBox(height: AppDimensions.spacingXS),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(
                color: context.textSecondary,
              ),
            ),
            if (role != null)
              Text(
                role!,
                maxLines: 1,
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryOnTintOf(context),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _GroupTextEditorDialog extends StatefulWidget {
  const _GroupTextEditorDialog({
    required this.title,
    required this.initialText,
    required this.hintText,
    required this.confirmText,
    this.maxLines = 1,
    this.keyboardType,
    this.allowEmpty = true,
  });

  final String title;
  final String initialText;
  final String hintText;
  final String confirmText;
  final int maxLines;
  final TextInputType? keyboardType;
  final bool allowEmpty;

  @override
  State<_GroupTextEditorDialog> createState() => _GroupTextEditorDialogState();
}

class _GroupTextEditorDialogState extends State<_GroupTextEditorDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        keyboardType: widget.keyboardType,
        decoration: InputDecoration(
          hintText: widget.hintText,
          border: const OutlineInputBorder(),
        ),
        maxLines: widget.maxLines,
        autofocus: true,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
        ),
        TextButton(
          onPressed: () {
            final text = _controller.text.trim();
            if (!widget.allowEmpty && text.isEmpty) return;
            Navigator.pop(context, text);
          },
          child: Text(widget.confirmText),
        ),
      ],
    );
  }
}
