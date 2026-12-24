/// 1对1 语音/视频通话页面
///
/// 微信风格的通话界面，支持语音通话和视频通话
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../../services/voip/call_manager.dart';
import '../../../services/voip/webrtc_service.dart';
import '../../widgets/call/call_enhancement_sheet.dart';
import '../../widgets/common/n42_avatar.dart';
import '../../widgets/common/n42_tap_area.dart';
import '../../../core/utils/debug_log.dart';
import '../../../core/theme/app_dimensions.dart';

/// 通话页面
class CallScreen extends StatefulWidget {
  final WebRTCService webRTCService;
  final CallSession? session;
  final bool isIncoming;

  const CallScreen({
    super.key,
    required this.webRTCService,
    this.session,
    this.isIncoming = false,
  });

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  CallState _state = CallState.idle;
  // Not setState: a tick must only repaint the timer, not the video.
  final _duration = ValueNotifier<Duration>(Duration.zero);
  bool _isMuted = false;
  bool _isVideoEnabled = true;
  bool _isSpeakerOn = false;
  bool _showControls = true;

  Timer? _hideControlsTimer;

  // 保存 session 信息（防止挂断后 webRTCService 的 session 被清除）
  CallSession? _cachedSession;

  late final WebRTCCallEnhancementController _enhancementController;

  // 保存原来的回调（用于 dispose 时恢复）
  void Function(CallState)? _originalStateCallback;
  void Function(Duration)? _originalDurationCallback;
  void Function(String)? _originalErrorCallback;

  // 通话页面始终黑底；_bgColor 略浅给镜头预览容器边界。
  static const Color _bgColor = Color(0xFF181818);
  static const Color _controlBgColor = AppColors.dividerDark;
  static const Color _controlActiveBgColor = Colors.white;
  static const Color _hangupColor = AppColors.error;
  static final Color _answerColor = ChatContrast.fillForWhiteText(
    AppColors.success,
  );

  @override
  void initState() {
    super.initState();

    // 脉冲动画（等待接听时）
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // 保持屏幕常亮
    WakelockPlus.enable();

    _enhancementController = WebRTCCallEnhancementController(
      widget.webRTCService,
    );

    // 保存原来的回调
    _originalStateCallback = widget.webRTCService.onStateChanged;
    _originalDurationCallback = widget.webRTCService.onDurationUpdate;
    _originalErrorCallback = widget.webRTCService.onError;

    // 监听通话状态（包装原来的回调）
    widget.webRTCService.onStateChanged = _onStateChanged;
    widget.webRTCService.onDurationUpdate = _onDurationUpdate;
    widget.webRTCService.onError = _onError;

    _state = widget.webRTCService.state;
    _syncControlsFromService();

    // 缓存 session 信息
    _cachedSession = widget.session ?? widget.webRTCService.currentSession;

    // 设置状态栏为透明
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPulse();
  }

  bool get _isWaiting =>
      _state == CallState.ringing || _state == CallState.incoming;

  void _syncPulse() {
    if (_isWaiting && !MediaQuery.disableAnimationsOf(context)) {
      if (!_pulseController.isAnimating) _pulseController.repeat(reverse: true);
    } else {
      _pulseController.stop();
    }
  }

  @override
  void dispose() {
    // 恢复原来的回调（CallManager 的回调）
    widget.webRTCService.onStateChanged = _originalStateCallback;
    widget.webRTCService.onDurationUpdate = _originalDurationCallback;
    widget.webRTCService.onError = _originalErrorCallback;

    _pulseController.dispose();
    _duration.dispose();
    _hideControlsTimer?.cancel();
    WakelockPlus.disable();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    );
    super.dispose();
  }

  void _onStateChanged(CallState state) {
    // 先调用原来的回调（CallManager）
    _originalStateCallback?.call(state);

    if (!mounted) return;

    setState(() {
      _state = state;
      _syncControlsFromService();
    });

    _syncPulse();

    if (state == CallState.connected) {
      _startHideControlsTimer();
      // 确保 iOS 上音频路由初始状态正确（默认听筒）；重连后也会走到这里，
      // 所以跟随当前的扬声器开关，而不是一律切回听筒。
      try {
        Helper.setSpeakerphoneOn(widget.webRTCService.isSpeakerOn);
      } catch (e) {
        debugLog('CallScreen: Failed to set initial audio route: $e');
      }
    } else if (state == CallState.ended || state == CallState.failed) {
      final route = ModalRoute.of(context);
      Future.delayed(const Duration(seconds: 1), () {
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

  void _onDurationUpdate(Duration duration) {
    // 先调用原来的回调
    _originalDurationCallback?.call(duration);

    if (!mounted) return;

    _duration.value = duration;
  }

  void _onError(String error) {
    // 先调用原来的回调
    _originalErrorCallback?.call(error);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: AppColors.errorFill),
      );
    }
  }

  void _startHideControlsTimer() {
    _hideControlsTimer?.cancel();
    if (_isVideoCall) {
      _hideControlsTimer = Timer(const Duration(seconds: 5), () {
        if (mounted && _state == CallState.connected) {
          setState(() {
            _showControls = false;
          });
        }
      });
    }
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
    _isMuted = widget.webRTCService.isMuted;
    _isVideoEnabled = widget.webRTCService.isVideoEnabled;
    _isSpeakerOn = widget.webRTCService.isSpeakerOn;
  }

  bool get _isVideoCall =>
      widget.session?.type == CallType.video ||
      widget.webRTCService.currentSession?.type == CallType.video;

  CallSession? get _session =>
      _cachedSession ?? widget.session ?? widget.webRTCService.currentSession;

  @override
  Widget build(BuildContext context) {
    if (_isVideoCall) {
      return _buildVideoCallUI();
    }
    return _buildVoiceCallUI();
  }

  /// 语音通话界面 - 微信风格
  Widget _buildVoiceCallUI() {
    final l10n = S.of(context);
    final statusBarHeight = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        top: false,
        child: Stack(
          children: [
            // 主内容
            Column(
              children: [
                SizedBox(height: statusBarHeight + 16),

                // 顶部栏：返回按钮
                _buildTopBar(),

                const Spacer(flex: 1),

                // 头像
                _buildAvatar(),

                const SizedBox(height: AppDimensions.spacingL),

                // 用户名
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.spacingXXL,
                  ),
                  child: Text(
                    _session?.peerName ??
                        (l10n?.commonUnknownUser ?? 'Unknown'),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.headlineLarge.copyWith(
                      color: Colors.white,
                      height: 1.35,
                    ),
                  ),
                ),

                const SizedBox(height: AppDimensions.spacingS),

                // 状态文字或通话时长
                _buildStatus(fontSize: AppFontSize.body),

                const Spacer(flex: 2),

                // 控制按钮
                if (_state == CallState.incoming)
                  _buildIncomingControlsWeChat()
                else
                  _buildVoiceControlsWeChat(),

                const SizedBox(height: 60),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 通话时长（已接通）或状态文字
  Widget _buildStatus({required double fontSize}) {
    final style = TextStyle(
      color: Colors.white70,
      fontSize: fontSize,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    if (_state != CallState.connected) {
      return Text(_getStatusText(context), style: style);
    }
    return ValueListenableBuilder<Duration>(
      valueListenable: _duration,
      builder: (context, duration, _) =>
          Text(_formatDuration(duration), style: style),
    );
  }

  /// 视频通话界面
  Widget _buildVideoCallUI() {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _state == CallState.connected ? _toggleControls : null,
        child: Stack(
          children: [
            // 远程视频（全屏）
            _buildRemoteVideo(),

            // 本地视频（画中画）
            if (_state == CallState.connected) _buildLocalVideo(),

            // 顶部渐变遮罩
            if (_showControls)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 120,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.6),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

            // 底部渐变遮罩
            if (_showControls)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                // Covers both control rows so their white labels stay legible.
                height: 320,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.6),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

            // 顶部信息
            if (_showControls || _state != CallState.connected)
              _buildVideoTopInfo(),

            // 控制按钮
            if (_showControls || _state != CallState.connected)
              _buildVideoControls(),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.spacing),
      child: Row(
        children: [
          // 最小化按钮
          _buildTopActionButton(
            icon: Icons.keyboard_arrow_down,
            tooltip: S.of(context)?.a11yCallMinimize ?? 'Minimize',
            onTap: () => Navigator.of(context).pop(),
            backgroundColor: _controlBgColor,
          ),
          const Spacer(),
          if (_state == CallState.connected)
            _buildTopActionButton(
              icon: Icons.tune,
              tooltip: S.of(context)?.ui3CallTools ?? 'Call tools',
              onTap: _openCallEnhancementTools,
              backgroundColor: _controlBgColor,
              iconSize: 20,
            ),
        ],
      ),
    );
  }

  Widget _buildTopActionButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    required Color backgroundColor,
    double iconSize = 24,
  }) {
    // 44pt hit area around the unchanged 36pt circle.
    return N42TapArea(
      onTap: onTap,
      tooltip: tooltip,
      customBorder: const CircleBorder(),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Icon(icon, color: Colors.white, size: iconSize),
      ),
    );
  }

  Widget _buildAvatar() {
    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _isWaiting ? _pulseAnimation.value : 1.0,
          child: child,
        );
      },
      child: Container(
        padding: const EdgeInsets.all(AppDimensions.spacingS),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: _controlBgColor,
        ),
        child: N42Avatar(
          name: _session?.peerName ?? '',
          imageUrl: _session?.peerAvatarUrl,
          size: 128,
          borderRadius: 64,
        ),
      ),
    );
  }

  /// 语音通话控制按钮 - 微信风格
  Widget _buildVoiceControlsWeChat() {
    final l10n = S.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.spacingXL),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 上行：功能按钮
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 静音
              _buildWeChatControlButton(
                icon: _isMuted ? Icons.mic_off : Icons.mic,
                label: _isMuted
                    ? (l10n?.callUnmuteLabel ?? 'Unmute')
                    : (l10n?.callMuteLabel ?? 'Mute'),
                isActive: _isMuted,
                onTap: _toggleMute,
              ),

              // 扬声器
              _buildWeChatControlButton(
                icon: _isSpeakerOn ? Icons.volume_up : Icons.volume_down,
                label: _isSpeakerOn
                    ? (l10n?.chatSpeakerOff ?? 'Speaker Off')
                    : (l10n?.chatSpeakerOn ?? 'Speaker'),
                isActive: _isSpeakerOn,
                onTap: _toggleSpeaker,
              ),

              _buildWeChatControlButton(
                icon: Icons.chat_bubble_outline,
                label: l10n?.callChatLabel ?? 'Chat',
                onTap: _backToChat,
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spacingXL),
          // 下行：挂断按钮居中
          _buildWeChatHangupButton(),
        ],
      ),
    );
  }

  /// 来电控制按钮 - 微信风格
  Widget _buildIncomingControlsWeChat() {
    final l10n = S.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 60),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // 拒绝
          _buildWeChatActionButton(
            icon: Icons.call_end,
            label: l10n?.callDecline ?? 'Decline',
            color: _hangupColor,
            onTap: _rejectCall,
          ),

          // 接听
          _buildWeChatActionButton(
            icon: Icons.call,
            label: l10n?.callAnswer ?? 'Answer',
            color: _answerColor,
            onTap: _answerCall,
          ),
        ],
      ),
    );
  }

  Widget _buildWeChatControlButton({
    required IconData icon,
    required String label,
    bool isActive = false,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: _CallButtonTap(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _CallButtonCircle(
              size: 64,
              color: isActive ? _controlActiveBgColor : _controlBgColor,
              onTap: onTap,
              child: Icon(
                icon,
                color: isActive ? _bgColor : Colors.white,
                size: 28,
              ),
            ),
            const SizedBox(height: AppDimensions.spacingS),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: AppFontSize.footnote,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeChatHangupButton() {
    final l10n = S.of(context);
    return _CallButtonTap(
      onTap: _hangup,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _CallButtonCircle(
            size: 70,
            color: _hangupColor,
            onTap: _hangup,
            child: const Icon(Icons.call_end, color: Colors.white, size: 32),
          ),
          const SizedBox(height: 10),
          Text(
            l10n?.chatHangUp ?? 'Hang Up',
            style: const TextStyle(
              color: Colors.white,
              fontSize: AppFontSize.footnote,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeChatActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return _CallButtonTap(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _CallButtonCircle(
            size: 70,
            color: color,
            onTap: onTap,
            child: Icon(icon, color: Colors.white, size: 32),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: AppFontSize.subheadline,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRemoteVideo() {
    return Positioned.fill(
      child: RTCVideoView(
        widget.webRTCService.remoteRenderer,
        objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
        mirror: false,
      ),
    );
  }

  Widget _buildLocalVideo() {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 60,
      right: 16,
      child: GestureDetector(
        onTap: () {},
        child: Container(
          width: 100,
          height: 140,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimensions.radiusL),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppDimensions.radiusL - 1),
            child: _isVideoEnabled
                ? RTCVideoView(
                    widget.webRTCService.localRenderer,
                    objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                    mirror: true,
                  )
                : Container(
                    color: _bgColor,
                    child: const Center(
                      child: Icon(
                        Icons.videocam_off,
                        color: Colors.white54,
                        size: 28,
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildVideoTopInfo() {
    final l10n = S.of(context);
    final statusBarHeight = MediaQuery.of(context).padding.top;

    return Positioned(
      top: statusBarHeight + 16,
      left: 16,
      right: 16,
      child: Row(
        children: [
          // 返回按钮
          _buildTopActionButton(
            icon: Icons.keyboard_arrow_down,
            tooltip: l10n?.a11yCallMinimize ?? 'Minimize',
            onTap: () => Navigator.of(context).pop(),
            backgroundColor: Colors.black.withValues(alpha: 0.3),
          ),
          const SizedBox(width: AppDimensions.spacingM),
          // 用户名和状态
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _session?.peerName ?? (l10n?.commonUnknownUser ?? 'Unknown'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: AppFontSize.body,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                _buildStatus(fontSize: AppFontSize.footnote),
              ],
            ),
          ),
          if (_state == CallState.connected)
            _buildTopActionButton(
              icon: Icons.tune,
              tooltip: l10n?.ui3CallTools ?? 'Call tools',
              onTap: _openCallEnhancementTools,
              backgroundColor: Colors.black.withValues(alpha: 0.3),
              iconSize: 20,
            ),
        ],
      ),
    );
  }

  Widget _buildVideoControls() {
    if (_state == CallState.incoming) {
      return Positioned(
        bottom: 60,
        left: 0,
        right: 0,
        child: _buildIncomingControlsWeChat(),
      );
    }

    final l10n = S.of(context);
    return Positioned(
      bottom: 60,
      left: 0,
      right: 0,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppDimensions.spacing),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 上行：功能按钮
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 静音
                _buildWeChatControlButton(
                  icon: _isMuted ? Icons.mic_off : Icons.mic,
                  label: _isMuted
                      ? (l10n?.callUnmuteLabel ?? 'Unmute')
                      : (l10n?.callMuteLabel ?? 'Mute'),
                  isActive: _isMuted,
                  onTap: _toggleMute,
                ),

                // 视频开关
                _buildWeChatControlButton(
                  icon: _isVideoEnabled ? Icons.videocam : Icons.videocam_off,
                  label: _isVideoEnabled
                      ? (l10n?.chatCameraOff ?? 'Camera Off')
                      : (l10n?.chatCameraOn ?? 'Camera On'),
                  isActive: !_isVideoEnabled,
                  onTap: _toggleVideo,
                ),

                // 切换摄像头
                _buildWeChatControlButton(
                  icon: Icons.cameraswitch,
                  label: l10n?.callSwitchCameraLabel ?? 'Switch',
                  onTap: _switchCamera,
                ),

                _buildWeChatControlButton(
                  icon: Icons.chat_bubble_outline,
                  label: l10n?.callChatLabel ?? 'Chat',
                  onTap: _backToChat,
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.spacingXL),
            // 下行：挂断按钮居中
            _buildWeChatHangupButton(),
          ],
        ),
      ),
    );
  }

  String _getStatusText(BuildContext context) {
    final l10n = S.of(context);
    switch (_state) {
      case CallState.ringing:
        return l10n?.chatCalling ?? 'Calling...';
      case CallState.incoming:
        return _isVideoCall
            ? (l10n?.callIncomingVideoCall ?? 'Incoming video call')
            : (l10n?.callIncomingVoiceCall ?? 'Incoming voice call');
      case CallState.connecting:
        return l10n?.chatConnectingCall ?? 'Connecting...';
      case CallState.connected:
        return _isVideoCall
            ? (l10n?.callVideoCallInProgress ?? 'Video call in progress')
            : (l10n?.callVoiceCallInProgress ?? 'Voice call in progress');
      case CallState.reconnecting:
        return l10n?.callReconnectingCall ?? 'Reconnecting...';
      case CallState.ended:
        return l10n?.callEnded ?? 'Call ended';
      case CallState.failed:
        return l10n?.callFailed ?? 'Call failed';
      case CallState.idle:
        return '';
    }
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

  void _toggleMute() {
    widget.webRTCService.toggleMute();
    setState(() {
      _syncControlsFromService();
    });
  }

  Future<void> _toggleSpeaker() async {
    await widget.webRTCService.toggleSpeaker();
    if (!mounted) return;
    setState(() {
      _syncControlsFromService();
    });
  }

  void _toggleVideo() {
    widget.webRTCService.toggleVideo();
    setState(() {
      _syncControlsFromService();
    });
  }

  void _switchCamera() {
    widget.webRTCService.switchCamera();
  }

  Future<void> _openCallEnhancementTools() async {
    await showCallEnhancementSheet(
      context: context,
      controller: _enhancementController,
      title: S.of(context)?.ui3CallTools ?? 'Call tools',
      onChanged: () {
        if (!mounted) return;
        setState(() {
          _syncControlsFromService();
        });
      },
    );
  }

  Future<void> _answerCall() async {
    await CallManager().answerCall();
  }

  Future<void> _rejectCall() async {
    // 停止铃声
    await CallManager().stopRingtone();
    await widget.webRTCService.rejectCall();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _hangup() async {
    // 停止铃声/通知
    await CallManager().stopRingtone();
    await widget.webRTCService.hangup();
  }

  void _backToChat() {
    Navigator.of(context).maybePop();
  }
}

/// Whole button (circle + label) is tappable; semantics merge into one
/// labeled button.
class _CallButtonTap extends StatelessWidget {
  const _CallButtonTap({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: GestureDetector(onTap: onTap, child: child),
    );
  }
}

/// Filled call control circle with a visible pressed ripple.
class _CallButtonCircle extends StatelessWidget {
  const _CallButtonCircle({
    required this.size,
    required this.color,
    required this.onTap,
    required this.child,
  });

  final double size;
  final Color color;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: size,
          height: size,
          child: Center(child: child),
        ),
      ),
    );
  }
}
