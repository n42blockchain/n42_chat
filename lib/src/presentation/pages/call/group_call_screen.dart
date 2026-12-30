/// 多人视频会议页面
///
/// 支持多人音视频会议，包含网格布局、屏幕共享、参与者管理等功能
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:livekit_client/livekit_client.dart'
    show VideoTrackRenderer, VideoViewFit;
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../services/voip/livekit_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../../core/theme/app_icons.dart';
import '../../widgets/chat/in_call_chat_panel.dart';
import '../../widgets/call/call_enhancement_sheet.dart';
import '../../widgets/common/n42_avatar.dart';
import '../../../core/theme/app_dimensions.dart';

/// 多人会议页面
class GroupCallScreen extends StatefulWidget {
  final LiveKitService liveKitService;
  final String roomName;

  const GroupCallScreen({
    super.key,
    required this.liveKitService,
    required this.roomName,
  });

  @override
  State<GroupCallScreen> createState() => _GroupCallScreenState();
}

class _GroupCallScreenState extends State<GroupCallScreen> {
  MeetingState _state = MeetingState.idle;
  List<MeetingParticipant> _participants = [];
  // Not setState: a tick must only repaint the timer, not the video tiles.
  final _duration = ValueNotifier<Duration>(Duration.zero);

  bool _isMuted = false;
  bool _isVideoEnabled = true;
  bool _isScreenSharing = false;
  bool _showControls = true;
  bool _showParticipantsList = false;

  // 底栏尺寸由这几个常量推导，供参与者名条定位复用——名条曾经用一个估出来的
  // 魔数贴在底栏上方，底栏一改高度就错位。
  static const Duration _controlsFadeDuration = Duration(milliseconds: 200);
  static const double _controlButtonCircleSize = 46;
  static const double _controlButtonGap = 6;
  static const double _controlButtonLabelHeight = 15;
  static const double _bottomBarVerticalPadding = 16;
  static const double _topBarHeight = 64;
  static const double _tileGap = 8;

  double get _scaledLabelHeight =>
      MediaQuery.textScalerOf(context).scale(_controlButtonLabelHeight);
  double get _bottomBarHeight =>
      _bottomBarVerticalPadding * 2 +
      _controlButtonCircleSize +
      _controlButtonGap +
      _scaledLabelHeight;

  /// Area between the two control bars. Constant, so tiles do not jump when
  /// the bars fade.
  EdgeInsets get _stagePadding =>
      MediaQuery.paddingOf(context) +
      EdgeInsets.fromLTRB(_tileGap, _topBarHeight, _tileGap, _bottomBarHeight);

  // 当前焦点参与者（全屏显示）
  String? _focusedParticipantId;

  Timer? _hideControlsTimer;

  late final LiveKitCallEnhancementController _enhancementController;

  // 保存原始回调以在 dispose 时恢复
  void Function(MeetingState)? _previousOnStateChanged;
  void Function(List<MeetingParticipant>)? _previousOnParticipantsChanged;
  void Function(Duration)? _previousOnDurationUpdate;
  void Function(MeetingErrorType, [String?])? _previousOnError;

  @override
  void initState() {
    super.initState();

    WakelockPlus.enable();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    // 保存原始回调
    _previousOnStateChanged = widget.liveKitService.onStateChanged;
    _previousOnParticipantsChanged =
        widget.liveKitService.onParticipantsChanged;
    _previousOnDurationUpdate = widget.liveKitService.onDurationUpdate;
    _previousOnError = widget.liveKitService.onError;

    // 监听状态
    widget.liveKitService.onStateChanged = _onStateChanged;
    widget.liveKitService.onParticipantsChanged = _onParticipantsChanged;
    widget.liveKitService.onDurationUpdate = _onDurationUpdate;
    widget.liveKitService.onError = _onError;

    _enhancementController = LiveKitCallEnhancementController(
      widget.liveKitService,
    );

    _state = widget.liveKitService.state;
    _participants = widget.liveKitService.participants;
    _syncControlsFromService();

    _startHideControlsTimer();
  }

  @override
  void dispose() {
    // 恢复原始回调而非置 null
    widget.liveKitService.onStateChanged = _previousOnStateChanged;
    widget.liveKitService.onParticipantsChanged =
        _previousOnParticipantsChanged;
    widget.liveKitService.onDurationUpdate = _previousOnDurationUpdate;
    widget.liveKitService.onError = _previousOnError;
    _hideControlsTimer?.cancel();
    _duration.dispose();
    WakelockPlus.disable();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _onStateChanged(MeetingState state) {
    if (!mounted) return;
    setState(() {
      _state = state;
      _syncControlsFromService();
    });

    if (state == MeetingState.disconnected || state == MeetingState.failed) {
      // Close this page only, not a sheet or dialog opened above it.
      final route = ModalRoute.of(context);
      Future.delayed(const Duration(seconds: 2), () {
        if (!mounted || route == null || !route.isActive) return;
        final navigator = Navigator.of(context);
        if (route.isCurrent) {
          navigator.pop();
        } else {
          navigator.removeRoute(route);
        }
      });
    }
  }

  void _onParticipantsChanged(List<MeetingParticipant> participants) {
    if (!mounted) return;
    setState(() {
      _participants = participants;
    });
  }

  void _onDurationUpdate(Duration duration) {
    if (!mounted) return;
    _duration.value = duration;
  }

  void _onError(MeetingErrorType type, [String? details]) {
    if (mounted) {
      final s = S.of(context);
      final errorDetails = details ?? '';
      String message;
      switch (type) {
        case MeetingErrorType.serverNotConfigured:
          message = s?.callLivekitNotConfigured ?? 'LiveKit not configured';
        case MeetingErrorType.joinFailed:
          message =
              s?.callJoinMeetingFailed(errorDetails) ??
              'Failed to join meeting';
        case MeetingErrorType.screenShareFailed:
          message =
              s?.callScreenShareFailed(errorDetails) ?? 'Screen share failed';
        case MeetingErrorType.connectionLost:
          message = s?.commonConnectionFailed ?? 'Connection failed';
        case MeetingErrorType.unknown:
          message = details ?? (s?.qrcodeUnknownError ?? 'Unknown error');
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppColors.errorFill),
      );
    }
  }

  void _startHideControlsTimer() {
    _hideControlsTimer?.cancel();
    _hideControlsTimer = Timer(const Duration(seconds: 5), () {
      if (mounted && _state == MeetingState.connected) {
        setState(() {
          _showControls = false;
        });
      }
    });
  }

  void _toggleControls() {
    setState(() {
      _showControls = !_showControls;
    });
    if (_showControls) {
      _startHideControlsTimer();
    }
  }

  void _syncControlsFromService() {
    _isMuted = widget.liveKitService.isMuted;
    _isVideoEnabled = widget.liveKitService.isVideoEnabled;
    _isScreenSharing = widget.liveKitService.isScreenSharing;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _toggleControls,
        child: Stack(
          children: [
            // 屏幕共享时整屏让给共享内容，下面的网格不再渲染
            if (_hasScreenShare)
              _buildScreenShareOverlay()
            else
              _buildVideoGrid(),

            // 顶部栏
            _buildTopBar(),

            // 底部控制栏
            _buildBottomBar(),

            // Invisible controls must not receive taps. This overlay restores
            // them without passing the gesture through to the video surface.
            if (!_showControls)
              Positioned.fill(
                child: GestureDetector(
                  key: const ValueKey('group-call-controls-restore-layer'),
                  behavior: HitTestBehavior.opaque,
                  onTap: _toggleControls,
                  // 恢复层盖住整屏，瓦片上的双击聚焦/退出聚焦会被它一并吞掉，
                  // 这里把双击语义转回去，否则控制栏隐藏时双击就是失效的。
                  onDoubleTap: _focusedParticipantId == null
                      ? null
                      : () => setState(() => _focusedParticipantId = null),
                  child: const SizedBox.expand(),
                ),
              ),

            // 参与者列表
            if (_showParticipantsList) _buildParticipantsList(),

            // 连接中状态
            if (_state == MeetingState.connecting) _buildConnectingOverlay(),
          ],
        ),
      ),
    );
  }

  bool get _hasScreenShare {
    return _participants.any((p) => p.isScreenSharing);
  }

  Widget _buildVideoGrid() {
    final visibleParticipants = List<MeetingParticipant>.from(_participants);

    if (visibleParticipants.isEmpty) {
      return Container(
        color: Colors.black,
        padding: const EdgeInsets.all(AppDimensions.spacingXXL),
        child: Center(
          child: Text(
            S.of(context)?.callWaitingForParticipants ??
                'Waiting for participants to join...',
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: AppFontSize.body,
              height: 1.4,
            ),
          ),
        ),
      );
    }

    // 焦点模式：一个大视频 + 小视频条
    final focusedParticipant = visibleParticipants
        .where((p) => p.id == _focusedParticipantId)
        .firstOrNull;
    if (focusedParticipant != null) {
      return _buildFocusedLayout(visibleParticipants, focusedParticipant);
    }

    if (visibleParticipants.length == 1) {
      return SizedBox.expand(
        child: _buildParticipantTile(
          visibleParticipants.single,
          fullScreen: true,
        ),
      );
    }

    // 网格布局：人少时铺满上下控制栏之间的空间，人多时滚动，
    // 只有可见的画面会被渲染。
    final padding = _stagePadding;
    final size = padding.deflateSize(MediaQuery.sizeOf(context));
    final landscape = size.width > size.height;
    final columns = _getGridColumns(visibleParticipants.length, landscape);
    final rows = (visibleParticipants.length / columns).ceil();
    final tileWidth = (size.width - _tileGap * (columns - 1)) / columns;
    final tileHeight = math.max(
      (size.height - _tileGap * (rows - 1)) / rows,
      tileWidth * 0.75,
    );

    return GridView.builder(
      padding: padding,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisExtent: tileHeight,
        crossAxisSpacing: _tileGap,
        mainAxisSpacing: _tileGap,
      ),
      itemCount: visibleParticipants.length,
      itemBuilder: (context, index) {
        return _buildParticipantTile(visibleParticipants[index]);
      },
    );
  }

  Widget _buildFocusedLayout(
    List<MeetingParticipant> participants,
    MeetingParticipant focusedParticipant,
  ) {
    final others = participants
        .where((p) => p.id != focusedParticipant.id)
        .toList();

    return Padding(
      padding: _stagePadding,
      child: Column(
        children: [
          // 焦点视频
          Expanded(child: _buildParticipantTile(focusedParticipant)),

          // 其他参与者横向列表
          if (others.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: _tileGap),
              child: SizedBox(
                height: 112,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: others.length,
                  separatorBuilder: (_, _) => const SizedBox(width: _tileGap),
                  itemBuilder: (context, index) {
                    return SizedBox(
                      width: 120,
                      child: _buildParticipantTile(
                        others[index],
                        compact: true,
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildParticipantTile(
    MeetingParticipant participant, {
    bool compact = false,
    bool fullScreen = false,
  }) {
    final isFocused = participant.id == _focusedParticipantId;
    return GestureDetector(
      key: ValueKey('group-call-participant-${participant.id}'),
      behavior: HitTestBehavior.opaque,
      onTap: _toggleControls,
      onDoubleTap: () {
        setState(() {
          _focusedParticipantId = isFocused ? null : participant.id;
        });
      },
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.surfaceDark,
          borderRadius: fullScreen
              ? null
              : BorderRadius.circular(AppDimensions.radiusL),
        ),
        foregroundDecoration: participant.isSpeaking
            ? BoxDecoration(
                borderRadius: fullScreen
                    ? null
                    : BorderRadius.circular(AppDimensions.radiusL),
                border: Border.all(
                  color: AppColors.primaryOf(context),
                  width: 3,
                ),
              )
            : null,
        child: Stack(
          children: [
            // 视频
            if (participant.isVideoEnabled && participant.videoTrack != null)
              Positioned.fill(
                child: VideoTrackRenderer(
                  participant.videoTrack!,
                  fit: VideoViewFit.cover,
                ),
              )
            else
              // 无视频时显示头像
              Positioned.fill(
                child: Center(
                  child: N42Avatar(
                    name: participant.name,
                    imageUrl: participant.avatarUrl,
                    size: compact ? 40 : 80,
                    borderRadius: compact ? 20 : 40,
                  ),
                ),
              ),

            // 名称和状态
            AnimatedPositioned(
              // 与底栏同步渐变，否则底栏 200ms 淡出期间名条位置会瞬跳。
              duration: _controlsFadeDuration,
              curve: Curves.easeOut,
              left: 8,
              bottom: _showControls && fullScreen
                  ? MediaQuery.of(context).padding.bottom + _bottomBarHeight + 8
                  : 8,
              right: 8,
              child: Row(
                children: [
                  // 静音图标
                  // 静音/说话都有图标，不只靠边框颜色区分
                  if (participant.isMuted || participant.isSpeaking) ...[
                    Container(
                      padding: const EdgeInsets.all(AppDimensions.spacingXS),
                      decoration: BoxDecoration(
                        color: participant.isMuted
                            ? AppColors.errorFill
                            : AppColors.primaryFillOf(context),
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusM,
                        ),
                      ),
                      child: Icon(
                        participant.isMuted ? Icons.mic_off : Icons.graphic_eq,
                        color: Colors.white,
                        size: 14,
                      ),
                    ),
                    const SizedBox(width: AppDimensions.spacingXS),
                  ],

                  // 名称
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.spacingS,
                        vertical: AppDimensions.spacingXS,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusM,
                        ),
                      ),
                      child: Text(
                        participant.isLocal
                            ? (S
                                      .of(context)
                                      ?.callParticipantMe(participant.name) ??
                                  '${participant.name} (Me)')
                            : participant.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: AppFontSize.footnote,
                          height: 1.3,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 屏幕共享标识
            if (participant.isScreenSharing)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.spacingS,
                    vertical: AppDimensions.spacingXS,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryFillOf(context),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.screen_share,
                        color: Colors.white,
                        size: 14,
                      ),
                      const SizedBox(width: AppDimensions.spacingXS),
                      Text(
                        S.of(context)?.callSharingLabel ?? 'Sharing',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: AppFontSize.footnote,
                          height: 1.3,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildScreenShareOverlay() {
    final sharer = _participants.firstWhere(
      (p) => p.isScreenSharing,
      orElse: () => _participants.first,
    );

    return Positioned.fill(
      child: Container(
        color: Colors.black,
        child: Stack(
          children: [
            // 屏幕共享内容
            if (sharer.screenTrack != null)
              Positioned.fill(
                child: VideoTrackRenderer(
                  sharer.screenTrack!,
                  fit: VideoViewFit.contain,
                ),
              ),

            // 共享者信息
            Positioned(
              top: MediaQuery.of(context).padding.top + _topBarHeight,
              left: 16,
              right: 16,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.spacingM,
                    vertical: AppDimensions.spacingS,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.screen_share,
                        color: Colors.white,
                        size: 18,
                      ),
                      const SizedBox(width: AppDimensions.spacingS),
                      Flexible(
                        child: Text(
                          S.of(context)?.callScreenSharingBy(sharer.name) ??
                              '${sharer.name} is sharing screen',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: AppFontSize.subheadline,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // 小视频窗口（右下角）
            Positioned(
              bottom: _stagePadding.bottom + _tileGap,
              right: 16,
              child: SizedBox(
                width: 120,
                height: 80,
                child: _buildParticipantTile(sharer, compact: true),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: IgnorePointer(
        ignoring: !_showControls,
        child: AnimatedOpacity(
          opacity: _showControls ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 200),
          child: Container(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 8,
              left: 16,
              right: 16,
              bottom: 8,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.7),
                  Colors.transparent,
                ],
              ),
            ),
            child: Row(
              children: [
                // 返回按钮
                IconButton(
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: Colors.white,
                  ),
                  tooltip: S.of(context)?.a11yBack ?? 'Back',
                  onPressed: () => _showLeaveDialog(),
                ),

                // 房间信息
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.roomName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: AppFontSize.body,
                          height: 1.3,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              S
                                      .of(context)
                                      ?.callParticipantCount(
                                        _participants.length,
                                      ) ??
                                  '${_participants.length} participants',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: AppFontSize.footnote,
                                height: 1.3,
                              ),
                            ),
                          ),
                          const Text(
                            ' · ',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: AppFontSize.footnote,
                              height: 1.3,
                            ),
                          ),
                          ValueListenableBuilder<Duration>(
                            valueListenable: _duration,
                            builder: (context, duration, _) => Text(
                              _formatDuration(duration),
                              maxLines: 1,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: AppFontSize.footnote,
                                height: 1.3,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // 切换布局
                IconButton(
                  icon: Icon(
                    _focusedParticipantId != null
                        ? Icons.grid_view
                        : Icons.fullscreen,
                    color: Colors.white,
                  ),
                  tooltip: _focusedParticipantId != null
                      ? (S.of(context)?.a11yCallGridView ?? 'Grid view')
                      : (S.of(context)?.a11yCallFocusView ?? 'Focus view'),
                  onPressed: () {
                    setState(() {
                      if (_focusedParticipantId != null) {
                        _focusedParticipantId = null;
                      } else if (_participants.isNotEmpty) {
                        _focusedParticipantId = _participants.first.id;
                      }
                    });
                  },
                ),

                if (_state == MeetingState.connected)
                  IconButton(
                    icon: const Icon(Icons.tune, color: Colors.white),
                    tooltip:
                        S.of(context)?.ui3CallMeetingTools ?? 'Meeting tools',
                    onPressed: _openCallEnhancementTools,
                  ),

                // 参与者列表
                IconButton(
                  icon: const Icon(Icons.people, color: Colors.white),
                  tooltip:
                      S.of(context)?.callParticipantsLabel ?? 'Participants',
                  onPressed: () {
                    setState(() {
                      _showParticipantsList = !_showParticipantsList;
                    });
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: IgnorePointer(
        ignoring: !_showControls,
        child: AnimatedOpacity(
          opacity: _showControls ? 1.0 : 0.0,
          duration: _controlsFadeDuration,
          child: Container(
            padding: EdgeInsets.only(
              top: _bottomBarVerticalPadding,
              bottom:
                  MediaQuery.of(context).padding.bottom +
                  _bottomBarVerticalPadding,
              left: 12,
              right: 12,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.8),
                  Colors.transparent,
                ],
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // 静音
                Expanded(
                  child: _buildControlButton(
                    icon: _isMuted ? Icons.mic_off : Icons.mic,
                    label: _isMuted
                        ? (S.of(context)?.callUnmuteLabel ?? 'Unmute')
                        : (S.of(context)?.callMuteLabel ?? 'Mute'),
                    isActive: _isMuted,
                    activeColor: AppColors.error,
                    onPressed: _toggleMute,
                  ),
                ),

                // 视频
                Expanded(
                  child: _buildControlButton(
                    icon: _isVideoEnabled ? Icons.videocam : Icons.videocam_off,
                    label: _isVideoEnabled
                        ? (S.of(context)?.callTurnOffVideo ?? 'Turn off video')
                        : (S.of(context)?.callTurnOnVideo ?? 'Turn on video'),
                    isActive: !_isVideoEnabled,
                    activeColor: AppColors.error,
                    onPressed: _toggleVideo,
                  ),
                ),

                // 屏幕共享
                Expanded(
                  child: _buildControlButton(
                    icon: Icons.screen_share,
                    label: _isScreenSharing
                        ? (S.of(context)?.callStopSharing ?? 'Stop sharing')
                        : (S.of(context)?.callShareScreen ?? 'Share screen'),
                    isActive: _isScreenSharing,
                    activeColor: AppColors.primaryOf(context),
                    onPressed: _toggleScreenShare,
                  ),
                ),

                // 通话中聊天
                Expanded(
                  child: _buildControlButton(
                    icon: Icons.chat_bubble_outline,
                    label: S.of(context)?.callChatLabel ?? 'Chat',
                    onPressed: _openInCallChat,
                  ),
                ),

                // 切换摄像头
                Expanded(
                  child: _buildControlButton(
                    icon: Icons.cameraswitch,
                    label: S.of(context)?.callSwitchCameraLabel ?? 'Switch',
                    onPressed: _switchCamera,
                  ),
                ),

                // 离开
                Expanded(
                  child: _buildControlButton(
                    icon: Icons.call_end,
                    label: S.of(context)?.callLeaveLabel ?? 'Leave',
                    backgroundColor: AppColors.error,
                    onPressed: _showLeaveDialog,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    bool isActive = false,
    Color? activeColor,
    Color? backgroundColor,
    VoidCallback? onPressed,
  }) {
    return Semantics(
      button: true,
      label: label,
      onTap: onPressed,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Fill on the Material so the pressed ripple stays visible.
                Material(
                  color:
                      backgroundColor ??
                      (isActive
                          ? (activeColor ?? Colors.white)
                          : Colors.white.withValues(alpha: 0.2)),
                  shape: const CircleBorder(),
                  child: InkWell(
                    onTap: onPressed,
                    customBorder: const CircleBorder(),
                    child: SizedBox(
                      width: _controlButtonCircleSize,
                      height: _controlButtonCircleSize,
                      child: Icon(icon, color: Colors.white, size: 23),
                    ),
                  ),
                ),
                const SizedBox(height: _controlButtonGap),
                SizedBox(
                  width: double.infinity,
                  height: _scaledLabelHeight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: AppFontSize.caption2,
                        height: 1.3,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildParticipantsList() {
    return Positioned(
      right: 0,
      top: 0,
      bottom: 0,
      width: 280,
      child: Material(
        color: AppColors.surfaceDark,
        child: Column(
          children: [
            // 标题栏
            Padding(
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 16,
                left: 16,
                right: 8,
                bottom: 8,
              ),
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      S.of(context)?.callParticipantsLabel ?? 'Participants',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: AppFontSize.body,
                        height: 1.3,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppDimensions.spacingS),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.spacingS,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryOf(context)
                          .withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusL,
                      ),
                    ),
                    child: Text(
                      '${_participants.length}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        // Panel is always near-black: lift the brand shade
                        // to 4.5:1 on its 20% tint.
                        color: ChatContrast.onTint(
                          AppColors.primaryOf(context),
                          const [Colors.black],
                          dark: true,
                          alpha: 0.2,
                        ),
                        fontSize: AppFontSize.footnote,
                        height: 1.3,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(
                      AppIcons.close,
                      color: Colors.white,
                      size: 22,
                    ),
                    tooltip: MaterialLocalizations.of(context)
                        .closeButtonTooltip,
                    onPressed: () {
                      setState(() {
                        _showParticipantsList = false;
                      });
                    },
                  ),
                ],
              ),
            ),

            // 参与者列表
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(
                  vertical: AppDimensions.spacingS,
                ),
                itemCount: _participants.length,
                itemBuilder: (context, index) {
                  final participant = _participants[index];
                  return _buildParticipantListItem(participant);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildParticipantListItem(MeetingParticipant participant) {
    return ListTile(
      leading: N42Avatar(
        name: participant.name,
        imageUrl: participant.avatarUrl,
        size: 40,
        borderRadius: 20,
      ),
      title: Text(
        participant.isLocal
            ? (S.of(context)?.callParticipantMe(participant.name) ??
                  '${participant.name} (Me)')
            : participant.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white,
          fontSize: AppFontSize.callout,
          height: 1.3,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (participant.isMuted)
            const Icon(Icons.mic_off, color: AppColors.error, size: 18),
          if (!participant.isVideoEnabled)
            const Padding(
              padding: EdgeInsets.only(left: AppDimensions.spacingS),
              child: Icon(Icons.videocam_off, color: AppColors.error, size: 18),
            ),
          if (participant.isScreenSharing)
            Padding(
              padding: const EdgeInsets.only(left: AppDimensions.spacingS),
              child: Icon(
                Icons.screen_share,
                color: AppColors.primaryOf(context),
                size: 18,
              ),
            ),
        ],
      ),
      onTap: () {
        setState(() {
          _focusedParticipantId = participant.id;
          _showParticipantsList = false;
        });
      },
    );
  }

  Widget _buildConnectingOverlay() {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.8),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: AppColors.primaryOf(context)),
              const SizedBox(height: AppDimensions.spacingXL),
              Text(
                S.of(context)?.callJoiningMeeting ?? 'Joining meeting...',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: AppFontSize.body,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  int _getGridColumns(int count, bool landscape) {
    if (landscape) return count <= 4 ? count : 4;
    if (count <= 2) return 1;
    return count <= 8 ? 2 : 3;
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    final seconds = duration.inSeconds % 60;

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:'
          '${minutes.toString().padLeft(2, '0')}:'
          '${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  void _toggleMute() async {
    await widget.liveKitService.toggleMicrophone();
    if (!mounted) return;
    setState(() {
      _syncControlsFromService();
    });
  }

  void _toggleVideo() async {
    await widget.liveKitService.toggleCamera();
    if (!mounted) return;
    setState(() {
      _syncControlsFromService();
    });
  }

  void _toggleScreenShare() async {
    await widget.liveKitService.toggleScreenShare();
    if (!mounted) return;
    setState(() {
      _syncControlsFromService();
    });
  }

  void _openInCallChat() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => InCallChatPanel(liveKitService: widget.liveKitService),
    );
  }

  void _switchCamera() {
    widget.liveKitService.switchCamera();
  }

  Future<void> _openCallEnhancementTools() async {
    await showCallEnhancementSheet(
      context: context,
      controller: _enhancementController,
      title: S.of(context)?.ui3CallMeetingTools ?? 'Meeting tools',
      onChanged: () {
        if (!mounted) return;
        setState(() {
          _syncControlsFromService();
        });
      },
    );
  }

  void _showLeaveDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(S.of(context)?.callLeaveMeeting ?? 'Leave Meeting'),
        content: Text(
          S.of(context)?.callLeaveMeetingConfirm ??
              'Are you sure you want to leave the meeting?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _leaveMeeting();
            },
            style: TextButton.styleFrom(
              foregroundColor: ChatContrast.onTint(
                AppColors.error,
                [Theme.of(ctx).colorScheme.surface],
                dark: Theme.of(ctx).brightness == Brightness.dark,
                alpha: 0,
              ),
            ),
            child: Text(S.of(context)?.callLeaveLabel ?? 'Leave'),
          ),
        ],
      ),
    );
  }

  void _leaveMeeting() {
    widget.liveKitService.leaveMeeting();
    Navigator.of(context).pop();
  }
}
