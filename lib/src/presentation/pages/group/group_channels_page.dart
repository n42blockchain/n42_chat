import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../domain/entities/channel_entity.dart';
import '../../blocs/group/group_bloc.dart';
import '../../blocs/group/group_event.dart';
import '../../blocs/group/group_state.dart';
import '../../helpers/bloc_message_helper.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/me_style_widgets.dart';
import '../../widgets/community/community_parts.dart';
import '../../../n42_chat.dart';
import 'channel_editor_sheet.dart';

/// 群话题频道列表页面
class GroupChannelsPage extends StatefulWidget {
  final String roomId;

  const GroupChannelsPage({super.key, required this.roomId});

  @override
  State<GroupChannelsPage> createState() => _GroupChannelsPageState();
}

class _GroupChannelsPageState extends State<GroupChannelsPage> {
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    context.read<GroupBloc>()
      ..add(LoadGroupDetails(widget.roomId))
      ..add(LoadChannels(widget.roomId));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);

    return BlocConsumer<GroupBloc, GroupState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        if (ModalRoute.of(context)?.isCurrent != true) return;
        final message = state.status == GroupStatus.error
            ? state.errorMessage
            : state.successMessage;
        if (message == null || (state.channels.isEmpty && state.hasError)) {
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(resolveBlocMessage(context, message))),
        );
      },
      buildWhen: (previous, current) =>
          previous.status != current.status ||
          previous.channels != current.channels ||
          previous.currentGroup != current.currentGroup,
      builder: (context, state) {
        final canManage = state.currentGroup?.canChangeSettings ?? false;

        return Scaffold(
          appBar: N42AppBar(title: l10n?.groupChannels ?? 'Topic Channels'),
          backgroundColor: context.pageBackground,
          body: Column(
            children: [
              Expanded(child: _buildList(context, state, canManage)),
              if (canManage)
                CommunityBottomBar(
                  child: N42Button.primary(
                    text: l10n?.groupChannelCreate ?? 'New Channel',
                    size: N42ButtonSize.large,
                    onPressed: () => _showCreateChannelDialog(context),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildList(BuildContext context, GroupState state, bool canManage) {
    if (state.channels.isEmpty) {
      if (state.isLoading) return const CommunityListSkeleton();
      if (state.status == GroupStatus.error) {
        return CommunityErrorState(onRetry: _load);
      }
      return N42EmptyState(
        icon: Icons.forum_outlined,
        iconSize: 56,
        title: S.of(context)?.groupChannelsEmpty ?? 'No channels yet',
      );
    }
    return CustomScrollView(
      slivers: [
        const SliverToBoxAdapter(
          child: SizedBox(height: AppDimensions.spacingM),
        ),
        CommunitySliverCard(
          itemCount: state.channels.length,
          itemBuilder: (context, index) =>
              _buildChannelTile(context, state.channels[index], canManage),
        ),
        const SliverToBoxAdapter(
          child: SizedBox(height: AppDimensions.spacingXL),
        ),
      ],
    );
  }

  Widget _buildChannelTile(
    BuildContext context,
    ChannelEntity channel,
    bool canManage,
  ) {
    return CommunityRow(
      leading: meIconBox(context, Icons.tag),
      title: channel.name,
      subtitle: [
        if (channel.category != null) channel.category!,
        if (channel.topic != null) channel.topic!,
      ].join(' · '),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (channel.unreadCount > 0)
            CommunityUnreadBadge(channel.unreadCount),
          if (canManage)
            IconButton(
              icon: Icon(Icons.more_horiz, color: context.textSecondary),
              tooltip: S.of(context)?.commonMore ?? 'More',
              onPressed: () => _showChannelOptions(context, channel),
            ),
        ],
      ),
      onTap: () => N42Chat.openConversation(channel.roomId, context: context),
      onLongPress: canManage
          ? () => _showChannelOptions(context, channel)
          : null,
    );
  }

  Future<void> _showCreateChannelDialog(BuildContext context) async {
    final l10n = S.of(context);
    final draft = await showChannelEditorSheet(
      context,
      title: l10n?.groupChannelCreate ?? 'New Channel',
      confirmLabel: l10n?.commonConfirm ?? 'Create',
    );
    if (!context.mounted || draft == null) {
      return;
    }
    context.read<GroupBloc>().add(
      CreateChannel(
        parentRoomId: widget.roomId,
        name: draft.name,
        topic: draft.topic,
        category: draft.category,
      ),
    );
  }

  void _showChannelOptions(BuildContext context, ChannelEntity channel) {
    final l10n = S.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.surfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.dialogRadius),
        ),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                Icons.edit_outlined,
                color: AppColors.primaryOf(context),
              ),
              title: Text(l10n?.commonEdit ?? 'Edit'),
              onTap: () {
                Navigator.pop(sheetCtx);
                _showEditChannelDialog(context, channel);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: AppColors.error),
              title: Text(
                l10n?.groupChannelDelete ?? 'Delete Channel',
                style: TextStyle(color: AppColors.errorTextOf(context)),
              ),
              onTap: () {
                Navigator.pop(sheetCtx);
                _confirmDeleteChannel(context, channel);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditChannelDialog(
    BuildContext context,
    ChannelEntity channel,
  ) async {
    final l10n = S.of(context);
    final draft = await showChannelEditorSheet(
      context,
      title: channel.name,
      confirmLabel: l10n?.commonConfirm ?? 'Save',
      initialName: channel.name,
      initialTopic: channel.topic,
      initialCategory: channel.category,
    );
    if (!context.mounted || draft == null) {
      return;
    }
    context.read<GroupBloc>().add(
      UpdateChannel(
        parentRoomId: widget.roomId,
        channelRoomId: channel.roomId,
        name: draft.name,
        topic: draft.topic,
        category: draft.category,
      ),
    );
  }

  void _confirmDeleteChannel(BuildContext context, ChannelEntity channel) {
    final l10n = S.of(context);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
        ),
        title: Text(l10n?.groupChannelDelete ?? 'Delete Channel'),
        content: Text(
          l10n?.groupChannelDeleteConfirm ??
              'Delete this channel? All messages will be lost.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              context.read<GroupBloc>().add(
                DeleteChannel(
                  parentRoomId: widget.roomId,
                  channelRoomId: channel.roomId,
                ),
              );
            },
            child: Text(
              l10n?.commonDelete ?? 'Delete',
              style: TextStyle(color: AppColors.errorTextOf(context)),
            ),
          ),
        ],
      ),
    );
  }
}
