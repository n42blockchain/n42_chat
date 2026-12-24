import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../../core/utils/debug_log.dart';
import '../../../domain/entities/conversation_entity.dart';
import '../../../domain/entities/group_entity.dart';
import '../../../domain/repositories/group_repository.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/detail_group.dart';
import '../../widgets/common/me_style_widgets.dart';

typedef MemberTapCallback = void Function(
  String userId,
  String displayName,
  String? avatarUrl,
);

const double _memberAvatarSize = 52;
const double _memberCellWidth = 56;

/// First card of the chat detail page: the peer of a direct chat, or the
/// first members of a group with the add and remove buttons.
class ChatDetailMembersCard extends StatelessWidget {
  const ChatDetailMembersCard({
    super.key,
    required this.conversation,
    required this.displayName,
    required this.onPeerTap,
    required this.onMemberTap,
    required this.onAddMember,
    required this.onRemoveMember,
    required this.onViewAll,
  });

  final ConversationEntity conversation;
  final String displayName;
  final VoidCallback onPeerTap;
  final MemberTapCallback onMemberTap;

  /// Null hides the button.
  final VoidCallback? onAddMember;
  final VoidCallback? onRemoveMember;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    final isGroup = conversation.type == ConversationType.group;
    final avatars = conversation.memberAvatarUrls ?? const [];
    final names = conversation.memberNames ?? const [];
    final ids = conversation.memberIds ?? const [];
    // Leaves room for the add and remove buttons in the last row.
    final maxMembers = onRemoveMember != null ? 16 : 17;

    return meGroupCard(
      context,
      children: [
        Padding(
          padding: const EdgeInsets.all(AppDimensions.spacing),
          child: SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: isGroup ? WrapAlignment.start : WrapAlignment.center,
              spacing: AppDimensions.spacingS,
              runSpacing: AppDimensions.spacingM,
              children: [
                if (!isGroup)
                  _MemberCell(
                    avatarUrl: conversation.avatarUrl,
                    name: displayName,
                    onTap: onPeerTap,
                  )
                else
                  for (var i = 0; i < avatars.length && i < maxMembers; i++)
                    _MemberCell(
                      avatarUrl: avatars[i],
                      name: i < names.length ? names[i] : '',
                      onTap: () => onMemberTap(
                        i < ids.length ? ids[i] : '',
                        i < names.length ? names[i] : '',
                        avatars[i],
                      ),
                    ),
                if (onAddMember case final onAddMember?)
                  _MemberAction(
                    icon: Icons.add_rounded,
                    label: l10n?.chatAddMembers ?? 'Add Members',
                    onTap: onAddMember,
                  ),
                if (onRemoveMember case final onRemoveMember?)
                  _MemberAction(
                    icon: Icons.remove_rounded,
                    label: l10n?.groupRemoveMember ?? 'Remove from Group',
                    onTap: onRemoveMember,
                  ),
              ],
            ),
          ),
        ),
        if (isGroup) ...[
          Divider(
            height: 1,
            color: context.dividerThin,
            indent: AppDimensions.spacing,
            endIndent: AppDimensions.spacing,
          ),
          DetailRow(
            title: l10n?.chatViewAllGroupMembers ?? 'View All Members',
            onTap: onViewAll,
          ),
        ],
      ],
    );
  }
}

class _MemberCell extends StatelessWidget {
  const _MemberCell({
    required this.avatarUrl,
    required this.name,
    required this.onTap,
  });

  final String? avatarUrl;
  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => N42TapArea(
    onTap: onTap,
    borderRadius: BorderRadius.circular(AppDimensions.radiusL),
    child: SizedBox(
      width: _memberCellWidth,
      child: Column(
        children: [
          N42Avatar(
            imageUrl: avatarUrl,
            name: name,
            size: _memberAvatarSize,
            borderRadius: AppDimensions.radiusL,
          ),
          const SizedBox(height: AppDimensions.spacingXS),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.caption.copyWith(
              color: context.textSupporting,
            ),
          ),
        ],
      ),
    ),
  );
}

class _MemberAction extends StatelessWidget {
  const _MemberAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: _memberCellWidth,
    child: Center(
      child: N42TapArea(
        onTap: onTap,
        tooltip: label,
        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
        child: Container(
          width: _memberAvatarSize,
          height: _memberAvatarSize,
          decoration: BoxDecoration(
            color: AppColors.disabledBgOf(context.isDarkMode),
            borderRadius: BorderRadius.circular(AppDimensions.radiusL),
          ),
          child: Icon(icon, color: context.textSupporting),
        ),
      ),
    ),
  );
}

/// All members of a group, with a local filter.
class GroupMemberListPage extends StatefulWidget {
  const GroupMemberListPage({
    super.key,
    required this.roomId,
    required this.onMemberTap,
  });

  final String roomId;
  final MemberTapCallback onMemberTap;

  @override
  State<GroupMemberListPage> createState() => _GroupMemberListPageState();
}

class _GroupMemberListPageState extends State<GroupMemberListPage> {
  /// Null until the first successful load.
  List<GroupMember>? _members;
  bool _failed = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadMembers();
  }

  Future<void> _loadMembers() async {
    try {
      final members = await getIt<IGroupRepository>().getGroupMembers(
        widget.roomId,
      );
      if (mounted) setState(() => _members = members);
    } catch (e) {
      debugLog('Error loading members: $e');
      if (mounted) setState(() => _failed = true);
    }
  }

  void _retry() {
    setState(() => _failed = false);
    _loadMembers();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    final members = _members;
    final query = _query.trim().toLowerCase();
    final visible = query.isEmpty
        ? members
        : members
              ?.where(
                (m) =>
                    m.displayName.toLowerCase().contains(query) ||
                    m.userId.toLowerCase().contains(query),
              )
              .toList();

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        backgroundColor: context.pageBackground,
        title: members == null
            ? l10n?.groupMembersTitle ?? 'Group Members'
            : l10n?.commonGroupMembers(members.length) ??
                  'Members (${members.length})',
      ),
      body: _failed
          ? N42EmptyState.error(
              title: l10n?.commonLoadFailed,
              description: l10n?.ui3CheckNetworkRetry,
              buttonText: l10n?.commonRetry,
              onButtonPressed: _retry,
            )
          : visible == null
          ? const PeopleListSkeleton()
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.spacing,
                    vertical: AppDimensions.spacingS,
                  ),
                  child: N42SearchBar(
                    hintText: l10n?.chatSearchMemberHint ?? 'Search members',
                    onChanged: (value) => setState(() => _query = value),
                  ),
                ),
                Expanded(
                  child: visible.isEmpty
                      ? N42EmptyState(
                          icon: Icons.group_outlined,
                          title: query.isEmpty
                              ? l10n?.chatNoMembers ?? 'No members'
                              : l10n?.chatNoMatchingMembers ??
                                    'No matching members found',
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.only(
                            bottom: AppDimensions.spacingXL,
                          ),
                          itemCount: visible.length,
                          itemBuilder: (context, index) {
                            final member = visible[index];
                            return _MemberRow(
                              member: member,
                              onTap: () => widget.onMemberTap(
                                member.userId,
                                member.displayName,
                                member.avatarUrl,
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({required this.member, required this.onTap});

  final GroupMember member;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    final (label, tint) = switch (member.role) {
      GroupRole.owner => (l10n?.commonGroupOwner ?? 'Owner', AppColors.warning),
      GroupRole.admin => (l10n?.commonGroupAdmin ?? 'Admin', AppColors.info),
      _ => (null, null),
    };
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spacing,
      ),
      leading: N42Avatar(
        imageUrl: member.avatarUrl,
        name: member.displayName,
        size: AppDimensions.avatarSizeChat,
        borderRadius: AppDimensions.radiusM,
      ),
      title: Text(
        member.displayName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.listTitle.copyWith(color: context.textPrimary),
      ),
      trailing: label == null || tint == null
          ? null
          : Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.spacingS,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: tint.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(AppDimensions.radiusM),
              ),
              child: Text(
                label,
                style: AppTextStyles.caption.copyWith(
                  // Role labels on their 20% tints over the page (4.5:1).
                  color: ChatContrast.onTint(
                    tint,
                    [context.pageBackground],
                    dark: context.isDarkMode,
                    alpha: 0.2,
                  ),
                ),
              ),
            ),
      onTap: onTap,
    );
  }
}
