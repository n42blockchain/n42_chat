import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../../data/services/account_action_capture.dart';
import '../../../domain/repositories/auth_repository.dart';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/services/chat_backup_service.dart';
import '../../../core/services/legacy_archive_recovery_service.dart';
import 'legacy_archive_recovery_section.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../blocs/backup/backup_bloc.dart';
import '../../blocs/backup/backup_event.dart';
import '../../blocs/backup/backup_state.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/settings/settings_hub_widgets.dart';
import '../../../core/theme/app_dimensions.dart';

/// 备份与恢复页面
class BackupRestorePage extends StatelessWidget {
  const BackupRestorePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) {
        final dependencies = GetIt.instance;
        final auth = dependencies.isRegistered<IAuthRepository>()
            ? dependencies<IAuthRepository>()
            : null;
        final bound =
            auth is IAccountBoundDeletionLifecycle &&
            dependencies.isRegistered<MatrixClientManager>();
        final origin = bound
            ? captureAccountAction(dependencies<MatrixClientManager>(), auth!)
            : null;
        return BackupBloc(
          backupService: dependencies<ChatBackupService>(),
          isAccountCurrent: bound ? () => origin?.isCurrent ?? false : null,
          accountChanges: bound ? auth!.loginStateStream : null,
        )..add(const LoadBackupList());
      },
      child: const _BackupRestoreView(),
    );
  }
}

class _BackupRestoreView extends StatelessWidget {
  const _BackupRestoreView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: S.of(context)?.backupRestore ?? 'Backup & Restore',
        showBackButton: true,
        onBackPressed: () => Navigator.pop(context),
      ),
      // Two listeners: each message shows once, when it is set, and not again
      // whenever the other fields of the state change.
      body: MultiBlocListener(
        listeners: [
          BlocListener<BackupBloc, BackupState>(
            listenWhen: (previous, current) =>
                current.successMessage != null &&
                previous.successMessage != current.successMessage,
            listener: (context, state) =>
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(state.successMessage!),
                    // Darkened green so the white label reaches 4.5:1.
                    backgroundColor: ChatContrast.fillForWhiteText(
                      AppColors.success,
                    ),
                  ),
                ),
          ),
          BlocListener<BackupBloc, BackupState>(
            listenWhen: (previous, current) =>
                current.error != null && previous.error != current.error,
            listener: (context, state) => ScaffoldMessenger.of(context)
                .showSnackBar(
                  SnackBar(
                    content: Text(state.error!),
                    backgroundColor: AppColors.errorFill,
                  ),
                ),
          ),
        ],
        child: BlocBuilder<BackupBloc, BackupState>(
          builder: (context, state) => ListView(
            padding: settingsPagePadding(context),
            children: [
              _BackupSection(state: state),
              _BackupHistorySection(state: state),
              _RestoreSection(state: state),
              if (GetIt.instance.isRegistered<LegacyArchiveRecoveryService>())
                LegacyArchiveRecoverySection(
                  service: GetIt.instance<LegacyArchiveRecoveryService>(),
                  tryBegin: context.read<BackupBloc>().tryBeginRestoreSelection,
                  isAccountCurrent: () =>
                      context.read<BackupBloc>().isAccountCurrent,
                  onEnd: context.read<BackupBloc>().endRestoreSelection,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 创建备份区域
class _BackupSection extends StatefulWidget {
  final BackupState state;

  const _BackupSection({required this.state});

  @override
  State<_BackupSection> createState() => _BackupSectionState();
}

class _BackupSectionState extends State<_BackupSection> {
  bool _usePassword = false;
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    return SettingsGroup(
      title: l10n?.backupCreate ?? 'Create Backup',
      footer:
          l10n?.ui3BackupSettingsDesc ??
          'Backup your local chat settings. '
              'Messages will be restored from server after re-login.',
      children: [
        SettingsRow(
          icon: Icons.key_outlined,
          title:
              l10n?.ui3BackupKeysSeparate ??
              'Encryption keys are managed separately',
          subtitle: l10n?.ui3BackupKeysSeparateHint ?? 'Use Security > Recovery Key to back up encrypted message access.',
          trailing: const SizedBox.shrink(),
        ),
        SettingsSwitchRow(
          icon: Icons.lock_outline,
          title: l10n?.backupPasswordProtect ?? 'Password protect',
          value: _usePassword,
          onChanged: (v) => setState(() => _usePassword = v),
        ),
        Padding(
          padding: const EdgeInsets.all(AppDimensions.spacing),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_usePassword) ...[
                TextField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    hintText:
                        l10n?.backupEnterPassword ?? 'Enter backup password',
                    fillColor: context.pageBackground,
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingM),
              ],
              N42Button.primary(
                text: l10n?.backupCreate ?? 'Create Backup',
                isLoading: widget.state.isCreating,
                onPressed: () {
                  if (context.read<BackupBloc>().isBackupOperationBusy) return;
                  context.read<BackupBloc>().add(
                    CreateBackup(
                      password: _usePassword ? _passwordController.text : null,
                      allowPlaintext: !_usePassword,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 历史备份列表
class _BackupHistorySection extends StatelessWidget {
  final BackupState state;

  const _BackupHistorySection({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    final backups = state.backups;
    return SettingsGroup(
      title: l10n?.backupHistory ?? 'Backup History',
      hasIcons: backups.isNotEmpty,
      children: [
        if (backups.isEmpty && state.listFailed)
          SettingsRow(
            icon: Icons.error_outline,
            title: l10n?.commonLoadFailed ?? 'Failed to load',
            trailing: TextButton(
              onPressed: () =>
                  context.read<BackupBloc>().add(const LoadBackupList()),
              child: Text(l10n?.commonRetry ?? 'Retry'),
            ),
          )
        else if (backups.isEmpty)
          Padding(
            padding: const EdgeInsets.all(AppDimensions.spacing),
            child: Text(
              state.isLoading
                  ? (l10n?.commonLoading ?? 'Loading...')
                  : (l10n?.backupNoBackups ?? 'No backups yet'),
              style: AppTextStyles.bodyMedium.copyWith(
                color: context.textSecondary,
              ),
            ),
          )
        else
          for (final backup in backups)
            SettingsRow(
              icon: Icons.archive_outlined,
              title: backup.formattedDate,
              subtitle:
                  l10n?.ui3BackupRoomsSize(
                    backup.roomCount,
                    backup.formattedSize,
                  ) ??
                  '${backup.roomCount} rooms  ${backup.formattedSize}',
              trailing: PopupMenuButton<String>(
                onSelected: (action) {
                  if (action == 'delete') {
                    _confirmDelete(context, backup);
                  } else if (action == 'restore') {
                    _RestoreSection._pickAndRestore(
                      context,
                      selectedPath: backup.filePath,
                    );
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    enabled: !state.isRestoring,
                    value: 'restore',
                    child: Row(
                      children: [
                        const Icon(Icons.restore, size: 18),
                        const SizedBox(width: AppDimensions.spacingS),
                        Text(S.of(context)?.backupRestore2 ?? 'Restore'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.delete,
                          size: 18,
                          color: AppColors.error,
                        ),
                        const SizedBox(width: AppDimensions.spacingS),
                        Text(
                          S.of(context)?.backupDelete ?? 'Delete',
                          style: TextStyle(color: _errorText(context)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }

  void _confirmDelete(BuildContext context, BackupInfo backup) {
    if (context.read<BackupBloc>().isBackupOperationBusy) return;
    final dependencies = GetIt.instance;
    if (!dependencies.isRegistered<MatrixClientManager>() ||
        !dependencies.isRegistered<IAuthRepository>())
      return;
    final origin = captureAccountAction(
      dependencies<MatrixClientManager>(),
      dependencies<IAuthRepository>(),
    );
    if (origin == null) return;
    bool current() => context.mounted && origin.isCurrent;
    final labels = S.of(context);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(labels?.backupDelete ?? 'Delete Backup'),
        content: Text(
          labels?.backupDeleteConfirm ?? 'Are you sure you want to delete this backup? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              if (!current() ||
                  context.read<BackupBloc>().isBackupOperationBusy)
                return;
              context.read<BackupBloc>().add(
                DeleteBackup(backup.backupId, isCurrent: current),
              );
            },
            child: Text(
              labels?.backupDelete ?? 'Delete',
              style: TextStyle(color: _errorText(context)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Destructive label color that reads at 4.5:1 on light and dark
/// surfaces (system red measures 3.55:1 on white).
Color _errorText(BuildContext context) =>
    context.isDarkMode ? AppColors.error : AppColors.errorFill;

/// 恢复区域
class _RestoreSection extends StatelessWidget {
  final BackupState state;

  const _RestoreSection({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    return SettingsGroup(
      title: l10n?.backupRestoreFromFile ?? 'Restore from File',
      footer:
          l10n?.ui3BackupRestoreFromFileDesc ??
          'Import a .n42backup file from another device or previous backup. '
              'Encryption keys are restored separately with your Recovery Key.',
      children: [
        SettingsRow(
          icon: Icons.file_open_outlined,
          title: state.isRestoring
              ? (l10n?.backupRestoring ?? 'Restoring...')
              : (l10n?.backupChooseFile ?? 'Choose Backup File'),
          trailing: state.isRestoring
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
          onTap: state.isRestoring ? null : () => _pickAndRestore(context),
        ),
        SettingsRow(
          icon: Icons.history,
          title: l10n?.backupOlderFiles ?? 'Older backup files',
          onTap: state.isRestoring
              ? null
              : () => _pickAndRestore(context, legacyFiles: true),
        ),
      ],
    );
  }

  static Future<void> _pickAndRestore(
    BuildContext context, {
    String? selectedPath,
    bool legacyFiles = false,
  }) async {
    final dependencies = GetIt.instance;
    if (!dependencies.isRegistered<MatrixClientManager>() ||
        !dependencies.isRegistered<IAuthRepository>()) {
      return;
    }
    final origin = captureAccountAction(
      dependencies<MatrixClientManager>(),
      dependencies<IAuthRepository>(),
    );
    if (origin == null) return;
    final bloc = context.read<BackupBloc>();
    if (!bloc.tryBeginRestoreSelection()) return;
    var dispatched = false;
    bool current() => context.mounted && origin.isCurrent;
    try {
      var filePath = selectedPath;
      if (legacyFiles) {
        final files = await dependencies<ChatBackupService>()
            .listLegacyBackupFiles();
        if (!context.mounted || !current()) return;
        final labels = S.of(context)!;
        filePath = await showDialog<String>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(labels.backupOlderFiles),
            content: SizedBox(
              width: 480,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(labels.backupOlderFilesWarning),
                  if (files.isEmpty)
                    Text(labels.backupNoBackups)
                  else
                    SizedBox(
                      height: MediaQuery.sizeOf(dialogContext).height * 0.35,
                      child: ListView.builder(
                        itemCount: files.length,
                        itemBuilder: (_, index) {
                          final file = files[index];
                          return ListTile(
                            title: Text(file.uri.pathSegments.last),
                            onTap: () =>
                                Navigator.pop(dialogContext, file.path),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(labels.commonCancel),
              ),
            ],
          ),
        );
      } else {
        filePath ??= (await FilePicker.pickFile(type: FileType.any))?.path;
      }

      if (filePath != null) {
        if (context.mounted && current()) {
          final service = GetIt.instance<ChatBackupService>();
          BackupPreview preview;
          String? password;
          try {
            preview = await service.previewBackup(filePath);
          } on BackupPasswordRequired {
            if (!context.mounted || !current()) return;
            var input = '';
            final labels = S.of(context);
            password = await showDialog<String>(
              context: context,
              builder: (dialogContext) => AlertDialog(
                title: Text(labels?.authPassword ?? 'Password'),
                content: TextField(
                  autofocus: true,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  onChanged: (value) => input = value,
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: Text(labels?.commonCancel ?? 'Cancel'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(dialogContext, input),
                    child: Text(labels?.commonConfirm ?? 'Confirm'),
                  ),
                ],
              ),
            );
            if (!context.mounted ||
                !current() ||
                password == null ||
                password.isEmpty)
              return;
            preview = await service.previewBackup(filePath, password: password);
          }
          if (!context.mounted || !current()) return;
          final l10n = S.of(context);
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: Text(l10n?.commonConfirm ?? 'Confirm'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(preview.createdAt.toLocal().toString()),
                    for (final name in preview.roomNames) Text(name),
                    for (final warning in preview.warnings)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          warning,
                          style: TextStyle(
                            // Orange shade that reads at 4.5:1 on the dialog.
                            color: ChatContrast.onTint(
                              AppColors.warning,
                              [context.surfaceColor],
                              dark: context.isDarkMode,
                              alpha: 0,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: Text(l10n?.commonCancel ?? 'Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: Text(l10n?.commonConfirm ?? 'Confirm'),
                ),
              ],
            ),
          );
          if (confirmed != true || !context.mounted || !current()) return;
          bloc.restoreFromSelection(
            RestoreFromBackup(
              backupFilePath: filePath,
              password: password,
              restoreMessages: true,
              isCurrent: current,
            ),
          );
          dispatched = true;
        }
      }
    } catch (e) {
      if (context.mounted && current()) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              S.of(context)?.chatPickFileFailed(e.toString()) ??
                  'Failed to pick file: $e',
            ),
            backgroundColor: AppColors.errorFill,
          ),
        );
      }
    } finally {
      if (!dispatched) bloc.endRestoreSelection();
    }
  }
}
