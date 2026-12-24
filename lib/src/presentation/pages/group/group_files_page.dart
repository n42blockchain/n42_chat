import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/extensions/string_extension.dart';
import '../../../core/services/download_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/matrix_utils.dart' as mx_utils;
import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../../domain/entities/group_file_entity.dart';
import '../../../domain/repositories/message_repository.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/me_style_widgets.dart';
import '../../widgets/community/community_parts.dart';
import '../media/media_preview_page.dart';
import '../../../core/theme/app_dimensions.dart';

/// 群文件页面
class GroupFilesPage extends StatefulWidget {
  final String roomId;
  final String groupName;

  /// 嵌入模式：为 true 时不显示 Scaffold+AppBar，仅返回内容部分
  final bool embedded;

  const GroupFilesPage({
    super.key,
    required this.roomId,
    required this.groupName,
    this.embedded = false,
  });

  @override
  State<GroupFilesPage> createState() => _GroupFilesPageState();
}

class _GroupFilesPageState extends State<GroupFilesPage> {
  final IMessageRepository _messageRepository =
      GetIt.instance<IMessageRepository>();
  final DownloadService _downloadService = GetIt.instance<DownloadService>();

  static const _filters = [
    null,
    GroupFileType.document,
    GroupFileType.image,
    GroupFileType.video,
  ];

  List<GroupFileEntity> _files = [];
  bool _isLoading = true;
  bool _loadFailed = false;
  GroupFileType? _currentFilter;

  @override
  void initState() {
    super.initState();
    _loadFiles();
  }

  /// Always loads every type: the chips filter this one list.
  Future<void> _loadFiles() async {
    setState(() {
      _isLoading = _files.isEmpty;
      _loadFailed = false;
    });

    try {
      final files = await _messageRepository.getRoomFiles(widget.roomId);
      if (!mounted) return;
      setState(() {
        _files = files;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadFailed = true;
      });
      if (_files.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(S.of(context)?.commonLoadFailed ?? 'Load failed'),
          ),
        );
      }
    }
  }

  Map<String, String> _buildAuthHeaders(String? url) {
    return mx_utils.MatrixUtils.buildAuthenticatedMediaHeaders(
      url,
      client: MatrixClientManager.instance.client,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    final content = Column(
      children: [
        CommunityFilterBar(
          labels: [
            l10n?.commonAll ?? 'All',
            l10n?.groupDocuments ?? 'Docs',
            l10n?.groupImages ?? 'Images',
            l10n?.groupVideos ?? 'Videos',
          ],
          selectedIndex: _filters.indexOf(_currentFilter),
          onSelected: (index) =>
              setState(() => _currentFilter = _filters[index]),
        ),
        Expanded(child: _buildBody()),
      ],
    );
    // 嵌入模式：不显示 Scaffold+AppBar，仅返回内容部分
    if (widget.embedded) return content;

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(title: l10n?.groupFiles ?? 'Group Files'),
      body: content,
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const CommunityListSkeleton();
    if (_loadFailed && _files.isEmpty) {
      return CommunityErrorState(onRetry: _loadFiles);
    }

    final files = [
      for (final file in _files)
        if (_currentFilter == null || file.fileType == _currentFilter) file,
    ];
    if (files.isEmpty) {
      return N42EmptyState(
        icon: Icons.folder_open_outlined,
        iconSize: 56,
        title: S.of(context)?.groupNoFiles ?? 'No files',
        description:
            S.of(context)?.groupNoFilesDescription ??
            'No files in this group yet',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadFiles,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          CommunitySliverCard(
            itemCount: files.length,
            itemBuilder: (context, index) => _buildFileItem(files[index]),
          ),
          const SliverToBoxAdapter(
            child: SizedBox(height: AppDimensions.spacingXL),
          ),
        ],
      ),
    );
  }

  Widget _buildFileItem(GroupFileEntity file) {
    return CommunityRow(
      leading: meIconBox(context, switch (file.fileType) {
        GroupFileType.image => Icons.image_outlined,
        GroupFileType.video => Icons.videocam_outlined,
        GroupFileType.audio => Icons.audiotrack_outlined,
        GroupFileType.document => Icons.description_outlined,
        GroupFileType.archive => Icons.folder_zip_outlined,
        GroupFileType.other => Icons.insert_drive_file_outlined,
      }),
      title: file.name,
      subtitle: [
        file.formattedSize,
        _formatDate(file.sentAt),
        if (file.senderName != null) file.senderName!,
      ].join(' · '),
      trailing: IconButton(
        icon: Icon(
          Icons.download_outlined,
          color: AppColors.primaryOf(context),
        ),
        tooltip: S.of(context)?.chatDownload ?? 'Download',
        onPressed: () => _downloadFile(file),
      ),
      onTap: () => _openFile(file),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    if (date.year == now.year &&
        date.month == now.month &&
        date.day == now.day) {
      return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    }
    if (date.year == now.year) {
      return '${date.month}/${date.day}';
    }
    return '${date.year}/${date.month}/${date.day}';
  }

  void _openFile(GroupFileEntity file) {
    final url = file.httpUrl;
    if (url == null) return;
    if (!file.isImage && !file.isVideo) {
      _downloadFile(file);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => file.isVideo
            ? MediaPreviewPage(
                items: [
                  MediaItem(
                    url: url,
                    thumbnailUrl: file.thumbnailUrl,
                    isVideo: true,
                    senderName: file.senderName,
                    sentAt: file.sentAt,
                  ),
                ],
              )
            : Scaffold(
                appBar: N42AppBar(title: file.name),
                body: Center(
                  child: InteractiveViewer(
                    child: Image.network(
                      url,
                      headers: _buildAuthHeaders(url),
                      errorBuilder: (context, _, _) => Text(
                        S.of(context)?.ui3ImageUnavailable ??
                            'Image unavailable',
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  void _downloadFile(GroupFileEntity file) async {
    if (file.httpUrl == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          S.of(context)?.groupDownloadStarted(file.name) ??
              'Downloading ${file.name}...',
        ),
      ),
    );

    try {
      final downloadDir = await DownloadService.getDownloadDirectory();
      // The name comes from the sender and must not leave the directory.
      final savePath = '$downloadDir/${file.name.asSafeFileName}';
      final taskId = await _downloadService.download(
        url: file.httpUrl!,
        savePath: savePath,
        fileName: file.name,
        headers: _buildAuthHeaders(file.httpUrl),
      );
      final task = await _downloadService.waitForTaskCompletion(taskId);
      if (task.status != DownloadStatus.completed) {
        throw Exception(task.error ?? 'Download failed');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${S.of(context)?.downloadFailed ?? 'Download failed'}: $e',
            ),
            backgroundColor: AppColors.errorFill,
          ),
        );
      }
    }
  }
}
