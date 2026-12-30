import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../domain/entities/group_entity.dart';
import '../../blocs/contact/contact_bloc.dart';
import '../../blocs/contact/contact_event.dart';
import '../../blocs/bloc_message_keys.dart';
import '../../blocs/group/group_bloc.dart';
import '../../blocs/group/group_event.dart';
import '../../blocs/group/group_state.dart';
import '../../helpers/bloc_message_helper.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/community/community_parts.dart';
import 'group_member_picker.dart';

/// 邀请成员页面
class InviteMembersPage extends StatefulWidget {
  final String roomId;

  const InviteMembersPage({super.key, required this.roomId});

  @override
  State<InviteMembersPage> createState() => _InviteMembersPageState();
}

class _InviteMembersPageState extends State<InviteMembersPage> {
  final Set<String> _selectedUserIds = {};
  bool _isInviting = false;

  @override
  void initState() {
    super.initState();
    context.read<ContactBloc>().add(const LoadContacts());
  }

  void _toggleSelection(String userId) {
    setState(() {
      if (_selectedUserIds.contains(userId)) {
        _selectedUserIds.remove(userId);
      } else {
        _selectedUserIds.add(userId);
      }
    });
  }

  void _inviteMembers() {
    if (_selectedUserIds.isEmpty || _isInviting) return;

    setState(() => _isInviting = true);
    context.read<GroupBloc>().add(
      InviteMembers(widget.roomId, _selectedUserIds.toList()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<GroupBloc, GroupState>(
      listener: (context, state) {
        if (!_isInviting) {
          return;
        }

        if (state.status == GroupStatus.success &&
            state.successMessage != null &&
            state.successMessage!.startsWith(
              BlocMessageKeys.groupMembersInvited,
            )) {
          setState(() => _isInviting = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(resolveBlocMessage(context, state.successMessage!)),
            ),
          );
          Navigator.pop(context);
        } else if (state.status == GroupStatus.error &&
            state.errorMessage != null) {
          setState(() => _isInviting = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(resolveBlocMessage(context, state.errorMessage!)),
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: context.pageBackground,
        appBar: N42AppBar(
          title: S.of(context)?.groupInviteMembers ?? 'Invite Members',
          leading: IconButton(
            icon: const Icon(Icons.close),
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: Column(
          children: [
            Expanded(
              // Members finish loading after this page opens.
              child: BlocSelector<GroupBloc, GroupState, List<GroupMember>>(
                selector: (state) => state.members,
                builder: (context, members) => GroupMemberPicker(
                  selectedUserIds: _selectedUserIds,
                  onToggle: _toggleSelection,
                  excludedUserIds: {
                    for (final member in members) member.userId,
                  },
                ),
              ),
            ),
            CommunityBottomBar(
              child: N42Button.primary(
                text:
                    S.of(context)?.groupInviteCount(_selectedUserIds.length) ??
                    'Invite(${_selectedUserIds.length})',
                size: N42ButtonSize.large,
                isLoading: _isInviting,
                disabled: _selectedUserIds.isEmpty,
                onPressed: _inviteMembers,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
