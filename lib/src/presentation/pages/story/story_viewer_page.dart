import 'dart:async';

import '../../../core/di/injection.dart';
import '../../../domain/repositories/story_repository.dart';

import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:matrix/matrix.dart' show Client;
import 'package:path_provider/path_provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/utils/matrix_utils.dart' as mx_utils;
import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../../domain/entities/story_entity.dart';
import '../../../../l10n/app_localizations.dart';
import '../../widgets/common/n42_avatar.dart';
import '../../widgets/common/n42_tap_area.dart';
import '../../widgets/story/story_progress_bar.dart';
import 'story_viewers_page.dart';
import '../../../core/utils/debug_log.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../widgets/media/media_load_error.dart';
import '../chat/viewers/video_player_page.dart';

import '../../../core/extensions/context_extension.dart';

/// Story 查看器页面
///
/// 全屏查看 Stories，类似 Instagram/WhatsApp 风格：
/// - 支持多用户间滑动切换
/// - 支持单用户多个 Story 点击切换
/// - 自动播放进度（5秒自动切换）
/// - 支持暂停/恢复
class StoryViewerPage extends StatefulWidget {
  /// 所有用户的 Stories 列表
  final List<UserStories> allUserStories;

  /// 初始用户索引
  final int initialUserIndex;

  /// 初始 Story 索引（在该用户的 Stories 中）
  final int initialStoryIndex;

  /// Story 被查看时的回调
  final void Function(StoryEntity story)? onStoryViewed;

  /// 回复 Story 的回调
  final Future<bool> Function(String userId, String storyId, String message)?
  onReply;

  /// 删除我的 Story 的回调
  final Future<bool> Function(StoryEntity story)? onDeleteStory;

  /// 当前用户 ID（用于判断是否是自己的 Story）
  final String? currentUserId;

  const StoryViewerPage({
    super.key,
    required this.allUserStories,
    this.initialUserIndex = 0,
    this.initialStoryIndex = 0,
    this.onStoryViewed,
    this.onReply,
    this.onDeleteStory,
    this.currentUserId,
  });

  @override
  State<StoryViewerPage> createState() => _StoryViewerPageState();
}

class _StoryViewerPageState extends State<StoryViewerPage> {
  StreamSubscription<List<UserStories>>? _privacySubscription;
  bool _accessRevoked = false;

  /// Ids the repository still allows; null until it has reported once.
  Set<String>? _allowedIds;

  /// 用户切换 PageView 控制器
  late PageController _pageController;

  /// 当前用户索引
  late int _currentUserIndex;

  /// 每个用户当前的 Story 索引
  late List<int> _userStoryIndices;

  /// 是否暂停播放
  bool _isPaused = false;

  /// Story 播放时长
  static const Duration _storyDuration = Duration(seconds: 5);

  @override
  void initState() {
    super.initState();

    _currentUserIndex = widget.initialUserIndex.clamp(
      0,
      widget.allUserStories.length - 1,
    );

    // 初始化每个用户的 Story 索引
    _userStoryIndices = List.filled(widget.allUserStories.length, 0);
    if (_currentUserIndex < _userStoryIndices.length) {
      final userStories = widget.allUserStories[_currentUserIndex];
      _userStoryIndices[_currentUserIndex] = widget.initialStoryIndex.clamp(
        0,
        userStories.stories.length - 1,
      );
    }

    _pageController = PageController(initialPage: _currentUserIndex);

    // 触发初始 Story 的查看回调
    _notifyStoryViewed();
    if (getIt.isRegistered<IStoryRepository>()) {
      _privacySubscription = getIt<IStoryRepository>().watchStories().listen(
        (groups) {
          if (!mounted) return;
          _allowedIds = groups
              .expand((g) => g.stories)
              .map((s) => s.id)
              .toSet();
          if (!_isVisibleStoryAllowed) setState(() => _accessRevoked = true);
        },
        onError: (Object _) {
          if (mounted) setState(() => _accessRevoked = true);
        },
      );
    }
  }

  @override
  void dispose() {
    _privacySubscription?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  /// 获取当前用户的 Stories
  UserStories get _currentUserStories =>
      widget.allUserStories[_currentUserIndex];

  /// 获取当前用户的当前 Story 索引
  int get _currentStoryIndex => _userStoryIndices[_currentUserIndex];

  bool get _isVisibleStoryAllowed =>
      _allowedIds?.contains(
        _currentUserStories.stories[_currentStoryIndex].id,
      ) ??
      true;

  /// 当前用户的下一条，或下一位用户将显示的那一条
  StoryEntity? get _nextStory {
    final stories = _currentUserStories.stories;
    if (_currentStoryIndex + 1 < stories.length) {
      return stories[_currentStoryIndex + 1];
    }
    if (_currentUserIndex + 1 >= widget.allUserStories.length) return null;
    return widget
        .allUserStories[_currentUserIndex + 1]
        .stories[_userStoryIndices[_currentUserIndex + 1]];
  }

  /// 通知 Story 被查看
  void _notifyStoryViewed() {
    if (!_isVisibleStoryAllowed) {
      // Revoked while another story was on screen.
      setState(() => _accessRevoked = true);
      return;
    }
    widget.onStoryViewed?.call(_currentUserStories.stories[_currentStoryIndex]);
  }

  /// 切换到下一个 Story
  void _goToNextStory() {
    final currentUserStories = _currentUserStories;
    final currentIndex = _currentStoryIndex;

    if (currentIndex < currentUserStories.stories.length - 1) {
      // 当前用户还有下一个 Story
      setState(() {
        _userStoryIndices[_currentUserIndex] = currentIndex + 1;
      });
      _notifyStoryViewed();
    } else {
      // 切换到下一个用户
      _goToNextUser();
    }
  }

  /// 切换到上一个 Story
  void _goToPreviousStory() {
    final currentIndex = _currentStoryIndex;

    if (currentIndex > 0) {
      // 当前用户还有上一个 Story
      setState(() {
        _userStoryIndices[_currentUserIndex] = currentIndex - 1;
      });
      _notifyStoryViewed();
    } else {
      // 切换到上一个用户
      _goToPreviousUser();
    }
  }

  /// 切换到下一个用户
  void _goToNextUser() {
    if (_currentUserIndex < widget.allUserStories.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      // 最后一个用户的最后一个 Story，关闭查看器
      _close();
    }
  }

  /// 切换到上一个用户
  void _goToPreviousUser() {
    if (_currentUserIndex > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  /// 跳转到指定 Story
  void _jumpToStory(int index) {
    if (index >= 0 && index < _currentUserStories.stories.length) {
      setState(() {
        _userStoryIndices[_currentUserIndex] = index;
      });
      _notifyStoryViewed();
    }
  }

  /// 用户页面切换回调
  void _onUserPageChanged(int index) {
    setState(() {
      _currentUserIndex = index;
      // 切换用户时从第一个 Story 开始（如果之前没看过）
      // 保持之前的索引（如果用户滑动回来）
    });
    _notifyStoryViewed();
  }

  /// 当前 Story 播放完成
  void _onStoryComplete() {
    _goToNextStory();
  }

  /// 关闭查看器
  void _close() {
    Navigator.of(context).pop();
  }

  /// 显示查看者列表
  void _showViewers(StoryEntity story) {
    // 暂停播放
    setState(() {
      _isPaused = true;
    });

    Navigator.of(context)
        .push<void>(
          MaterialPageRoute(
            builder: (_) =>
                StoryViewersPage(storyId: story.id, viewers: story.viewedBy),
          ),
        )
        .then((_) {
          // 恢复播放
          if (mounted) {
            setState(() {
              _isPaused = false;
            });
          }
        });
  }

  /// 发送回复
  Future<bool> _sendReply(String userId, String storyId, String message) async {
    final replyHandler = widget.onReply;
    if (replyHandler == null) {
      return false;
    }
    return replyHandler(userId, storyId, message);
  }

  /// 处理点击事件（左侧/右侧区域）
  void _handleTap(TapUpDetails details) {
    final screenWidth = MediaQuery.of(context).size.width;
    final tapX = details.globalPosition.dx;

    // 左侧 1/3 区域：上一个 Story
    // 右侧 2/3 区域：下一个 Story
    if (tapX < screenWidth / 3) {
      _goToPreviousStory();
    } else {
      _goToNextStory();
    }
  }

  /// 处理长按开始（暂停播放）
  void _handleLongPressStart(LongPressStartDetails details) {
    setState(() {
      _isPaused = true;
    });
  }

  /// 处理长按结束（恢复播放）
  void _handleLongPressEnd(LongPressEndDetails details) {
    setState(() {
      _isPaused = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_accessRevoked) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
        ),
        body: MediaLoadError(
          message: S.of(context)?.commonLoadFailed ?? 'Failed to load',
        ),
      );
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: PageView.builder(
          controller: _pageController,
          itemCount: widget.allUserStories.length,
          onPageChanged: _onUserPageChanged,
          itemBuilder: (context, userIndex) {
            final userStories = widget.allUserStories[userIndex];
            final storyIndex = _userStoryIndices[userIndex];
            final story = userStories.stories[storyIndex];
            final isCurrentUser = userIndex == _currentUserIndex;

            final isMyStory =
                widget.currentUserId != null &&
                userStories.userId == widget.currentUserId;

            return _StoryContent(
              userStories: userStories,
              story: story,
              storyIndex: storyIndex,
              storyDuration: _storyDuration,
              isPaused: _isPaused || !isCurrentUser,
              isMyStory: isMyStory,
              onTap: _handleTap,
              onLongPressStart: _handleLongPressStart,
              onLongPressEnd: _handleLongPressEnd,
              onStoryComplete: _onStoryComplete,
              onProgressTap: _jumpToStory,
              onClose: _close,
              onViewersPressed: isMyStory ? () => _showViewers(story) : null,
              onDeleteStory: isMyStory && widget.onDeleteStory != null
                  ? () => widget.onDeleteStory!(story)
                  : null,
              onReply: !isMyStory
                  ? (message) =>
                        _sendReply(userStories.userId, story.id, message)
                  : null,
              nextStory: isCurrentUser ? _nextStory : null,
            );
          },
        ),
      ),
    );
  }
}

/// Image of a story, decoded to fit a [decodeSide] pixel square.
@visibleForTesting
ImageProvider? storyImageProvider(
  String? source, {
  required Client? client,
  required int decodeSide,
}) {
  if (source == null || source.isEmpty) return null;
  final url = source.startsWith('mxc://')
      ? mx_utils.MatrixUtils.getMediaDownloadUrl(source, client: client)
      : source;
  if (url == null || url.isEmpty) return null;
  return ResizeImage(
    CachedNetworkImageProvider(
      url,
      // The URL comes from the poster: the access token may only go to our
      // own homeserver.
      headers: mx_utils.MatrixUtils.buildAuthenticatedMediaHeaders(
        url,
        client: client,
      ),
    ),
    width: decodeSide,
    height: decodeSide,
    policy: ResizeImagePolicy.fit,
  );
}

/// Story 内容组件
class _StoryContent extends StatefulWidget {
  final UserStories userStories;
  final StoryEntity story;
  final int storyIndex;
  final Duration storyDuration;
  final bool isPaused;
  final bool isMyStory;
  final void Function(TapUpDetails) onTap;
  final void Function(LongPressStartDetails) onLongPressStart;
  final void Function(LongPressEndDetails) onLongPressEnd;
  final VoidCallback onStoryComplete;
  final void Function(int) onProgressTap;
  final VoidCallback onClose;
  final VoidCallback? onViewersPressed;
  final Future<bool> Function()? onDeleteStory;
  final Future<bool> Function(String)? onReply;

  /// Shown next; its image is fetched ahead, and only this one.
  final StoryEntity? nextStory;

  const _StoryContent({
    required this.userStories,
    required this.story,
    required this.storyIndex,
    required this.storyDuration,
    required this.isPaused,
    this.isMyStory = false,
    required this.onTap,
    required this.onLongPressStart,
    required this.onLongPressEnd,
    required this.onStoryComplete,
    required this.onProgressTap,
    required this.onClose,
    this.onViewersPressed,
    this.onDeleteStory,
    this.onReply,
    this.nextStory,
  });

  @override
  State<_StoryContent> createState() => _StoryContentState();
}

class _StoryContentState extends State<_StoryContent> {
  final TextEditingController _replyController = TextEditingController();
  final FocusNode _replyFocusNode = FocusNode();
  AudioPlayer? _musicPlayer;
  StreamSubscription<void>? _musicCompleteSubscription;
  File? _tempMusicFile;
  bool _isMusicPlaying = false;
  bool _isDeletingStory = false;
  bool _isSendingReply = false;
  int _musicLoadGeneration = 0;

  /// A dialog or a page opened from this story is on top.
  bool _isCovered = false;
  bool _isImageReady = true;
  bool _imageFailed = false;

  /// The timer waits while the user types, decides or still sees a spinner;
  /// otherwise the story would change under a half-written reply.
  bool get _isHeld =>
      _isCovered ||
      _isSendingReply ||
      _isDeletingStory ||
      !_isImageReady ||
      _replyFocusNode.hasFocus ||
      _replyController.text.isNotEmpty;

  @override
  void initState() {
    super.initState();
    unawaited(_startMusicIfAvailable());
    _replyFocusNode.addListener(_onReplyChanged);
    _replyController.addListener(_onReplyChanged);
  }

  bool _wasHeld = false;
  void _onReplyChanged() {
    if (_wasHeld != _isHeld) setState(() {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadImage();
  }

  /// Longest screen side in physical pixels; images are decoded to fit it.
  int get _decodeSide =>
      (MediaQuery.sizeOf(context).longestSide *
              MediaQuery.devicePixelRatioOf(context))
          .round();

  ImageProvider? _providerFor(StoryEntity story) {
    final media = story.media.firstOrNull;
    if (media == null) return null;
    return storyImageProvider(
      // A video URL is not an image; without a thumbnail there is no poster.
      media.type == StoryMediaType.video
          ? media.thumbnailUrl
          : (media.httpUrl ?? media.url),
      client: MatrixClientManager.instance.client,
      decodeSide: _decodeSide,
    );
  }

  ImageProvider? _image;
  (String, int)? _imageKey;
  void _loadImage({bool force = false}) {
    final key = (story.id, _decodeSide);
    if (key == _imageKey && !force) return;
    _imageKey = key;
    final provider = _image = _providerFor(story);
    _imageFailed = false;
    _isImageReady = provider == null;
    if (provider == null) {
      _preloadNext();
      return;
    }
    precacheImage(
      provider,
      context,
      onError: (_, _) {
        if (mounted && _image == provider) _imageFailed = true;
      },
    ).then((_) {
      if (!mounted || _image != provider) return;
      setState(() => _isImageReady = true);
      _preloadNext();
    });
  }

  void _preloadNext() {
    final next = widget.nextStory;
    final provider = next == null ? null : _providerFor(next);
    if (provider != null) {
      precacheImage(provider, context, onError: (_, _) {}).ignore();
    }
  }

  @override
  void didUpdateWidget(covariant _StoryContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Story 切换时重新处理音乐
    if (oldWidget.story.id != widget.story.id) {
      _stopMusic();
      unawaited(_startMusicIfAvailable());
      _replyController.clear();
      _replyFocusNode.unfocus();
      _isDeletingStory = false;
      _isSendingReply = false;
      _loadImage();
    } else if (oldWidget.nextStory?.id != widget.nextStory?.id &&
        _isImageReady) {
      _preloadNext();
    }
    // 暂停/恢复
    if (oldWidget.isPaused != widget.isPaused && _musicPlayer != null) {
      if (widget.isPaused) {
        _musicPlayer!.pause();
      } else if (_isMusicPlaying) {
        _musicPlayer!.resume();
      }
    }
  }

  Future<void> _startMusicIfAvailable() async {
    if (!widget.story.hasMusic) return;

    final musicUrl = widget.story.musicUrl;
    if (musicUrl == null || musicUrl.isEmpty) return;

    final generation = ++_musicLoadGeneration;
    final player = AudioPlayer();

    try {
      final source = await _resolveMusicSource(musicUrl);
      if (!mounted || generation != _musicLoadGeneration || source == null) {
        _discardStaleMusicSource(source);
        await player.dispose();
        return;
      }

      _musicPlayer = player;
      await player.play(source);

      if (!mounted || generation != _musicLoadGeneration) {
        return;
      }
      setState(() => _isMusicPlaying = true);
      // Swiped away or paused while the track was loading.
      if (widget.isPaused) await player.pause();

      // Seek to start position if specified
      final startAt = widget.story.musicStartAt;
      if (startAt != null && startAt > 0) {
        await player.seek(Duration(seconds: startAt));
      }

      await _musicCompleteSubscription?.cancel();
      _musicCompleteSubscription = player.onPlayerComplete.listen((_) {
        if (mounted) setState(() => _isMusicPlaying = false);
      });
    } catch (e) {
      if (_musicPlayer == player) _musicPlayer = null;
      await player.dispose();
      debugLog('StoryViewer: Music playback failed: $e');
    }
  }

  Future<Source?> _resolveMusicSource(String musicUrl) async {
    if (!musicUrl.startsWith('http') && !musicUrl.startsWith('mxc://')) {
      return DeviceFileSource(musicUrl);
    }

    final client = MatrixClientManager.instance.client;
    final resolvedUrl = musicUrl.startsWith('mxc://')
        ? mx_utils.MatrixUtils.getMediaDownloadUrl(musicUrl, client: client)
        : musicUrl;
    if (resolvedUrl == null || resolvedUrl.isEmpty) {
      return null;
    }

    final headers = mx_utils.MatrixUtils.buildAuthenticatedMediaHeaders(
      resolvedUrl,
      client: client,
    );
    if (headers.isEmpty) {
      return UrlSource(resolvedUrl);
    }

    return _downloadProtectedMusic(resolvedUrl, headers);
  }

  Future<Source?> _downloadProtectedMusic(
    String url,
    Map<String, String> headers,
  ) async {
    try {
      final response = await http
          .get(Uri.parse(url), headers: headers)
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200 || response.bodyBytes.isEmpty) {
        debugLog(
          'StoryViewer: Protected music download failed: ${response.statusCode}',
        );
        return null;
      }

      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/story_music_${DateTime.now().millisecondsSinceEpoch}.bin',
      );
      await file.writeAsBytes(response.bodyBytes, flush: true);

      _tempMusicFile?.delete().ignore();
      _tempMusicFile = file;
      return DeviceFileSource(file.path);
    } catch (e) {
      debugLog('StoryViewer: Failed to cache protected music: $e');
      return null;
    }
  }

  void _discardStaleMusicSource(Source? source) {
    if (source is! DeviceFileSource) {
      return;
    }

    final stalePath = source.path;
    final tempMusicFile = _tempMusicFile;
    if (tempMusicFile?.path == stalePath) {
      _tempMusicFile = null;
      tempMusicFile?.delete().ignore();
      return;
    }

    File(stalePath).delete().ignore();
  }

  void _stopMusic() {
    _musicLoadGeneration++;
    _musicCompleteSubscription?.cancel();
    _musicCompleteSubscription = null;
    _musicPlayer?.stop();
    _musicPlayer?.dispose();
    _musicPlayer = null;
    _tempMusicFile?.delete().ignore();
    _tempMusicFile = null;
    _isMusicPlaying = false;
  }

  @override
  void dispose() {
    _stopMusic();
    _replyController.dispose();
    _replyFocusNode.dispose();
    super.dispose();
  }

  UserStories get userStories => widget.userStories;
  StoryEntity get story => widget.story;
  int get storyIndex => widget.storyIndex;
  Duration get storyDuration => widget.storyDuration;
  bool get isPaused => widget.isPaused || _isHeld;
  void Function(TapUpDetails) get onTap => widget.onTap;
  void Function(LongPressStartDetails) get onLongPressStart =>
      widget.onLongPressStart;
  void Function(LongPressEndDetails) get onLongPressEnd =>
      widget.onLongPressEnd;
  VoidCallback get onStoryComplete => widget.onStoryComplete;
  void Function(int) get onProgressTap => widget.onProgressTap;
  VoidCallback get onClose => widget.onClose;

  @override
  Widget build(BuildContext context) {
    _wasHeld = _isHeld;
    return GestureDetector(
      // While typing, a tap on the story only closes the keyboard.
      onTapUp: (details) =>
          _replyFocusNode.hasFocus ? _replyFocusNode.unfocus() : onTap(details),
      onLongPressStart: onLongPressStart,
      onLongPressEnd: onLongPressEnd,
      behavior: HitTestBehavior.opaque,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 背景/内容
          _buildStoryBackground(context),

          // 渐变遮罩（顶部和底部）
          _buildGradientOverlay(),

          // 前景 UI
          SafeArea(
            child: Column(
              children: [
                // 顶部：进度条 + 用户信息
                _buildTopSection(context),

                // 中间内容区域：文字（如果是纯文字 Story）
                if (story.isTextOnly) ...[
                  const Spacer(),
                  _buildTextContent(context),
                  const Spacer(),
                ],

                // 占位（非纯文字 Story 时）
                if (!story.isTextOnly) const Spacer(),

                // 图片/视频 Story 的配文
                if (!story.isTextOnly && (story.content ?? '').isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.spacing,
                      vertical: AppDimensions.spacingS,
                    ),
                    child: Text(
                      story.content!,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.onMedia,
                        fontSize: AppFontSize.body,
                        height: 1.4,
                        shadows: [Shadow(color: Colors.black54, blurRadius: 6)],
                      ),
                    ),
                  ),

                // 底部区域（可选：回复输入框）
                _buildBottomSection(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 构建 Story 背景
  Widget _buildStoryBackground(BuildContext context) {
    if (story.isTextOnly) {
      // 纯文字 Story：显示背景颜色
      final bgColor = story.backgroundColor != null
          ? Color(story.backgroundColor!)
          : AppColors.primaryOf(context);
      return Container(color: bgColor);
    }

    if (story.hasMedia) {
      return Stack(
        fit: StackFit.expand,
        children: [
          if (_image == null || _imageFailed)
            story.media.first.type == StoryMediaType.image
                ? MediaLoadError(
                    message:
                        S.of(context)?.chatFailedToLoadImage ??
                        'Failed to load image',
                    onRetry: _image == null
                        ? null
                        : () => setState(() => _loadImage(force: true)),
                  )
                : const SizedBox.shrink()
          else if (!_isImageReady)
            const Center(child: CircularProgressIndicator(color: Colors.white))
          else
            // Whole photo, as in the preview before posting.
            Image(
              image: _image!,
              fit: BoxFit.contain,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          if (story.media.first.type == StoryMediaType.video)
            Center(
              child: N42TapArea(
                onTap: () => _playVideo(story.media.first),
                tooltip: S.of(context)?.a11yPlay ?? 'Play',
                customBorder: const CircleBorder(),
                child: const Icon(
                  Icons.play_circle_outline,
                  color: Colors.white,
                  size: 80,
                ),
              ),
            ),
        ],
      );
    }

    // 默认背景
    return Container(color: AppColors.surfaceDark);
  }

  Future<void> _playVideo(StoryMedia media) async {
    final raw = media.httpUrl ?? media.url;
    final url = raw.startsWith('mxc://')
        ? mx_utils.MatrixUtils.getMediaDownloadUrl(
            raw,
            client: MatrixClientManager.instance.client,
          )
        : raw;
    if (url == null || url.isEmpty) return;
    setState(() => _isCovered = true);
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => VideoPlayerPage(videoUrl: url)),
    );
    if (mounted) setState(() => _isCovered = false);
  }

  /// 构建渐变遮罩
  Widget _buildGradientOverlay() {
    return Column(
      children: [
        // 顶部渐变
        Container(
          height: 150,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.black54, Colors.transparent],
            ),
          ),
        ),
        const Spacer(),
        // 底部渐变
        // Covers the viewers row / reply bar so white labels stay legible.
        Container(
          height: 160,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [Colors.black54, Colors.transparent],
            ),
          ),
        ),
      ],
    );
  }

  /// 构建顶部区域（进度条 + 用户信息）
  Widget _buildTopSection(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.spacing),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 进度条
          AnimatedStoryProgressBar(
            storyCount: userStories.stories.length,
            currentIndex: storyIndex,
            storyDuration: storyDuration,
            isPaused: isPaused,
            onStoryComplete: onStoryComplete,
            onTap: onProgressTap,
            height: 2.5,
            segmentGap: 4,
          ),

          // 用户信息行
          _buildUserInfoRow(context),
        ],
      ),
    );
  }

  /// 构建用户信息行
  Widget _buildUserInfoRow(BuildContext context) {
    return Row(
      children: [
        // 头像
        N42Avatar(
          imageUrl: userStories.avatarUrl,
          name: userStories.userName,
          size: AppDimensions.avatarSizeChat,
          borderRadius: AppDimensions.avatarSizeChat / 2, // 圆形
        ),

        const SizedBox(width: 10),

        // 用户名和时间
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                userStories.userName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: AppFontSize.subheadline,
                  fontWeight: FontWeight.w600,
                  shadows: [Shadow(color: Colors.black45, blurRadius: 4)],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                _formatTimeAgo(context, story.createdAt),
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: AppFontSize.footnote,
                  shadows: const [Shadow(color: Colors.black45, blurRadius: 4)],
                ),
              ),
            ],
          ),
        ),

        // 音乐指示器
        if (story.hasMusic) ...[
          N42TapArea(
            tooltip: _isMusicPlaying
                ? (S.of(context)?.a11yPause ?? 'Pause')
                : (S.of(context)?.a11yPlay ?? 'Play'),
            borderRadius: BorderRadius.circular(AppDimensions.radiusL),
            onTap: () {
              if (_musicPlayer == null) return;
              if (_isMusicPlaying) {
                _musicPlayer!.pause();
                setState(() => _isMusicPlaying = false);
              } else {
                _musicPlayer!.resume();
                setState(() => _isMusicPlaying = true);
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.spacingS,
                vertical: AppDimensions.spacingXS,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(AppDimensions.radiusL),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _isMusicPlaying ? Icons.music_note : Icons.music_off,
                    color: Colors.white,
                    size: 14,
                  ),
                  const SizedBox(width: AppDimensions.spacingXS),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 80),
                    child: Text(
                      story.musicTitle ?? S.of(context)?.commonMusic ?? 'Music',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: AppFontSize.footnote,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppDimensions.spacingS),
        ],

        // 关闭按钮
        IconButton(
          onPressed: onClose,
          icon: const Icon(Icons.close, color: Colors.white, size: 28),
          tooltip: S.of(context)?.commonClose ?? 'Close',
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        ),
      ],
    );
  }

  /// 构建纯文字内容
  Widget _buildTextContent(BuildContext context) {
    final textColor = story.textColor != null
        ? Color(story.textColor!)
        : Colors.white;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.spacingXXL),
      child: Text(
        story.content ?? '',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: textColor,
          fontSize: 28,
          fontWeight: FontWeight.w600,
          height: 1.4,
          shadows: const [
            Shadow(color: Colors.black26, offset: Offset(1, 1), blurRadius: 4),
          ],
        ),
      ),
    );
  }

  /// 构建底部区域
  Widget _buildBottomSection(BuildContext context) {
    final l10n = S.of(context);

    // 自己的 Story：显示查看者按钮
    if (widget.isMyStory) {
      final viewCount = story.viewCount;
      return Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spacing,
          vertical: AppDimensions.spacingM,
        ),
        child: Row(
          children: [
            Expanded(
              child: N42TapArea(
                onTap: _isDeletingStory ? null : widget.onViewersPressed,
                borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                child: Row(
                  children: [
                    const Icon(
                      Icons.visibility_outlined,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: AppDimensions.spacingS),
                    Text(
                      viewCount > 0
                          ? '$viewCount ${l10n?.storyViewers ?? "viewers"}'
                          : (l10n?.storyNoViewers ?? 'No viewers yet'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: AppFontSize.subheadline,
                      ),
                    ),
                    const SizedBox(width: AppDimensions.spacingXS),
                    Icon(
                      AppIcons.chevron,
                      color: Colors.white.withValues(alpha: 0.6),
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
            if (widget.onDeleteStory != null) ...[
              const SizedBox(width: AppDimensions.spacingS),
              IconButton(
                key: const Key('story_delete_button'),
                onPressed: _isDeletingStory ? null : _confirmDeleteStory,
                icon: _isDeletingStory
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Icon(
                        Icons.delete_outline,
                        color: Colors.white.withValues(alpha: 0.85),
                        size: 22,
                      ),
                tooltip: l10n?.commonDelete ?? 'Delete',
              ),
            ],
          ],
        ),
      );
    }

    // 别人的 Story：显示回复输入框
    if (widget.onReply != null) {
      return Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spacing,
          vertical: AppDimensions.spacingS,
        ),
        child: Row(
          children: [
            Expanded(
              child: Container(
                // minHeight keeps the field from clipping at large text.
                constraints: const BoxConstraints(minHeight: 44),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: TextField(
                  controller: _replyController,
                  focusNode: _replyFocusNode,
                  enabled: !_isSendingReply,
                  cursorColor: Colors.white,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: AppFontSize.callout,
                  ),
                  decoration: InputDecoration(
                    hintText: l10n?.storyReplyToStory ?? 'Reply to story...',
                    hintStyle: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: AppFontSize.callout,
                    ),
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.spacing,
                      vertical: 10,
                    ),
                    isDense: true,
                  ),
                  textInputAction: TextInputAction.send,
                  onSubmitted: _handleReplySubmit,
                ),
              ),
            ),
            const SizedBox(width: AppDimensions.spacingS),
            IconButton(
              onPressed: _isSendingReply
                  ? null
                  : () => _handleReplySubmit(_replyController.text),
              icon: const Icon(Icons.send, color: Colors.white, size: 22),
              tooltip: l10n?.commonSend ?? 'Send',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            ),
          ],
        ),
      );
    }

    return const SizedBox(height: AppDimensions.spacing);
  }

  Future<void> _handleReplySubmit(String text) async {
    final message = text.trim();
    if (message.isEmpty || _isSendingReply) return;

    setState(() {
      _isSendingReply = true;
    });

    var succeeded = false;
    try {
      succeeded =
          await (widget.onReply?.call(message) ?? Future<bool>.value(false));
    } catch (_) {
      succeeded = false;
    }

    if (!mounted) return;

    setState(() {
      _isSendingReply = false;
      if (succeeded) {
        _replyController.clear();
      }
    });

    if (succeeded) {
      _replyFocusNode.unfocus();
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          S.of(context)?.ui3StoryReplySendFailed ??
              'Failed to send story reply',
        ),
      ),
    );
  }

  Future<void> _confirmDeleteStory() async {
    final onDelete = widget.onDeleteStory;
    if (onDelete == null || _isDeletingStory) {
      return;
    }
    final l10n = S.of(context);
    setState(() => _isCovered = true);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
        ),
        title: Text(l10n?.commonDelete ?? 'Delete'),
        content: Text(l10n?.ui3StoryDeleteConfirm ?? 'Delete this story?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            key: const Key('story_delete_confirm_button'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n?.commonDelete ?? 'Delete'),
          ),
        ],
      ),
    );

    if (!mounted) return;
    setState(() => _isCovered = false);
    if (confirmed != true) {
      return;
    }

    setState(() {
      _isDeletingStory = true;
    });

    final deleted = await onDelete();
    if (!mounted) return;

    setState(() {
      _isDeletingStory = false;
    });

    if (deleted) {
      widget.onClose();
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n?.ui3StoryDeleteFailed ?? 'Failed to delete story'),
      ),
    );
  }

  /// 格式化时间为 "X 小时前" 等格式
  String _formatTimeAgo(BuildContext context, DateTime dateTime) {
    final l10n = S.of(context);
    final now = DateTime.now();
    final diff = now.difference(dateTime);

    if (diff.inMinutes < 1) {
      return l10n?.chatJustNow ?? 'Just now';
    } else if (diff.inMinutes < 60) {
      return l10n?.momentMinutesAgo(diff.inMinutes) ?? '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return l10n?.momentHoursAgo(diff.inHours) ?? '${diff.inHours}h ago';
    } else {
      return l10n?.momentDaysAgo(diff.inDays) ?? '${diff.inDays}d ago';
    }
  }
}
