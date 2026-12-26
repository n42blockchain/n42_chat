import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../../domain/entities/voice_room_entity.dart';
import '../../blocs/voice_room/voice_room_bloc.dart';
import '../../blocs/voice_room/voice_room_event.dart';
import '../../blocs/voice_room/voice_room_state.dart';
import '../../widgets/common/n42_avatar.dart';
import '../../widgets/common/n42_empty_state.dart';
import '../../widgets/voice_room/participant_grid.dart';
import '../../widgets/voice_room/voice_room_live_badge.dart';
import '../../../core/theme/app_dimensions.dart';

import '../../../core/extensions/context_extension.dart';

/// 语音房间内页面
///
/// 布局：
/// [房间名称] [话题] [...按钮]
/// ─── 主持人 ─── (大头像，说话动画)
/// ─── 发言者 ─── (中等头像，2行网格)
/// ─── 听众 ─── (小头像，4列网格)
/// [举手] [静音/取消静音] [离开]
class VoiceRoomPage extends StatelessWidget {
  final String roomId;

  const VoiceRoomPage({super.key, required this.roomId});

  @override
  Widget build(BuildContext context) {
    return _VoiceRoomView(roomId: roomId);
  }
}

class _VoiceRoomView extends StatelessWidget {
  const _VoiceRoomView({required this.roomId});

  final String roomId;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);

    return MultiBlocListener(
      listeners: [
        BlocListener<VoiceRoomBloc, VoiceRoomState>(
          listenWhen: (previous, current) =>
              previous.isConnected && !current.isConnected,
          listener: (context, state) {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          },
        ),
        BlocListener<VoiceRoomBloc, VoiceRoomState>(
          listenWhen: (previous, current) =>
              previous.error != current.error &&
              current.error != null &&
              current.error!.isNotEmpty,
          listener: (context, state) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(state.error!)));
          },
        ),
      ],
      child: BlocBuilder<VoiceRoomBloc, VoiceRoomState>(
        // The bloc ticks a duration every second that this page does not show.
        buildWhen: (previous, current) =>
            previous.copyWith(duration: current.duration) != current,
        builder: (context, state) {
          final room = state.room;

          if (room == null) {
            return Scaffold(
              appBar: AppBar(scrolledUnderElevation: 0),
              body: Center(
                child: state.isLoading
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(),
                          const SizedBox(height: AppDimensions.spacing),
                          Text(s?.voiceRoomConnecting ?? 'Connecting...'),
                        ],
                      )
                    : N42EmptyState.error(
                        title: s?.ui3VoiceRoomNotFound ?? 'Room not found',
                        description: state.error ?? '',
                        buttonText: s?.commonRetry ?? 'Retry',
                        onButtonPressed: () => context
                            .read<VoiceRoomBloc>()
                            .add(JoinVoiceRoom(roomId)),
                      ),
              ),
            );
          }

          return Scaffold(
            appBar: AppBar(
              scrolledUnderElevation: 0,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    room.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.headlineSmall.copyWith(
                      color: context.textPrimary,
                    ),
                  ),
                  if (room.topic != null)
                    Text(
                      room.topic!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: AppFontSize.footnote,
                        fontWeight: FontWeight.normal,
                        color: context.textSecondary,
                      ),
                    ),
                ],
              ),
              actions: [
                const Padding(
                  padding: EdgeInsets.only(right: AppDimensions.spacing),
                  child: Center(child: VoiceRoomLiveBadge()),
                ),
              ],
            ),
            body: Column(
              children: [
                // 参与者网格
                Expanded(
                  child: ParticipantGrid(
                    room: room,
                    myRole: state.myRole,
                    // Tap mirrors the long-press menu so hosts are not
                    // limited to a hidden gesture.
                    onParticipantTap: state.isHost
                        ? (participant) => _showParticipantOptions(
                            context,
                            participant,
                            state,
                          )
                        : null,
                    onParticipantLongPress: state.isHost
                        ? (participant) => _showParticipantOptions(
                            context,
                            participant,
                            state,
                          )
                        : null,
                  ),
                ),

                // 底部控制栏
                _buildControlBar(context, state),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildControlBar(BuildContext context, VoiceRoomState state) {
    final s = S.of(context);
    final theme = Theme.of(context);

    return Container(
      padding: EdgeInsets.only(
        left: AppDimensions.spacing,
        right: AppDimensions.spacing,
        top: AppDimensions.spacing,
        bottom: AppDimensions.spacing + MediaQuery.of(context).padding.bottom,
      ),
      color: context.surfaceColor,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 举手/放下手（仅听众可见）
          if (state.myRole == VoiceRoomRole.listener)
            _buildControlButton(
              context,
              icon: state.isHandRaised
                  ? Icons.back_hand
                  : Icons.back_hand_outlined,
              label: state.isHandRaised
                  ? (s?.voiceRoomLowerHand ?? 'Lower Hand')
                  : (s?.voiceRoomRaiseHand ?? 'Raise Hand'),
              color: state.isHandRaised ? AppColors.warning : null,
              onTap: () {
                final bloc = context.read<VoiceRoomBloc>();
                if (state.isHandRaised) {
                  bloc.add(const LowerHand());
                } else {
                  bloc.add(const RaiseHand());
                }
              },
            ),

          // 静音/取消静音（发言者和主持人可见）
          if (state.canSpeak)
            _buildControlButton(
              context,
              icon: state.isMuted ? Icons.mic_off : Icons.mic,
              label: state.isMuted
                  ? (s?.voiceRoomUnmute ?? 'Unmute')
                  : (s?.voiceRoomMute ?? 'Mute'),
              color: state.isMuted
                  ? AppColors.error
                  : theme.colorScheme.primary,
              onTap: () {
                context.read<VoiceRoomBloc>().add(const ToggleMute());
              },
            ),

          // 结束房间（仅主持人可见）
          if (state.isHost)
            _buildControlButton(
              context,
              icon: Icons.cancel_outlined,
              label: s?.voiceRoomEnd ?? 'End Room',
              color: AppColors.error,
              onTap: () => _confirmEndRoom(context),
            ),

          // 离开
          _buildControlButton(
            context,
            icon: Icons.exit_to_app,
            label: s?.voiceRoomLeave ?? 'Leave',
            onTap: () {
              context.read<VoiceRoomBloc>().add(const LeaveVoiceRoom());
            },
          ),
        ],
      ),
    );
  }

  Widget _buildControlButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    Color? color,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final effectiveColor = color ?? theme.colorScheme.onSurface;
    // Shade of the accent that reaches 4.5:1 on its 10% tint and on the bar.
    final foreground = ChatContrast.onTint(
      effectiveColor,
      [context.surfaceColor],
      dark: theme.brightness == Brightness.dark,
      alpha: 0.1,
    );

    return Expanded(
      child: MergeSemantics(
        child: GestureDetector(
          onTap: onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Tint on the Material so the pressed ripple is visible.
              Material(
                color: effectiveColor.withValues(alpha: 0.1),
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: onTap,
                  customBorder: const CircleBorder(),
                  child: SizedBox(
                    width: 56,
                    height: 56,
                    child: Icon(icon, color: foreground, size: 24),
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.spacingXS),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: AppFontSize.footnote,
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showParticipantOptions(
    BuildContext context,
    VoiceRoomParticipant participant,
    VoiceRoomState state,
  ) {
    final s = S.of(context);
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: N42Avatar(
                imageUrl: participant.avatarUrl,
                name: participant.displayName,
                size: AppDimensions.avatarSizeChat,
                borderRadius: AppDimensions.avatarSizeChat / 2,
              ),
              title: Text(participant.displayName),
              subtitle: Text(switch (participant.role) {
                VoiceRoomRole.host ||
                VoiceRoomRole.coHost => s?.voiceRoomHost ?? 'Host',
                VoiceRoomRole.speaker => s?.voiceRoomSpeakers ?? 'Speakers',
                VoiceRoomRole.listener => s?.voiceRoomListeners ?? 'Listeners',
              }),
            ),
            if (participant.role == VoiceRoomRole.listener)
              ListTile(
                leading: const Icon(Icons.mic),
                title: Text(s?.voiceRoomApprove ?? 'Approve to speak'),
                onTap: () {
                  context.read<VoiceRoomBloc>().add(
                    ApproveSpeaker(participant.userId),
                  );
                  Navigator.pop(sheetContext);
                },
              ),
            if (participant.role == VoiceRoomRole.speaker)
              ListTile(
                leading: const Icon(Icons.mic_off),
                title: Text(s?.voiceRoomDemote ?? 'Move to listener'),
                onTap: () {
                  context.read<VoiceRoomBloc>().add(
                    DemoteToListener(participant.userId),
                  );
                  Navigator.pop(sheetContext);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _confirmEndRoom(BuildContext context) {
    final s = S.of(context);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: dialogContext.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
        ),
        title: Text(s?.voiceRoomEnd ?? 'End Room'),
        content: Text(
          s?.ui3VoiceRoomEndConfirm ??
              'Are you sure you want to end this voice room?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              MaterialLocalizations.of(dialogContext).cancelButtonLabel,
            ),
          ),
          FilledButton(
            onPressed: () {
              context.read<VoiceRoomBloc>().add(const EndVoiceRoom());
              Navigator.pop(dialogContext);
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.errorFill,
              foregroundColor: Colors.white,
            ),
            child: Text(s?.voiceRoomEnd ?? 'End Room'),
          ),
        ],
      ),
    );
  }
}
