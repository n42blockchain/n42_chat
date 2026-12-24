import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/services/storage_manager_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/chat_colors.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../../core/theme/app_icons.dart';
import '../../../data/datasources/local/media_metadata_database.dart';
import '../../blocs/storage/storage_management_bloc.dart';
import '../../blocs/storage/storage_management_event.dart';
import '../../blocs/storage/storage_management_state.dart';
import '../../../core/theme/app_dimensions.dart';

import '../../../core/theme/chat_card_decoration.dart';

/// 房间存储详情页
class RoomStorageDetailPage extends StatefulWidget {
  final String roomId;
  final String roomName;

  const RoomStorageDetailPage({
    super.key,
    required this.roomId,
    required this.roomName,
  });

  @override
  State<RoomStorageDetailPage> createState() => _RoomStorageDetailPageState();
}

class _RoomStorageDetailPageState extends State<RoomStorageDetailPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final Set<String> _selectedFiles = {};
  String? _currentCategory;
  bool _deleteRequested = false;

  static const _tabs = ['All', 'Images', 'Videos', 'Files'];
  static const _categories = [null, 'image', 'video', 'document'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _tabController.addListener(_onTabChanged);
    context.read<StorageManagementBloc>().add(
      LoadRoomMediaDetail(roomId: widget.roomId),
    );
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    setState(() {
      _currentCategory = _categories[_tabController.index];
      _selectedFiles.clear();
    });
    context.read<StorageManagementBloc>().add(
      LoadRoomMediaDetail(
        roomId: widget.roomId,
        filterCategory: _currentCategory,
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// Localized labels for [_tabs] (same order).
  List<String> _tabLabels(BuildContext context) {
    final l10n = S.of(context);
    return [
      l10n?.mediaAll ?? _tabs[0],
      l10n?.mediaImages ?? _tabs[1],
      l10n?.mediaVideos ?? _tabs[2],
      l10n?.mediaFiles ?? _tabs[3],
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: AppBar(
        backgroundColor: context.navBarColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          widget.roomName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: context.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w600,
            height: 1.3,
          ),
        ),
        leading: IconButton(
          icon: Icon(AppIcons.back, color: context.textPrimary, size: 20),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => Navigator.pop(context),
        ),
        bottom: TabBar(
          controller: _tabController,
          // Brand label text needs the 4.5:1 shade on the app bar.
          labelColor: AppColors.primaryOnTintOf(context),
          unselectedLabelColor: context.textSecondary,
          indicatorColor: AppColors.primaryOf(context),
          tabs: _tabLabels(context).map((t) => Tab(text: t)).toList(),
        ),
      ),
      body: BlocConsumer<StorageManagementBloc, StorageManagementState>(
        listenWhen: (previous, current) =>
            _deleteRequested &&
            (previous.isCleaning != current.isCleaning ||
                previous.lastCleanupResult != current.lastCleanupResult ||
                previous.error != current.error),
        listener: (context, state) {
          if (!_deleteRequested || state.isCleaning) return;
          final messenger = ScaffoldMessenger.of(context);
          final error = state.error;
          final cleanupResult = state.lastCleanupResult;
          setState(() {
            _deleteRequested = false;
            if (error == null && cleanupResult != null) {
              _selectedFiles.clear();
            }
          });
          if (error != null) {
            messenger.showSnackBar(
              SnackBar(
                content: Text(error),
                backgroundColor: AppColors.errorFill,
              ),
            );
            return;
          }
          if (cleanupResult != null) {
            messenger.showSnackBar(
              SnackBar(
                content: Text(
                  S
                          .of(context)
                          ?.storageFreed(
                            StorageInfo.formatSize(cleanupResult.bytesFreed),
                            cleanupResult.filesDeleted,
                          ) ??
                      'Freed ${StorageInfo.formatSize(cleanupResult.bytesFreed)} (${cleanupResult.filesDeleted} files)',
                ),
                // Darkened green keeps the white label at 4.5:1.
                backgroundColor: ChatContrast.fillForWhiteText(
                  AppColors.success,
                ),
              ),
            );
          }
        },
        builder: (context, state) {
          return Column(
            children: [
              // 房间存储头部
              _RoomStorageHeader(state: state),
              // 文件列表
              Expanded(
                child: state.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _MediaFileList(
                        files: state.roomMediaFiles,
                        selectedFiles: _selectedFiles,
                        onSelectionChanged: (paths) {
                          setState(() {
                            _selectedFiles.clear();
                            _selectedFiles.addAll(paths);
                          });
                        },
                      ),
              ),
              // 选择操作栏
              if (_selectedFiles.isNotEmpty)
                _SelectionActionBar(
                  selectedCount: _selectedFiles.length,
                  isCleaning: state.isCleaning,
                  onDelete: () => _deleteSelected(context),
                  onClearSelection: () {
                    setState(() => _selectedFiles.clear());
                  },
                ),
            ],
          );
        },
      ),
    );
  }

  void _deleteSelected(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.of(context)?.commonDelete ?? 'Delete'),
        content: Text(
          S.of(context)?.storageDeleteSelected(_selectedFiles.length) ??
              'Delete ${_selectedFiles.length} selected files? They can be re-downloaded from the server.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              setState(() => _deleteRequested = true);
              context.read<StorageManagementBloc>().add(
                DeleteSelectedFiles(
                  _selectedFiles.toList(),
                  roomId: widget.roomId,
                  filterCategory: _currentCategory,
                ),
              );
            },
            child: Text(
              S.of(context)?.commonDelete ?? 'Delete',
              // System red is 3.55:1 on a white dialog; errorFill is 4.5:1.
              style: TextStyle(
                color: context.isDarkMode
                    ? AppColors.error
                    : AppColors.errorFill,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 房间存储头部
class _RoomStorageHeader extends StatelessWidget {
  final StorageManagementState state;

  const _RoomStorageHeader({required this.state});

  @override
  Widget build(BuildContext context) {
    final stats = state.roomMediaStats;
    if (stats == null) return const SizedBox.shrink();

    final cardColor = context.surfaceColor;

    return Container(
      color: cardColor,
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spacing,
        vertical: AppDimensions.spacingM,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _StatItem(
            label: S.of(context)?.groupTotal ?? 'Total',
            value: StorageInfo.formatSize(stats.totalSize),
          ),
          _StatItem(
            label: S.of(context)?.mediaImages ?? 'Images',
            value: StorageInfo.formatSize(stats.imageSize),
          ),
          _StatItem(
            label: S.of(context)?.mediaVideos ?? 'Videos',
            value: StorageInfo.formatSize(stats.videoSize),
          ),
          _StatItem(
            label: S.of(context)?.mediaFiles ?? 'Files',
            value: StorageInfo.formatSize(stats.documentSize),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;

  const _StatItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: context.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: context.textSecondary),
        ),
      ],
    );
  }
}

/// 媒体文件列表
class _MediaFileList extends StatelessWidget {
  final List<MediaFile> files;
  final Set<String> selectedFiles;
  final ValueChanged<Set<String>> onSelectionChanged;

  const _MediaFileList({
    required this.files,
    required this.selectedFiles,
    required this.onSelectionChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (files.isEmpty) {
      return Center(
        child: Text(
          S.of(context)?.storageNoFiles ?? 'No files found',
          style: TextStyle(color: context.textSecondary),
        ),
      );
    }

    return ListView.builder(
      itemCount: files.length,
      itemBuilder: (context, index) {
        final file = files[index];
        final isSelected = selectedFiles.contains(file.filePath);

        return _MediaFileTile(
          file: file,
          isSelected: isSelected,
          onTap: () {
            final updated = Set<String>.from(selectedFiles);
            if (isSelected) {
              updated.remove(file.filePath);
            } else {
              updated.add(file.filePath);
            }
            onSelectionChanged(updated);
          },
        );
      },
    );
  }
}

class _MediaFileTile extends StatelessWidget {
  final MediaFile file;
  final bool isSelected;
  final VoidCallback onTap;

  const _MediaFileTile({
    required this.file,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = context.textPrimary;
    final secondaryColor = context.textSecondary;

    final IconData icon;
    switch (file.fileCategory) {
      case 'image':
        icon = Icons.image;
      case 'video':
        icon = Icons.videocam;
      case 'audio':
        icon = Icons.audiotrack;
      case 'document':
        icon = Icons.description;
      default:
        icon = Icons.insert_drive_file;
    }
    final color = AppColors.primaryOf(context);

    final fileName = file.filePath.split('/').last;
    final fileSize = StorageInfo.formatSize(file.fileSize);

    return ListTile(
      leading: Stack(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: ChatColors.of(context).brandTintSoft(color),
              borderRadius: BorderRadius.circular(AppDimensions.radiusL),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          if (isSelected)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: AppColors.primaryOf(context),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, color: Colors.white, size: 12),
              ),
            ),
        ],
      ),
      title: Text(
        fileName,
        style: TextStyle(fontSize: 14, color: textColor),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        '$fileSize  ${_formatDate(file.downloadedAt)}'
        '${file.isPinned ? '  ${S.of(context)?.storageFilePinned ?? 'Pinned'}' : ''}',
        style: TextStyle(fontSize: 12, color: secondaryColor),
      ),
      onTap: onTap,
      selected: isSelected,
      selectedTileColor: ChatColors.of(context).selectedTileFill,
    );
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}

/// 选择操作栏
class _SelectionActionBar extends StatelessWidget {
  final int selectedCount;
  final bool isCleaning;
  final VoidCallback onDelete;
  final VoidCallback onClearSelection;

  const _SelectionActionBar({
    required this.selectedCount,
    required this.isCleaning,
    required this.onDelete,
    required this.onClearSelection,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppDimensions.spacing),
      decoration: chatCardDecoration(context),
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spacing,
        vertical: AppDimensions.spacingS,
      ),
      child: SafeArea(
        child: Row(
          children: [
            TextButton(
              onPressed: onClearSelection,
              child: Text(
                '${S.of(context)?.commonCancel ?? 'Cancel'} ($selectedCount)',
              ),
            ),
            const Spacer(),
            if (isCleaning)
              const SizedBox(
                width: AppDimensions.spacingXL,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              ElevatedButton.icon(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline, size: 18),
                label: Text(S.of(context)?.commonDelete ?? 'Delete'),
                style: ElevatedButton.styleFrom(
                  // White label needs the darkened red to reach 4.5:1.
                  backgroundColor: AppColors.errorFill,
                  foregroundColor: Colors.white,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
