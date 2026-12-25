import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/router/routes.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../../domain/entities/voice_room_entity.dart';
import '../../../domain/repositories/voice_room_repository.dart';
import '../../../services/voip/voice_room_service.dart';
import '../../blocs/voice_room/voice_room_bloc.dart';
import '../../blocs/voice_room/voice_room_event.dart';
import '../../blocs/voice_room/voice_room_state.dart';
import '../../widgets/common/dialog_controller_scope.dart';
import '../../widgets/common/n42_app_bar.dart';
import '../../widgets/common/n42_empty_state.dart';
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
      appBar: N42AppBar(title: s?.voiceRoomTitle ?? 'Voice Rooms'),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primaryFillOf(context),
        foregroundColor: Colors.white,
        onPressed: () => _showCreateDialog(context),
        tooltip: s?.voiceRoomCreate ?? 'Create Voice Room',
        child: const Icon(Icons.add),
      ),
      body: BlocBuilder<VoiceRoomBloc, VoiceRoomState>(
        builder: (context, state) {
          if (state.isLoading && state.activeRooms.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.activeRooms.isEmpty) {
            return Center(
              child: N42EmptyState(
                icon: Icons.mic_none,
                title: s?.voiceRoomNoActive ?? 'No active voice rooms',
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spacing,
              vertical: AppDimensions.spacingS,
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
  Widget build(BuildContext context) {
    final s = S.of(context);

    return DialogControllerScope(
      controllers: [_nameController, _topicController],
      child: BlocListener<VoiceRoomBloc, VoiceRoomState>(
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
          backgroundColor: context.surfaceColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
          ),
          title: Text(s?.voiceRoomCreate ?? 'Create Voice Room'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: s?.voiceRoomName ?? 'Room name',
                  border: InputBorder.none,
                ),
              ),
              const SizedBox(height: AppDimensions.spacingM),
              TextField(
                controller: _topicController,
                decoration: InputDecoration(
                  labelText: s?.voiceRoomTopic ?? 'Topic (optional)',
                  border: InputBorder.none,
                ),
              ),
              if (_inlineError != null) ...[
                const SizedBox(height: AppDimensions.spacingM),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _inlineError!,
                    style: TextStyle(
                      color: AppColors.errorTextOf(context),
                      fontSize: 12,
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
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryFillOf(context),
                  ),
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
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: AppDimensions.spacingM),
      decoration: chatCardDecoration(context),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
          onTap: () => _openVoiceRoom(context, room.roomId),
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.spacing),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // 直播标识
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.spacingS,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        // Darkened green keeps the white label at 4.5:1.
                        color: ChatContrast.fillForWhiteText(AppColors.success),
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusS,
                        ),
                      ),
                      child: Text(
                        s?.voiceRoomLive ?? 'LIVE',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.spacingS),
                    Expanded(
                      child: Text(
                        room.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                if (room.topic != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    room.topic!,
                    style: TextStyle(
                      fontSize: 13,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: AppDimensions.spacingM),
                Row(
                  children: [
                    Icon(
                      Icons.people_outline,
                      size: 16,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                    const SizedBox(width: AppDimensions.spacingXS),
                    Text(
                      '${room.participantCount}',
                      style: TextStyle(
                        fontSize: 13,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.6,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.spacing),
                    Icon(
                      Icons.mic,
                      size: 16,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                    const SizedBox(width: AppDimensions.spacingXS),
                    Text(
                      '${room.speakers.length + room.hosts.length}',
                      style: TextStyle(
                        fontSize: 13,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.6,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      s?.voiceRoomJoin ?? 'Join',
                      style: TextStyle(
                        fontSize: 13,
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
    );
  }
}
