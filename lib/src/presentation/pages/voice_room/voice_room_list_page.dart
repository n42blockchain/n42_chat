import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/router/routes.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../domain/entities/voice_room_entity.dart';
import '../../../domain/repositories/voice_room_repository.dart';
import '../../../services/voip/voice_room_service.dart';
import '../../blocs/voice_room/voice_room_bloc.dart';
import '../../blocs/voice_room/voice_room_event.dart';
import '../../blocs/voice_room/voice_room_state.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../widgets/common/n42_empty_state.dart';
import '../../widgets/voice_room/voice_room_live_badge.dart';
import 'voice_room_page.dart';

/// 打开语音房间详情并加入房间。
///
/// 列表页可能由 GoRouter 打开，也可能由 Discover 通过 Navigator.push 打开；
/// 两种情况分别使用对应导航方式，避免在无 GoRouter 的上下文中调用 context.push。
void _openVoiceRoom(BuildContext context, String roomId) {
  if (GoRouter.maybeOf(context) != null) {
    context.push(Routes.voiceRoomPath(roomId));
    return;
  }
  Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => BlocProvider<VoiceRoomBloc>(
        create: (_) => VoiceRoomBloc(
          repository: getIt<IVoiceRoomRepository>(),
          voiceRoomService: getIt<VoiceRoomService>(),
        )..add(JoinVoiceRoom(roomId)),
        child: VoiceRoomPage(roomId: roomId),
      ),
    ),
  );
}

/// 活跃语音房间列表页
class VoiceRoomListPage extends StatelessWidget {
  const VoiceRoomListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => VoiceRoomBloc(
        repository: getIt<IVoiceRoomRepository>(),
        voiceRoomService: getIt<VoiceRoomService>(),
      )..add(const LoadActiveVoiceRooms()),
      child: const _VoiceRoomListView(),
    );
  }
}

class _VoiceRoomListView extends StatelessWidget {
  const _VoiceRoomListView();

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: AppBar(title: Text(s?.voiceRoomTitle ?? 'Voice Rooms')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreateDialog(context),
        tooltip: s?.voiceRoomCreate ?? 'Create Voice Room',
        child: const Icon(Icons.add),
      ),
      body: BlocBuilder<VoiceRoomBloc, VoiceRoomState>(
        // The same bloc also ticks a call timer once a room is joined.
        buildWhen: (previous, current) =>
            previous.isLoading != current.isLoading ||
            previous.loadFailed != current.loadFailed ||
            previous.activeRooms != current.activeRooms,
        builder: (context, state) {
          if (state.isLoading && state.activeRooms.isEmpty) {
            return const _VoiceRoomListSkeleton();
          }

          if (state.loadFailed && state.activeRooms.isEmpty) {
            return N42EmptyState.error(
              title: s?.commonLoadFailed ?? 'Failed to load',
              description: state.error,
              buttonText: s?.commonRetry ?? 'Retry',
              onButtonPressed: () => context.read<VoiceRoomBloc>().add(
                const LoadActiveVoiceRooms(),
              ),
            );
          }

          if (state.activeRooms.isEmpty) {
            return N42EmptyState(
              icon: Icons.mic_none,
              title: s?.voiceRoomNoActive ?? 'No active voice rooms',
              iconSize: 64,
            );
          }

          return ListView.builder(
            // Bottom space keeps the last card clear of the create button.
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.spacing,
              AppDimensions.spacingS,
              AppDimensions.spacing,
              96,
            ),
            itemCount: state.activeRooms.length,
            itemBuilder: (context, index) {
              final room = state.activeRooms[index];
              return _VoiceRoomCard(room: room);
            },
          );
        },
      ),
    );
  }

  void _showCreateDialog(BuildContext context) {
    final bloc = context.read<VoiceRoomBloc>();
    showDialog<void>(
      context: context,
      builder: (_) => BlocProvider<VoiceRoomBloc>.value(
        value: bloc,
        child: _CreateVoiceRoomDialog(parentContext: context),
      ),
    );
  }
}

class _CreateVoiceRoomDialog extends StatefulWidget {
  final BuildContext parentContext;

  const _CreateVoiceRoomDialog({required this.parentContext});

  @override
  State<_CreateVoiceRoomDialog> createState() => _CreateVoiceRoomDialogState();
}

class _CreateVoiceRoomDialogState extends State<_CreateVoiceRoomDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _topicController;
  bool _submitStarted = false;
  String? _inlineError;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _topicController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _topicController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);

    return BlocListener<VoiceRoomBloc, VoiceRoomState>(
      listenWhen: (previous, current) {
        if (!_submitStarted) return false;
        return previous.isLoading != current.isLoading ||
            previous.isConnected != current.isConnected ||
            previous.error != current.error;
      },
      listener: (context, state) {
        if (!_submitStarted) return;

        if (state.isConnected && state.room != null) {
          final parentContext = widget.parentContext;
          if (!parentContext.mounted) return;
          Navigator.of(context).pop();
          _openVoiceRoom(parentContext, state.room!.roomId);
          return;
        }

        if (!state.isLoading && state.error != null) {
          setState(() {
            _submitStarted = false;
            _inlineError = state.error;
          });
        }
      },
      child: AlertDialog(
        title: Text(s?.voiceRoomCreate ?? 'Create Voice Room'),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              autofocus: true,
              decoration: InputDecoration(
                labelText: s?.voiceRoomName ?? 'Room name',
              ),
            ),
            const SizedBox(height: AppDimensions.spacingM),
            TextField(
              controller: _topicController,
              decoration: InputDecoration(
                labelText: s?.voiceRoomTopic ?? 'Topic (optional)',
              ),
            ),
            if (_inlineError != null) ...[
              const SizedBox(height: AppDimensions.spacingM),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _inlineError!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: AppFontSize.footnote,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: _submitStarted
                ? null
                : () => Navigator.of(context).pop(),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          BlocBuilder<VoiceRoomBloc, VoiceRoomState>(
            buildWhen: (previous, current) =>
                previous.isLoading != current.isLoading ||
                previous.error != current.error,
            builder: (context, state) {
              final isSubmitting = _submitStarted && state.isLoading;
              return FilledButton(
                onPressed: isSubmitting
                    ? null
                    : () {
                        final name = _nameController.text.trim();
                        if (name.isEmpty) return;

                        setState(() {
                          _submitStarted = true;
                          _inlineError = null;
                        });
                        context.read<VoiceRoomBloc>().add(
                          CreateVoiceRoom(
                            name: name,
                            topic: _topicController.text.trim().isEmpty
                                ? null
                                : _topicController.text.trim(),
                          ),
                        );
                      },
                child: isSubmitting
                    ? const SizedBox(
                        width: AppDimensions.spacing,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(s?.voiceRoomCreate ?? 'Create'),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _VoiceRoomCard extends StatelessWidget {
  final VoiceRoomEntity room;

  const _VoiceRoomCard({required this.room});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final speakerCount = room.speakers.length + room.hosts.length;
    final secondary = TextStyle(
      fontSize: AppFontSize.footnote,
      color: context.textSecondary,
    );
    final radius = BorderRadius.circular(AppDimensions.cardRadius);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.spacingM),
      child: Material(
        type: MaterialType.transparency,
        child: Ink(
          decoration: chatCardDecoration(context),
          child: InkWell(
            borderRadius: radius,
            onTap: () => _openVoiceRoom(context, room.roomId),
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.spacing),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          room.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.headlineSmall.copyWith(
                            color: context.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppDimensions.spacingS),
                      const VoiceRoomLiveBadge(),
                    ],
                  ),
                  if (room.topic != null) ...[
                    const SizedBox(height: AppDimensions.spacingXS),
                    Text(
                      room.topic!,
                      style: secondary,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: AppDimensions.spacingM),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${s?.callParticipantCount(room.participantCount) ?? '${room.participantCount} participants'}'
                          ' · ${s?.voiceRoomSpeakers ?? 'Speakers'} $speakerCount',
                          style: secondary,
                        ),
                      ),
                      const SizedBox(width: AppDimensions.spacingS),
                      Text(
                        s?.voiceRoomJoin ?? 'Join',
                        style: TextStyle(
                          fontSize: AppFontSize.subheadline,
                          color: AppColors.primaryOnTintOf(context),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Placeholder cards with the height of the real ones.
class _VoiceRoomListSkeleton extends StatelessWidget {
  const _VoiceRoomListSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget bar(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.placeholderOf(context.isDarkMode),
        borderRadius: BorderRadius.circular(AppDimensions.radiusS),
      ),
    );

    return Semantics(
      label: S.of(context)?.commonLoading ?? 'Loading...',
      child: ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spacing,
          vertical: AppDimensions.spacingS,
        ),
        itemCount: 6,
        itemBuilder: (context, _) => Container(
          margin: const EdgeInsets.only(bottom: AppDimensions.spacingM),
          padding: const EdgeInsets.all(AppDimensions.spacing),
          decoration: chatCardDecoration(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              bar(180, 18),
              const SizedBox(height: AppDimensions.spacingM),
              bar(240, 12),
              const SizedBox(height: AppDimensions.spacing),
              bar(120, 12),
            ],
          ),
        ),
      ),
    );
  }
}
