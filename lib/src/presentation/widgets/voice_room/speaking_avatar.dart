import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../../domain/entities/voice_room_entity.dart';
import '../../../core/theme/app_dimensions.dart';
import '../common/n42_avatar.dart';

/// 说话脉冲动画头像
class SpeakingAvatar extends StatefulWidget {
  final VoiceRoomParticipant participant;
  final double radius;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const SpeakingAvatar({
    super.key,
    required this.participant,
    this.radius = 30,
    this.onTap,
    this.onLongPress,
  });

  static const double _ringSpace = 10;
  static const _nameStyle = TextStyle(
    fontSize: AppFontSize.footnote,
    height: 1.3,
  );

  /// Height of the whole tile, for lazy grids that need a fixed extent.
  static double heightFor(BuildContext context, double radius) =>
      radius * 2 +
      _ringSpace +
      AppDimensions.spacingXS +
      (MediaQuery.textScalerOf(context).scale(_nameStyle.fontSize!) *
              _nameStyle.height!)
          .ceilToDouble() +
      2;

  @override
  State<SpeakingAvatar> createState() => _SpeakingAvatarState();
}

class _SpeakingAvatarState extends State<SpeakingAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    duration: const Duration(milliseconds: 1000),
    vsync: this,
  );
  late final Animation<double> _animation = Tween<double>(
    begin: 1.0,
    end: 1.08,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

  void _syncPulse() {
    if (widget.participant.isSpeaking &&
        !MediaQuery.disableAnimationsOf(context)) {
      if (!_controller.isAnimating) _controller.repeat(reverse: true);
    } else {
      _controller.reset();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPulse();
  }

  @override
  void didUpdateWidget(SpeakingAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.participant.isSpeaking != widget.participant.isSpeaking) {
      _syncPulse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final participant = widget.participant;
    // Listeners are always muted; marking every one of them says nothing.
    final showMuted =
        participant.isMuted && participant.role != VoiceRoomRole.listener;

    final avatar = Container(
      width: widget.radius * 2 + SpeakingAvatar._ringSpace,
      height: widget.radius * 2 + SpeakingAvatar._ringSpace,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: participant.isSpeaking
            ? Border.all(color: AppColors.primaryOf(context), width: 3)
            : null,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          IgnorePointer(
            child: N42Avatar(
              imageUrl: participant.avatarUrl,
              name: participant.displayName,
              size: widget.radius * 2,
              borderRadius: widget.radius,
            ),
          ),
          // 说话/静音指示器：图标与颜色同时变化
          if (participant.isSpeaking)
            _badge(Icons.graphic_eq, AppColors.primaryFillOf(context))
          else if (showMuted)
            _badge(
              Icons.mic_off,
              AppColors.errorFill,
              label: s?.voiceRoomMute ?? 'Mute',
            ),
          // 举手指示器
          if (participant.isHandRaised)
            _badge(
              Icons.back_hand,
              ChatContrast.fillForWhiteText(AppColors.warning),
              label:
                  s?.voiceRoomHandRaised(participant.displayName) ??
                  '${participant.displayName} raised hand',
              top: true,
            ),
        ],
      ),
    );

    return MergeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: Column(
          children: [
            ScaleTransition(scale: _animation, child: avatar),
            const SizedBox(height: AppDimensions.spacingXS),
            Text(
              participant.displayName,
              style: SpeakingAvatar._nameStyle.copyWith(
                color: context.textPrimary,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _badge(IconData icon, Color color, {String? label, bool top = false}) {
    return Positioned(
      top: top ? -2 : null,
      bottom: top ? null : -2,
      right: -2,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: context.pageBackground, width: 2),
        ),
        child: Icon(icon, size: 13, color: Colors.white, semanticLabel: label),
      ),
    );
  }
}
