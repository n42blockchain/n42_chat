import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as path;

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/services/download_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_colors.dart';
import '../../../core/utils/matrix_utils.dart' as mx_utils;
import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../../domain/entities/media_folder_entity.dart';
import '../../../domain/entities/message_entity.dart';
import '../../widgets/common/common_widgets.dart';
import '../chat/viewers/pdf_viewer_page.dart';
import 'media_preview_page.dart';
import '../../../core/theme/app_dimensions.dart';

/// 媒体画廊页面
///
/// 展示某个房间内所有分享的媒体文件
/// 支持按类型过滤（图片、视频、文件、音频）
/// 按日期分组展示
class MediaGalleryPage extends StatefulWidget {
  /// 房间名称
  final String roomName;

  /// 房间 ID
  final String roomId;

  /// 所有媒体消息（由外部传入）
  final List<MessageEntity> mediaMessages;

  const MediaGalleryPage({
    super.key,
    required this.roomName,
    required this.roomId,
    this.mediaMessages = const [],
  });

  @override
  State<MediaGalleryPage> createState() => _MediaGalleryPageState();
}

class _MediaGalleryPageState extends State<MediaGalleryPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  MediaFilterType _currentFilter = MediaFilterType.all;

  static const _filters = [
    MediaFilterType.all,
    MediaFilterType.images,
    MediaFilterType.videos,
    MediaFilterType.files,
    MediaFilterType.audio,
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _filters.length, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() => _currentFilter = _filters[_tabController.index]);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<MessageEntity> get _filteredMessages {
    switch (_currentFilter) {
      case MediaFilterType.all:
        return widget.mediaMessages;
      case MediaFilterType.images:
        return widget.mediaMessages
            .where((m) => m.type == MessageType.image)
            .toList();
      case MediaFilterType.videos:
        return widget.mediaMessages
            .where((m) => m.type == MessageType.video)
            .toList();
      case MediaFilterType.files:
        return widget.mediaMessages
            .where((m) => m.type == MessageType.file)
            .toList();
      case MediaFilterType.audio:
        return widget.mediaMessages
            .where(
              (m) => m.type == MessageType.audio || m.type == MessageType.voice,
            )
            .toList();
    }
  }

  List<MediaDateGroup> _groupByDate(List<MessageEntity> messages) {
    final groups = <String, List<MessageEntity>>{};

    for (final msg in messages) {
      final key = DateFormat('yyyy-MM-dd').format(msg.timestamp);
      groups.putIfAbsent(key, () => []).add(msg);
    }

    return groups.entries.map((e) {
      return MediaDateGroup(date: DateTime.parse(e.key), items: e.value);
    }).toList()..sort((a, b) => b.date.compareTo(a.date));
  }

  List<MediaItem> get _previewItems => _filteredMessages
      .where(
        (message) =>
            message.type == MessageType.image ||
            message.type == MessageType.video,
      )
      .map(_toMediaItem)
      .whereType<MediaItem>()
      .toList();

  @override
  Widget build(BuildContext context) {
    final messages = _filteredMessages;

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: S.of(context)?.chatMediaGallery ?? 'Media Gallery',
        showBackButton: true,
        onBackPressed: () => Navigator.pop(context),
      ),
      body: Column(
        children: [
          // 类型过滤 Tab
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              dividerHeight: 0,
              labelColor: AppColors.primaryOnTintOf(context),
              unselectedLabelColor: context.textSecondary,
              indicatorColor: AppColors.primaryOf(context),
              tabs: [
                Tab(text: S.of(context)?.mediaAll ?? 'All'),
                Tab(text: S.of(context)?.mediaImages ?? 'Images'),
                Tab(text: S.of(context)?.mediaVideos ?? 'Videos'),
                Tab(text: S.of(context)?.mediaFiles ?? 'Files'),
                Tab(text: S.of(context)?.mediaAudio ?? 'Audio'),
              ],
            ),
          ),

          // 统计
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spacing,
              vertical: AppDimensions.spacingS,
            ),
            child: Row(
              children: [
                Text(
                  S.of(context)?.mediaItemsCount(messages.length) ??
                      '${messages.length} items',
                  style: TextStyle(
                    fontSize: AppFontSize.footnote,
                    color: context.textSecondary,
                  ),
                ),
              ],
            ),
          ),

          // 内容
          Expanded(
            child: messages.isEmpty
                ? N42EmptyState(
                    icon: _getFilterIcon(),
                    title: S.of(context)?.mediaNoMediaFound ?? 'No media found',
                    iconSize: 64,
                  )
                : _buildContent(_groupByDate(messages)),
          ),
        ],
      ),
    );
  }

  IconData _getFilterIcon() {
    switch (_currentFilter) {
      case MediaFilterType.all:
        return Icons.perm_media_outlined;
      case MediaFilterType.images:
        return Icons.image_outlined;
      case MediaFilterType.videos:
        return Icons.videocam_outlined;
      case MediaFilterType.files:
        return Icons.insert_drive_file_outlined;
      case MediaFilterType.audio:
        return Icons.audiotrack_outlined;
    }
  }

  Widget _buildContent(List<MediaDateGroup> groups) {
    final isGridView =
        _currentFilter == MediaFilterType.all ||
        _currentFilter == MediaFilterType.images ||
        _currentFilter == MediaFilterType.videos;

    // Slivers, not a grid per day: a busy day would otherwise build every tile.
    return CustomScrollView(
      key: ValueKey(_currentFilter),
      slivers: [
        for (final group in groups) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.spacing,
                AppDimensions.spacing,
                AppDimensions.spacing,
                AppDimensions.spacingS,
              ),
              child: Text(
                _formatDateHeader(group.date),
                style: TextStyle(
                  fontSize: AppFontSize.subheadline,
                  fontWeight: FontWeight.w600,
                  color: ChatColors.of(context).dateHeaderText,
                ),
              ),
            ),
          ),
          if (isGridView)
            SliverPadding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.spacing,
              ),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 4,
                  mainAxisSpacing: 4,
                ),
                itemCount: group.items.length,
                itemBuilder: (context, index) {
                  final message = group.items[index];
                  return message.type == MessageType.image ||
                          message.type == MessageType.video
                      ? _buildMediaGridItem(message)
                      : _buildFileGridItem(message);
                },
              ),
            )
          else
            SliverList.builder(
              itemCount: group.items.length,
              itemBuilder: (context, index) =>
                  _buildFileListItem(group.items[index]),
            ),
        ],
        SliverPadding(
          padding: EdgeInsets.only(
            bottom:
                MediaQuery.paddingOf(context).bottom + AppDimensions.spacing,
          ),
        ),
      ],
    );
  }

  /// Tile width in physical pixels. Height follows the aspect ratio, so a
  /// panorama is decoded a bit soft instead of at full size.
  int get _tileDecodeWidth =>
      (MediaQuery.sizeOf(context).width /
              3 *
              MediaQuery.devicePixelRatioOf(context) *
              1.5)
          .round();

  /// Build auth headers only for homeserver URLs
  Map<String, String> _buildAuthHeaders(String? url) {
    return mx_utils.MatrixUtils.buildAuthenticatedMediaHeaders(
      url,
      client: MatrixClientManager.instance.client,
    );
  }

  /// Files and audio under "All": their own icon and name, not a photo
  /// placeholder, and a tap opens them like in the Files tab.
  Widget _buildFileGridItem(MessageEntity message) {
    final meta = message.metadata;
    return Material(
      color: context.surfaceColor,
      borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openFileMessage(message),
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.spacingS),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _getFileIcon(message),
                color: AppColors.primaryOf(context),
                size: 32,
              ),
              const SizedBox(height: AppDimensions.spacingS),
              Flexible(
                child: Text(
                  meta?.fileName ??
                      S.of(context)?.chatUnknownFile ??
                      'Unknown file',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: AppFontSize.caption1,
                    color: context.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMediaGridItem(MessageEntity message) {
    final isDark = context.isDarkMode;
    final thumbnailUrl = _resolveThumbnailUrl(message);
    final headers = _buildAuthHeaders(thumbnailUrl);
    final isVideo = message.type == MessageType.video;

    return MergeSemantics(
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.placeholderOf(isDark),
          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (thumbnailUrl != null)
              CachedNetworkImage(
                imageUrl: thumbnailUrl,
                fit: BoxFit.cover,
                httpHeaders: headers,
                memCacheWidth: _tileDecodeWidth,
                placeholder: (_, _) =>
                    Container(color: AppColors.placeholderOf(isDark)),
                errorWidget: (_, _, _) => Icon(
                  isVideo ? Icons.videocam : Icons.image,
                  color: context.textSecondary,
                  size: 32,
                ),
              )
            else
              Icon(
                isVideo ? Icons.videocam : Icons.image,
                color: context.textSecondary,
                size: 32,
              ),
            // 视频标记
            if (isVideo)
              Positioned(
                bottom: 4,
                right: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.spacingXS,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.play_arrow,
                        size: 12,
                        color: Colors.white,
                      ),
                      if (message.metadata?.formattedDuration.isNotEmpty ==
                          true) ...[
                        const SizedBox(width: 2),
                        Text(
                          message.metadata!.formattedDuration,
                          style: const TextStyle(
                            fontSize: AppFontSize.caption2,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            // Ink layer above the thumbnail so the pressed state is visible.
            Positioned.fill(
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: () => _openMediaPreview(message),
                  child: Semantics(
                    label: isVideo
                        ? (S.of(context)?.mediaVideos ?? 'Videos')
                        : (S.of(context)?.mediaImages ?? 'Images'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFileListItem(MessageEntity message) {
    final meta = message.metadata;
    final fileName =
        meta?.fileName ?? S.of(context)?.chatUnknownFile ?? 'Unknown file';
    final fileSize = meta?.formattedSize ?? '';

    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: ChatColors.of(context).placeholderTile,
          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        ),
        child: Icon(_getFileIcon(message), color: AppColors.primaryOf(context)),
      ),
      title: Text(
        fileName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: context.textPrimary,
          fontSize: AppFontSize.callout,
        ),
      ),
      subtitle: Text(
        [if (fileSize.isNotEmpty) fileSize, message.senderName].join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: AppFontSize.footnote,
          color: context.textSecondary,
        ),
      ),
      onTap: () {
        _openFileMessage(message);
      },
    );
  }

  void _openFileMessage(MessageEntity message) {
    final meta = message.metadata;
    final fileName = meta?.fileName ?? 'Unknown file';
    final mimeType = meta?.mimeType?.toLowerCase();
    final fileUrl = _resolveMediaUrl(meta?.httpUrl ?? meta?.mediaUrl);
    if (fileUrl == null) return;

    final isPdf =
        mimeType?.contains('pdf') == true ||
        fileName.toLowerCase().endsWith('.pdf');
    if (isPdf) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PdfViewerPage(
            fileName: fileName,
            url: fileUrl,
            headers: _buildAuthHeaders(fileUrl),
          ),
        ),
      );
      return;
    }

    unawaited(_downloadFile(message, fileUrl));
  }

  Future<void> _downloadFile(MessageEntity message, String fileUrl) async {
    final messenger = ScaffoldMessenger.of(context);
    // The name comes from the sender: keep only its last path segment.
    final sentName = path.posix.basename(
      (message.metadata?.fileName ?? '').replaceAll(r'\', '/'),
    );
    final fileName = const {'', '.', '..', '/'}.contains(sentName)
        ? 'download.bin'
        : sentName;

    messenger.showSnackBar(
      SnackBar(
        content: Text(S.of(context)?.downloading ?? 'Downloading...'),
        duration: const Duration(seconds: 1),
      ),
    );

    try {
      final downloadService = getIt<DownloadService>();
      final downloadDir = await DownloadService.getDownloadDirectory();
      final savePath = '$downloadDir/$fileName';

      final taskId = await downloadService.download(
        url: fileUrl,
        savePath: savePath,
        fileName: fileName,
        headers: _buildAuthHeaders(fileUrl),
      );
      final task = await downloadService.waitForTaskCompletion(taskId);
      if (task.status != DownloadStatus.completed) {
        throw Exception(task.error ?? 'Download failed');
      }

      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(S.of(context)?.downloadComplete ?? 'Download complete'),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '${S.of(context)?.downloadFailed ?? 'Download failed'}: $e',
          ),
          backgroundColor: AppColors.errorFill,
        ),
      );
    }
  }

  void _openMediaPreview(MessageEntity message) {
    final previewItems = _previewItems;
    final initialIndex = previewItems.indexWhere(
      (item) => item.heroTag == message.id,
    );
    if (initialIndex < 0) return;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            MediaPreviewPage(items: previewItems, initialIndex: initialIndex),
      ),
    );
  }

  MediaItem? _toMediaItem(MessageEntity message) {
    final mediaUrl = _resolveMediaUrl(
      message.metadata?.httpUrl ?? message.metadata?.mediaUrl,
    );
    if (mediaUrl == null) return null;

    return MediaItem(
      url: mediaUrl,
      thumbnailUrl: _resolveThumbnailUrl(message),
      heroTag: message.id,
      isVideo: message.type == MessageType.video,
      caption: message.content,
      senderName: message.senderName,
      sentAt: message.timestamp,
    );
  }

  String? _resolveThumbnailUrl(MessageEntity message) {
    return _resolveMediaUrl(
      message.metadata?.thumbnailUrl ??
          message.metadata?.httpUrl ??
          message.metadata?.mediaUrl,
      width: 400,
      height: 400,
    );
  }

  String? _resolveMediaUrl(String? url, {int? width, int? height}) {
    if (url == null || url.isEmpty) return null;
    if (!url.startsWith('mxc://')) return url;

    return mx_utils.MatrixUtils.mxcToHttp(
      url,
      client: MatrixClientManager.instance.client,
      width: width,
      height: height,
    );
  }

  IconData _getFileIcon(MessageEntity message) {
    if (message.type == MessageType.audio ||
        message.type == MessageType.voice) {
      return Icons.audiotrack;
    }
    final mimeType = message.metadata?.mimeType;
    if (mimeType == null) return Icons.insert_drive_file;
    if (mimeType.startsWith('audio/')) return Icons.audiotrack;
    if (mimeType.startsWith('video/')) return Icons.videocam;
    if (mimeType.startsWith('image/')) return Icons.image;
    if (mimeType.contains('pdf')) return Icons.picture_as_pdf;
    if (mimeType.contains('word') || mimeType.contains('document')) {
      return Icons.description;
    }
    if (mimeType.contains('sheet') || mimeType.contains('excel')) {
      return Icons.table_chart;
    }
    if (mimeType.contains('zip') ||
        mimeType.contains('rar') ||
        mimeType.contains('tar')) {
      return Icons.folder_zip;
    }
    return Icons.insert_drive_file;
  }

  String _formatDateHeader(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateOnly = DateTime(date.year, date.month, date.day);

    final l10n = S.of(context);
    final locale = l10n?.localeName;
    if (dateOnly == today) return l10n?.favoriteToday ?? 'Today';
    if (dateOnly == today.subtract(const Duration(days: 1))) {
      return l10n?.favoriteYesterday ?? 'Yesterday';
    }
    if (date.year == now.year) return DateFormat.MMMd(locale).format(date);
    return DateFormat.yMMMd(locale).format(date);
  }
}
