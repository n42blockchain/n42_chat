import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/room_metadata_utils.dart';
import '../../../domain/entities/channel_entity.dart';
import '../../blocs/group/group_bloc.dart';
import '../../blocs/group/group_event.dart';
import '../../blocs/group/group_state.dart';
import '../../helpers/bloc_message_helper.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/me_style_widgets.dart';
import '../../widgets/community/community_parts.dart';
import 'group_channels_page.dart';
import 'channel_editor_sheet.dart';
import '../../../n42_chat.dart';
import '../../../core/theme/app_dimensions.dart';

/// 群话题列表页面（用户视角，Telegram Topics 风格）
///
/// 展示群内所有话题频道，支持点击进入对应话题聊天。
/// 管理员可从此页进入频道管理（[GroupChannelsPage]）和新建话题。
class GroupTopicsPage extends StatefulWidget {
  final String roomId;

  const GroupTopicsPage({super.key, required this.roomId});

  @override
  State<GroupTopicsPage> createState() => _GroupTopicsPageState();
}

class _GroupTopicsPageState extends State<GroupTopicsPage> {
  late GroupBloc _groupBloc;

  @override
  void initState() {
    super.initState();
    _groupBloc = getIt<GroupBloc>()
      ..add(LoadGroupDetails(widget.roomId))
      ..add(LoadChannels(widget.roomId));
  }

  @override
  void dispose() {
    _groupBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<GroupBloc>.value(
      value: _groupBloc,
      child: _GroupTopicsBody(roomId: widget.roomId),
    );
  }
}

class _GroupTopicsBody extends StatelessWidget {
  final String roomId;

  const _GroupTopicsBody({required this.roomId});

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
        // A failed first load has its own full-page state.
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
          backgroundColor: context.pageBackground,
          appBar: N42AppBar(
            title: l10n?.groupTopics ?? 'Topics',
            actions: [
              if (canManage)
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => BlocProvider.value(
                        value: context.read<GroupBloc>(),
                        child: GroupChannelsPage(roomId: roomId),
                      ),
                    ),
                  ),
                  child: Text(
                    l10n?.commonEdit ?? 'Edit',
                    style: TextStyle(color: AppColors.primaryOf(context)),
                  ),
                ),
            ],
          ),
          body: Column(
            children: [
              Expanded(child: _buildList(context, state)),
              if (canManage)
                CommunityBottomBar(
                  child: N42Button.primary(
                    text: l10n?.groupChannelCreate ?? 'New Topic',
                    size: N42ButtonSize.large,
                    onPressed: () => _showCreateTopicSheet(context),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildList(BuildContext context, GroupState state) {
    final l10n = S.of(context);
    if (state.channels.isEmpty) {
      if (state.isLoading) return const CommunityListSkeleton();
      if (state.status == GroupStatus.error) {
        return CommunityErrorState(
          onRetry: () => context.read<GroupBloc>()
            ..add(LoadGroupDetails(roomId))
            ..add(LoadChannels(roomId)),
        );
      }
    }

    // 分区：置顶（order == 0 或名称含 announcement）+ 普通
    final pinned = <ChannelEntity>[];
    final regular = <ChannelEntity>[];
    for (final channel in state.channels) {
      final isPinned =
          channel.order == 0 || channel.name.toLowerCase().contains('announce');
      (isPinned ? pinned : regular).add(channel);
    }
    regular.sort((a, b) => a.order.compareTo(b.order));
    final regularByCategory = <String?, List<ChannelEntity>>{};
    for (final channel in regular) {
      regularByCategory
          .putIfAbsent(normalizeChannelCategory(channel.category), () => [])
          .add(channel);
    }

    List<Widget> section(
      String title,
      List<ChannelEntity> channels, {
      IconData icon = Icons.tag,
    }) => [
      SliverToBoxAdapter(child: CommunitySectionTitle(title)),
      CommunitySliverCard(
        itemCount: channels.length,
        itemBuilder: (context, index) =>
            _buildTopicTile(context, channels[index], icon),
      ),
    ];

    return CustomScrollView(
      slivers: [
        if (pinned.isNotEmpty)
          ...section(
            l10n?.groupChannels ?? 'Pinned',
            pinned,
            icon: Icons.campaign_outlined,
          ),
        // 始终插入 General 条目作为父房间入口
        ...section(l10n?.ui3GeneralTopic ?? 'General', [
          ChannelEntity.general(roomId),
        ], icon: Icons.forum_outlined),
        for (final entry in regularByCategory.entries)
          ...section(entry.key ?? (l10n?.groupTopics ?? 'Topics'), entry.value),
        const SliverToBoxAdapter(
          child: SizedBox(height: AppDimensions.spacingXL),
        ),
      ],
    );
  }

  Widget _buildTopicTile(
    BuildContext context,
    ChannelEntity channel,
    IconData icon,
  ) {
    return CommunityRow(
      leading: meIconBox(context, icon),
      title: channel.roomId == roomId
          ? S.of(context)?.ui3GeneralTopic ?? channel.name
          : channel.name,
      subtitle: channel.lastMessage?.content ?? channel.topic,
      trailing: channel.unreadCount > 0
          ? CommunityUnreadBadge(channel.unreadCount)
          : null,
      showChevron: true,
      onTap: () => N42Chat.openConversation(channel.roomId, context: context),
    );
  }

  void _showCreateTopicSheet(BuildContext context) {
    final l10n = S.of(context);
    showChannelEditorSheet(
      context,
      title: l10n?.groupChannelCreate ?? 'New Topic',
      confirmLabel: l10n?.commonConfirm ?? 'Create',
    ).then((draft) {
      if (!context.mounted || draft == null) {
        return;
      }
      context.read<GroupBloc>().add(
        CreateChannel(
          parentRoomId: roomId,
          name: draft.name,
          topic: draft.topic,
          category: draft.category,
        ),
      );
    });
  }
}
