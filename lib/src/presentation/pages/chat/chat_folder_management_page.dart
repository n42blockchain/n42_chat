import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../domain/entities/chat_folder_entity.dart';
import '../../blocs/chat_folder/chat_folder_bloc.dart';
import '../../blocs/chat_folder/chat_folder_event.dart';
import '../../blocs/chat_folder/chat_folder_state.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/me_style_widgets.dart';
import '../../../core/theme/chat_colors.dart';
import '../../../core/theme/app_dimensions.dart';

/// 聊天文件夹管理页面
///
/// 支持创建、编辑、删除自定义文件夹
class ChatFolderManagementPage extends StatelessWidget {
  const ChatFolderManagementPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: l10n?.chatFolderManagement ?? 'Manage Folders',
        actions: [
          IconButton(
            icon: Icon(
              Icons.add,
              size: 22,
              color: AppColors.primaryOf(context),
            ),
            tooltip: l10n?.chatFolderCreate ?? 'Create Folder',
            onPressed: () => _showCreateDialog(context, l10n),
          ),
        ],
      ),
      body: BlocBuilder<ChatFolderBloc, ChatFolderState>(
        builder: (context, state) {
          if (state.folders.isEmpty && state.error != null) {
            return N42EmptyState(
              icon: Icons.error_outline,
              title: l10n?.commonLoadFailed ?? 'Failed to load',
              buttonText: l10n?.commonRetry ?? 'Retry',
              onButtonPressed: () =>
                  context.read<ChatFolderBloc>().add(const LoadChatFolders()),
            );
          }
          if (state.folders.isEmpty && state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.all(AppDimensions.spacing),
            children: [
              meSectionTitle(
                context,
                l10n?.chatFolderSystem ?? 'System Folders',
              ),
              _buildFolderCard(context, state.systemFolders, isSystem: true),

              const SizedBox(height: AppDimensions.spacingXL),

              meSectionTitle(
                context,
                l10n?.chatFolderCustom ?? 'Custom Folders',
              ),
              if (state.customFolders.isEmpty)
                N42EmptyState(
                  icon: Icons.folder_outlined,
                  title: l10n?.chatFolderEmpty ?? 'No custom folders yet',
                  buttonText: l10n?.chatFolderCreate ?? 'Create Folder',
                  onButtonPressed: () => _showCreateDialog(context, l10n),
                )
              else
                _buildFolderCard(context, state.customFolders, isSystem: false),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.spacingS),
      child: Text(
        title,
        style: AppTextStyles.bodySmall.copyWith(color: context.textSupporting),
      ),
    );
  }

  Widget _buildFolderCard(
    BuildContext context,
    List<ChatFolderEntity> folders, {
    required bool isSystem,
  }) {
    return Container(
      decoration: chatCardDecoration(context),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            for (final folder in folders)
              _buildFolderTile(context, folder, isSystem: isSystem),
          ],
        ),
      ),
    );
  }

  Widget _buildFolderTile(
    BuildContext context,
    ChatFolderEntity folder, {
    required bool isSystem,
  }) {
    return ListTile(
      leading: Text(folder.icon ?? '📁', style: AppTextStyles.headlineMedium),
      title: Text(
        folder.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.bodyMedium.copyWith(color: context.textPrimary),
      ),
      subtitle: isSystem
          ? Text(
              _getFilterDescription(folder.filter, S.of(context)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(
                color: context.textSupporting,
              ),
            )
          : null,
      trailing: isSystem
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(
                    Icons.edit_outlined,
                    size: AppDimensions.spacingL,
                    color: context.textSecondary,
                  ),
                  tooltip: S.of(context)?.chatFolderEdit ?? 'Edit Folder',
                  onPressed: () => _showEditDialog(context, folder),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline,
                    size: AppDimensions.spacingL,
                    color: AppColors.error,
                  ),
                  tooltip: S.of(context)?.commonDelete ?? 'Delete',
                  onPressed: () => _confirmDelete(context, folder),
                ),
              ],
            ),
    );
  }

  String _getFilterDescription(ChatFolderFilter filter, S? l10n) {
    final parts = <String>[];
    if (filter.unreadOnly) {
      parts.add(l10n?.ui3FolderFilterUnreadOnly ?? 'Unread only');
    }
    if (filter.mutedOnly) {
      parts.add(l10n?.ui3FolderFilterMutedOnly ?? 'Muted only');
    }
    if (!filter.includeDirectMessages) {
      parts.add(l10n?.ui3FolderFilterNoDms ?? 'No DMs');
    }
    if (!filter.includeGroups) {
      parts.add(l10n?.ui3FolderFilterNoGroups ?? 'No groups');
    }
    if (!filter.includeChannels) {
      parts.add(l10n?.ui3FolderFilterNoChannels ?? 'No channels');
    }
    return parts.isEmpty
        ? (l10n?.ui3FolderFilterAllChats ?? 'All chats')
        : parts.join(', ');
  }

  void _showCreateDialog(BuildContext context, S? l10n) {
    final nameController = TextEditingController();
    String selectedIcon = '📁';

    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: context.surfaceColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
          ),
          // Keeps the name field and the icon row reachable with the
          // keyboard open.
          scrollable: true,
          title: Text(l10n?.chatFolderCreate ?? 'Create Folder'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  hintText: l10n?.chatFolderNameHint ?? 'Folder name',
                  filled: true,
                  fillColor: ChatColors.of(context).recessedFill,
                  border: InputBorder.none,
                ),
                autofocus: true,
              ),
              const SizedBox(height: AppDimensions.spacing),
              // 图标选择
              Wrap(
                spacing: 8,
                children: ['📁', '⭐', '💼', '🏠', '🎮', '📚', '🎵', '💬']
                    .map(
                      (icon) => N42TapArea(
                        onTap: () => setState(() => selectedIcon = icon),
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusM,
                        ),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: icon == selectedIcon
                                ? AppColors.primaryOf(context)
                                      .withValues(alpha: 0.1)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(
                              AppDimensions.radiusM,
                            ),
                            border: icon == selectedIcon
                                ? Border.all(
                                    color: AppColors.primaryOf(context),
                                  )
                                : null,
                          ),
                          child: Center(
                            child: Text(
                              icon,
                              style: const TextStyle(fontSize: 20),
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(l10n?.commonCancel ?? 'Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final name = nameController.text.trim();
                if (name.isNotEmpty) {
                  context.read<ChatFolderBloc>().add(
                    CreateChatFolder(name: name, icon: selectedIcon),
                  );
                  Navigator.pop(dialogContext);
                }
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryFillOf(context),
              ),
              child: Text(l10n?.ui3Create ?? 'Create'),
            ),
          ],
        ),
      ),
    ).whenComplete(nameController.dispose);
  }

  void _showEditDialog(BuildContext context, ChatFolderEntity folder) {
    final nameController = TextEditingController(text: folder.name);
    final l10n = S.of(context);

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
        ),
        title: Text(l10n?.chatFolderEdit ?? 'Edit Folder'),
        content: TextField(
          controller: nameController,
          decoration: InputDecoration(
            hintText: l10n?.chatFolderNameHint ?? 'Folder name',
            filled: true,
            fillColor: ChatColors.of(context).recessedFill,
            border: InputBorder.none,
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n?.commonCancel ?? 'Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isNotEmpty) {
                context.read<ChatFolderBloc>().add(
                  UpdateChatFolder(folder.copyWith(name: name)),
                );
                Navigator.pop(dialogContext);
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryFillOf(context),
            ),
            child: Text(l10n?.commonSave ?? 'Save'),
          ),
        ],
      ),
    ).whenComplete(nameController.dispose);
  }

  void _confirmDelete(BuildContext context, ChatFolderEntity folder) {
    final l10n = S.of(context);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
        ),
        title: Text(l10n?.commonDelete ?? 'Delete'),
        content: Text(
          l10n?.ui3DeleteFolderConfirm(folder.name) ??
              'Delete folder "${folder.name}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () {
              context.read<ChatFolderBloc>().add(DeleteChatFolder(folder.id));
              Navigator.pop(dialogContext);
            },
            child: Text(
              l10n?.commonDelete ?? 'Delete',
              style: const TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}
