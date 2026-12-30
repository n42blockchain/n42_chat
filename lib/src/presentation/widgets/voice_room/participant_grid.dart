import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../domain/entities/voice_room_entity.dart';
import 'speaking_avatar.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';

/// 按角色分区的参与者网格
class ParticipantGrid extends StatelessWidget {
  final VoiceRoomEntity room;
  final VoiceRoomRole myRole;
  final void Function(VoiceRoomParticipant participant)? onParticipantTap;
  final void Function(VoiceRoomParticipant participant)? onParticipantLongPress;

  const ParticipantGrid({
    super.key,
    required this.room,
    this.myRole = VoiceRoomRole.listener,
    this.onParticipantTap,
    this.onParticipantLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    // Raised hands first: the grid is lazy and hosts must not have to hunt.
    final listeners = room.listeners;
    final orderedListeners = [
      ...listeners.where((p) => p.isHandRaised),
      ...listeners.where((p) => !p.isHandRaised),
    ];

    return CustomScrollView(
      slivers: [
        // 主持人区
        if (room.hosts.isNotEmpty) ...[
          _buildSectionHeader(context, s?.voiceRoomHost ?? 'Host'),
          _buildGrid(context, room.hosts, crossAxisCount: 3, avatarRadius: 36),
        ],

        // 发言者区
        if (room.speakers.isNotEmpty) ...[
          _buildSectionHeader(context, s?.voiceRoomSpeakers ?? 'Speakers'),
          _buildGrid(
            context,
            room.speakers,
            crossAxisCount: 3,
            avatarRadius: 32,
          ),
        ],

        // 听众区
        if (orderedListeners.isNotEmpty) ...[
          _buildSectionHeader(
            context,
            '${s?.voiceRoomListeners ?? 'Listeners'} (${orderedListeners.length})',
          ),
          _buildGrid(
            context,
            orderedListeners,
            crossAxisCount: 4,
            avatarRadius: 26,
          ),
        ],
        const SliverPadding(
          padding: EdgeInsets.only(bottom: AppDimensions.spacingXL),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppDimensions.spacing,
          AppDimensions.spacingXL,
          AppDimensions.spacing,
          AppDimensions.spacingM,
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: AppFontSize.subheadline,
            fontWeight: FontWeight.w600,
            color: context.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildGrid(
    BuildContext context,
    List<VoiceRoomParticipant> participants, {
    required int crossAxisCount,
    required double avatarRadius,
  }) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.spacing),
      sliver: SliverGrid.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          mainAxisExtent: SpeakingAvatar.heightFor(context, avatarRadius),
          crossAxisSpacing: AppDimensions.spacingS,
          mainAxisSpacing: AppDimensions.spacingM,
        ),
        itemCount: participants.length,
        itemBuilder: (context, index) {
          final participant = participants[index];
          return SpeakingAvatar(
            key: ValueKey(participant.userId),
            participant: participant,
            radius: avatarRadius,
            onTap: onParticipantTap != null
                ? () => onParticipantTap!(participant)
                : null,
            onLongPress: onParticipantLongPress != null
                ? () => onParticipantLongPress!(participant)
                : null,
          );
        },
      ),
    );
  }
}
