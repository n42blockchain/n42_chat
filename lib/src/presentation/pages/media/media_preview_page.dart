import 'dart:async';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/utils/matrix_utils.dart' as mx_utils;
import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../../core/utils/debug_log.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../widgets/media/media_load_error.dart';

/// 媒体项数据
class MediaItem {
  final String url;
  final String? thumbnailUrl;
  final String? heroTag;
  final bool isVideo;
  final String? caption;
  final String? senderName;
  final DateTime? sentAt;

  const MediaItem({
    required this.url,
    this.thumbnailUrl,
    this.heroTag,
    this.isVideo = false,
    this.caption,
    this.senderName,
    this.sentAt,
  });
}

/// 全屏媒体预览页面
///
/// 支持图片缩放/平移和视频播放
/// 手势：上滑关闭、左右切换
class MediaPreviewPage extends StatefulWidget {
  final List<MediaItem> items;
  final int initialIndex;
  final VoidCallback? onDownload;
  final void Function(int index)? onForward;

  const MediaPreviewPage({
    super.key,
    required this.items,
    this.initialIndex = 0,
    this.onDownload,
    this.onForward,
  });

  @override
  State<MediaPreviewPage> createState() => _MediaPreviewPageState();
}

class _MediaPreviewPageState extends State<MediaPreviewPage> {
  late PageController _pageController;
  late int _currentIndex;
  bool _showToolbar = true;
  VideoPlayerController? _videoController;
  String? _videoError;

  /// Part of the image key: a new value makes a failed image load again.
  int _imageAttempt = 0;
  http.Client? _downloadClient;

  /// Bumped on every page change; an older load must not start playing.
  int _videoGeneration = 0;
  // 累计创建的临时文件，在 dispose 时统一清理
  final _tempFiles = <File>[];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, widget.items.length - 1);
    _pageController = PageController(initialPage: _currentIndex);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    if (widget.items[_currentIndex].isVideo) {
      _initVideoPlayer(widget.items[_currentIndex].url);
    }
  }

  @override
  void dispose() {
    _downloadClient?.close();
    _videoController?.dispose();
    for (final f in _tempFiles) {
      f.delete().ignore();
    }
    _pageController.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  Future<void> _initVideoPlayer(String url) async {
    final generation = ++_videoGeneration;
    bool isStale() => !mounted || generation != _videoGeneration;

    VideoPlayerController? controller;
    try {
      final headers = mx_utils.MatrixUtils.buildAuthenticatedMediaHeaders(
        url,
        client: getIt<MatrixClientManager>().client,
      );

      // iOS：AVFoundation 在 HTTP 重定向时丢弃 Authorization header，
      // 需要先将视频流式下载至临时文件再播放。
      if (Platform.isIOS && headers.isNotEmpty) {
        final file = await _downloadVideo(url, headers);
        if (isStale()) return;
        controller = file != null
            ? VideoPlayerController.file(file)
            : VideoPlayerController.networkUrl(Uri.parse(url));
      } else {
        controller = VideoPlayerController.networkUrl(
          Uri.parse(url),
          httpHeaders: headers,
        );
      }

      await controller.initialize();
      if (isStale()) {
        await controller.dispose();
        return;
      }
      setState(() => _videoController = controller);
      await controller.play();
    } catch (e) {
      debugLog('Video player init failed: $e');
      if (_videoController != controller) controller?.dispose().ignore();
      if (!isStale()) setState(() => _videoError = e.toString());
    }
  }

  /// Returns null when the download fails; the caller falls back to the URL.
  Future<File?> _downloadVideo(String url, Map<String, String> headers) async {
    final httpClient = _downloadClient = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(url));
      request.headers.addAll(headers);
      final streamResponse = await httpClient.send(request);
      if (streamResponse.statusCode != 200) {
        debugLog(
          'iOS video download returned ${streamResponse.statusCode}, falling back',
        );
        return null;
      }
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/preview_${DateTime.now().millisecondsSinceEpoch}.mp4',
      );
      if (mounted) _tempFiles.add(file);
      final sink = file.openWrite();
      await streamResponse.stream.pipe(sink);
      await sink.close();
      if (!mounted) file.delete().ignore();
      return file;
    } catch (e) {
      debugLog('iOS video download error, falling back: $e');
      return null;
    } finally {
      httpClient.close();
    }
  }

  void _onPageChanged(int index) {
    _videoGeneration++;
    _downloadClient?.close();
    _videoController?.dispose();
    setState(() {
      _currentIndex = index;
      _videoController = null;
      _videoError = null;
    });

    if (widget.items[index].isVideo) {
      _initVideoPlayer(widget.items[index].url);
    }
  }

  void _retryVideo() {
    _videoController?.dispose();
    setState(() {
      _videoController = null;
      _videoError = null;
    });
    _initVideoPlayer(widget.items[_currentIndex].url);
  }

  void _toggleToolbar() {
    setState(() {
      _showToolbar = !_showToolbar;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 媒体内容
          GestureDetector(
            onTap: _toggleToolbar,
            onVerticalDragEnd: (details) {
              if (details.primaryVelocity != null &&
                  details.primaryVelocity!.abs() > 300) {
                Navigator.of(context).pop();
              }
            },
            child: PageView.builder(
              controller: _pageController,
              itemCount: widget.items.length,
              onPageChanged: _onPageChanged,
              itemBuilder: (context, index) {
                final item = widget.items[index];
                return item.isVideo
                    ? _buildVideoView(item, index == _currentIndex)
                    : _buildImageView(item);
              },
            ),
          ),

          // 顶部工具栏
          if (_showToolbar)
            Positioned(top: 0, left: 0, right: 0, child: _buildTopBar()),

          // 底部工具栏（没有可用操作时不占位）
          if (_showToolbar &&
              (widget.onDownload != null || widget.onForward != null))
            Positioned(bottom: 0, left: 0, right: 0, child: _buildBottomBar()),
        ],
      ),
    );
  }

  Widget _buildImageView(MediaItem item) {
    return InteractiveViewer(
      minScale: 0.5,
      maxScale: 4.0,
      child: Center(
        child: CachedNetworkImage(
          key: ValueKey('${item.url}#$_imageAttempt'),
          imageUrl: item.url,
          fit: BoxFit.contain,
          httpHeaders: _authHeaders(item.url),
          placeholder: (_, _) => _buildPoster(item, loading: true),
          errorWidget: (_, _, _) => MediaLoadError(
            message:
                S.of(context)?.chatFailedToLoadImage ?? 'Failed to load image',
            onRetry: () => setState(() => _imageAttempt++),
          ),
        ),
      ),
    );
  }

  Map<String, String> _authHeaders(String url) =>
      mx_utils.MatrixUtils.buildAuthenticatedMediaHeaders(
        url,
        client: MatrixClientManager.instance.client,
      );

  /// The already cached thumbnail stands in while the full media loads.
  Widget _buildPoster(MediaItem item, {required bool loading}) {
    final thumbnail = item.thumbnailUrl;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (thumbnail != null && thumbnail.isNotEmpty)
          CachedNetworkImage(
            imageUrl: thumbnail,
            fit: BoxFit.contain,
            httpHeaders: _authHeaders(thumbnail),
            errorWidget: (_, _, _) => const SizedBox.shrink(),
          ),
        if (loading)
          const Center(child: CircularProgressIndicator(color: Colors.white)),
      ],
    );
  }

  Widget _buildVideoView(MediaItem item, bool isCurrent) {
    if (isCurrent && _videoError != null) {
      return MediaLoadError(
        message: S.of(context)?.chatVideoLoadFailed ?? 'Video load failed',
        detail: _videoError,
        onRetry: _retryVideo,
      );
    }
    final controller = _videoController;
    if (!isCurrent || controller == null || !controller.value.isInitialized) {
      return _buildPoster(item, loading: isCurrent);
    }

    return Center(
      child: AspectRatio(
        aspectRatio: controller.value.aspectRatio,
        child: Stack(
          alignment: Alignment.center,
          children: [
            VideoPlayer(controller),
            // Listens to the player, so the button also returns at the end.
            ValueListenableBuilder<VideoPlayerValue>(
              valueListenable: controller,
              builder: (context, value, child) => Semantics(
                button: true,
                label: value.isPlaying
                    ? (S.of(context)?.a11yPause ?? 'Pause')
                    : (S.of(context)?.a11yPlay ?? 'Play'),
                child: GestureDetector(
                  onTap: () =>
                      value.isPlaying ? controller.pause() : controller.play(),
                  child: AnimatedOpacity(
                    opacity: value.isPlaying ? 0.0 : 1.0,
                    duration: AppDimensions.animationFast,
                    child: child,
                  ),
                ),
              ),
              child: Container(
                padding: const EdgeInsets.all(AppDimensions.spacingM),
                decoration: const BoxDecoration(
                  color: Colors.black45,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow,
                  color: Colors.white,
                  size: 48,
                ),
              ),
            ),
            // 视频进度条
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: VideoProgressIndicator(
                controller,
                allowScrubbing: true,
                colors: const VideoProgressColors(
                  playedColor: Colors.white,
                  bufferedColor: Colors.white24,
                  backgroundColor: Colors.white10,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    final item = widget.items[_currentIndex];
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top,
        right: AppDimensions.spacing,
        bottom: AppDimensions.spacingXL,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.black54, Colors.transparent],
        ),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            tooltip: S.of(context)?.a11yBack ?? 'Back',
            onPressed: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (item.senderName != null)
                  Text(
                    item.senderName!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: AppFontSize.body,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                if (item.sentAt != null)
                  Text(
                    _formatDate(item.sentAt!),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: AppFontSize.footnote,
                    ),
                  ),
              ],
            ),
          ),
          if (widget.items.length > 1)
            Text(
              '${_currentIndex + 1} / ${widget.items.length}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: AppFontSize.subheadline,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).padding.bottom + 8,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Colors.black54, Colors.transparent],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          if (widget.onDownload != null)
            IconButton(
              icon: const Icon(Icons.download, color: Colors.white),
              tooltip: S.of(context)?.chatDownload ?? 'Download',
              onPressed: widget.onDownload,
            ),
          if (widget.onForward != null)
            IconButton(
              icon: const Icon(Icons.forward, color: Colors.white),
              tooltip: S.of(context)?.commonForward ?? 'Forward',
              onPressed: () => widget.onForward!(_currentIndex),
            ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')} '
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}
