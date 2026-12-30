import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/services/media_lifecycle_service.dart';
import '../../../core/services/storage_cleanup_service.dart';
import '../../../core/services/storage_manager_service.dart';
import '../../../core/services/storage_monitor_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../blocs/storage/storage_management_bloc.dart';
import '../../blocs/storage/storage_management_event.dart';
import '../../blocs/storage/storage_management_state.dart';
import '../../widgets/common/common_widgets.dart';
import 'room_storage_detail_page.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../widgets/settings/settings_hub_widgets.dart';

/// 微信风格存储管理页面
class StorageManagementPage extends StatelessWidget {
  const StorageManagementPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => StorageManagementBloc(
        storageManager: GetIt.instance<StorageManagerService>(),
        lifecycleService: GetIt.instance<MediaLifecycleService>(),
        cleanupService: GetIt.instance<StorageCleanupService>(),
        monitorService: GetIt.instance<StorageMonitorService>(),
      )..add(const LoadStorageInfo()),
      child: const _StorageManagementView(),
    );
  }
}

class _StorageManagementView extends StatelessWidget {
  const _StorageManagementView();

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    void showMessage(String text, Color color) {
      if (ModalRoute.of(context)?.isCurrent != true) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(text), backgroundColor: color));
    }

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: l10n?.storageManagement ?? 'Storage',
        showBackButton: true,
        onBackPressed: () => Navigator.pop(context),
      ),
      // Two listeners: a result shows once, not again with a later error.
      body: MultiBlocListener(
        listeners: [
          BlocListener<StorageManagementBloc, StorageManagementState>(
            listenWhen: (previous, current) =>
                current.lastCleanupResult != null &&
                previous.lastCleanupResult != current.lastCleanupResult,
            listener: (context, state) {
              final result = state.lastCleanupResult!;
              final size = StorageInfo.formatSize(result.bytesFreed);
              showMessage(
                l10n?.storageFreed(size, result.filesDeleted) ??
                    'Freed $size (${result.filesDeleted} files)',
                // Darkened green keeps the white label at 4.5:1.
                ChatContrast.fillForWhiteText(AppColors.success),
              );
            },
          ),
          BlocListener<StorageManagementBloc, StorageManagementState>(
            listenWhen: (previous, current) =>
                current.error != null &&
                current.storageInfo != null &&
                previous.error != current.error,
            listener: (context, state) =>
                showMessage(state.error!, AppColors.errorFill),
          ),
        ],
        child: BlocBuilder<StorageManagementBloc, StorageManagementState>(
          builder: (context, state) {
            final bloc = context.read<StorageManagementBloc>();
            if (state.storageInfo == null) {
              return state.isLoading
                  ? const SettingsSkeleton(groups: [4, 3])
                  : N42EmptyState(
                      icon: Icons.error_outline,
                      title: l10n?.commonLoadFailed ?? 'Failed to load',
                      buttonText: l10n?.commonRetry ?? 'Retry',
                      onButtonPressed: () => bloc.add(const LoadStorageInfo()),
                    );
            }
            final level = state.storageStatus?.level ?? StorageLevel.normal;
            return RefreshIndicator(
              onRefresh: () {
                final done = bloc.stream.firstWhere(
                  (s) => !s.isLoading,
                  orElse: () => bloc.state,
                );
                bloc.add(const LoadStorageInfo(forceRefresh: true));
                return done;
              },
              child: ListView(
                padding: settingsPagePadding(context),
                children: [
                  _StorageOverviewSection(info: state.storageInfo!),
                  if (level != StorageLevel.normal)
                    _StorageWarningBanner(level: level),
                  if (state.recommendations.isNotEmpty)
                    _SmartCleanupSection(state: state),
                  _RoomStorageSection(state: state),
                  _StorageSettingsSection(state: state),
                  _ClearCacheButton(state: state),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// 总用量 + 环形图分类比例
class _StorageOverviewSection extends StatelessWidget {
  final StorageInfo info;

  const _StorageOverviewSection({required this.info});

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    double ratio(int size) => info.totalSize > 0 ? size / info.totalSize : 0;

    return SettingsGroup(
      children: [
        Padding(
          padding: const EdgeInsets.all(AppDimensions.spacingXL),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: SizedBox(
                  width: 160,
                  height: 160,
                  child: CustomPaint(
                    painter: _StorageRingPainter(
                      mediaRatio: ratio(info.mediaSize),
                      fileRatio: ratio(info.fileSize),
                      cacheRatio: ratio(info.cacheSize),
                      otherRatio: ratio(info.otherSize),
                      isDark: context.isDarkMode,
                    ),
                    // Inside the 16px ring; shrinks instead of cutting digits.
                    child: Padding(
                      padding: const EdgeInsets.all(AppDimensions.spacingXL),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              info.formattedTotal,
                              style: AppTextStyles.headlineMedium.copyWith(
                                color: context.textPrimary,
                              ),
                            ),
                            Text(
                              l10n?.totalUsage ?? 'Total Usage',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: context.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.spacing),
              _LegendItem(
                color: AppColors.info,
                label: l10n?.chatMediaGallery ?? 'Media',
                size: info.formattedMedia,
              ),
              _LegendItem(
                color: AppColors.warning,
                label: l10n?.files ?? 'Files',
                size: info.formattedFile,
              ),
              _LegendItem(
                color: AppColors.success,
                label: l10n?.cache ?? 'Cache',
                size: info.formattedCache,
              ),
              _LegendItem(
                color: AppColors.textTertiary,
                label: l10n?.other ?? 'Other',
                size: info.formattedOther,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final String size;

  const _LegendItem({
    required this.color,
    required this.label,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    const style = AppTextStyles.bodyMedium;
    return Padding(
      padding: const EdgeInsets.only(top: AppDimensions.spacingS),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: AppDimensions.spacingS),
          Expanded(
            child: Text(
              label,
              style: style.copyWith(color: context.textSecondary),
            ),
          ),
          Text(size, style: style.copyWith(color: context.textPrimary)),
        ],
      ),
    );
  }
}

/// 预警横幅
class _StorageWarningBanner extends StatelessWidget {
  final StorageLevel level;

  const _StorageWarningBanner({required this.level});

  @override
  Widget build(BuildContext context) {
    final isCritical = level == StorageLevel.critical;
    final color = isCritical ? AppColors.error : AppColors.warning;

    return Container(
      margin: const EdgeInsets.only(bottom: AppDimensions.spacingXL),
      padding: const EdgeInsets.all(AppDimensions.spacing),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
      ),
      child: Row(
        children: [
          Icon(isCritical ? Icons.error : Icons.warning_amber, color: color),
          const SizedBox(width: AppDimensions.spacingM),
          Expanded(
            child: Text(
              isCritical
                  ? S.of(context)?.storageWarningCritical ?? 'Storage is critically low. Please clean up to free space.'
                  : S.of(context)?.storageWarningHigh ?? 'Storage usage is high. Consider cleaning up old files.',
              // Orange/red text on its own 10% tint is below 4.5:1; the
              // colored icon carries the severity.
              style: AppTextStyles.bodyMedium.copyWith(
                color: context.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 智能清理卡片 + 建议列表
class _SmartCleanupSection extends StatelessWidget {
  final StorageManagementState state;

  const _SmartCleanupSection({required this.state});

  @override
  Widget build(BuildContext context) {
    final shown = state.recommendations
        .where((r) => r.type != CleanupRecommendationType.roomSpecific)
        .take(3)
        .toList();
    if (shown.isEmpty) return const SizedBox.shrink();
    return SettingsGroup(
      title: S.of(context)?.storageSmartCleanup ?? 'Smart Cleanup',
      children: [
        for (final recommendation in shown)
          _RecommendationTile(
            recommendation: recommendation,
            isCleaning: state.isCleaning,
          ),
      ],
    );
  }
}

class _RecommendationTile extends StatelessWidget {
  final CleanupRecommendation recommendation;
  final bool isCleaning;

  const _RecommendationTile({
    required this.recommendation,
    required this.isCleaning,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    // The service has no context, so its own titles are always English.
    final (icon, title) = switch (recommendation.type) {
      CleanupRecommendationType.oldMedia => (
        Icons.history,
        l10n?.storageOldMediaFiles,
      ),
      CleanupRecommendationType.largeFiles => (
        Icons.file_present_outlined,
        l10n?.storageLargeFiles,
      ),
      CleanupRecommendationType.cache => (Icons.cached, l10n?.storageAppCache),
      CleanupRecommendationType.roomSpecific => (Icons.chat_outlined, null),
    };

    return SettingsRow(
      icon: icon,
      title: title ?? recommendation.title,
      subtitle: recommendation.description,
      trailing: TextButton(
        onPressed: isCleaning ? null : () => _confirmCleanup(context),
        child: Text(
          recommendation.formattedSize,
          style: AppTextStyles.buttonText.copyWith(
            // Plain brand text is about 4.0:1 on white; use the 4.5:1 shade.
            color: isCleaning
                ? context.textSecondary
                : AppColors.primaryOnTintOf(context),
          ),
        ),
      ),
    );
  }

  /// Cleanup deletes local files, so ask before running it.
  Future<void> _confirmCleanup(BuildContext context) async {
    final bloc = context.read<StorageManagementBloc>();
    final confirmed = await context.showConfirmDialog(
      title: recommendation.title,
      content: recommendation.description,
      confirmText: S.of(context)?.commonDelete ?? 'Delete',
      isDanger: true,
    );
    if (confirmed) {
      bloc.add(ExecuteCleanup(recommendation));
    }
  }
}

/// 房间存储排行
class _RoomStorageSection extends StatefulWidget {
  final StorageManagementState state;

  const _RoomStorageSection({required this.state});

  @override
  State<_RoomStorageSection> createState() => _RoomStorageSectionState();
}

class _RoomStorageSectionState extends State<_RoomStorageSection> {
  bool _showAll = false;

  void _openRoom(RoomStorageRankItem room) {
    final bloc = context.read<StorageManagementBloc>();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: bloc,
          child: RoomStorageDetailPage(
            roomId: room.roomId,
            roomName: room.roomName,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    final rooms = widget.state.roomStorageList;
    if (rooms.isEmpty) return const SizedBox.shrink();

    return SettingsGroup(
      title: l10n?.roomStorageRanking ?? 'Room Storage',
      hasIcons: false,
      children: [
        for (final room in rooms.take(_showAll ? rooms.length : 5))
          SettingsRow(
            title: room.roomName,
            subtitle:
                l10n?.mediaItemsCount(room.mediaCount) ??
                '${room.mediaCount} files',
            value: room.formattedSize,
            onTap: () => _openRoom(room),
          ),
        if (!_showAll && rooms.length > 5)
          ListTile(
            title: Text(
              l10n?.storageViewAllRooms(rooms.length) ??
                  'View all ${rooms.length} rooms',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.primaryOnTintOf(context),
              ),
              textAlign: TextAlign.center,
            ),
            onTap: () => setState(() => _showAll = true),
          ),
      ],
    );
  }
}

/// 存储设置
class _StorageSettingsSection extends StatelessWidget {
  final StorageManagementState state;

  const _StorageSettingsSection({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    final config = state.storageConfig ?? const StorageConfig();
    final bloc = context.read<StorageManagementBloc>();

    return SettingsGroup(
      title: l10n?.storageSettings ?? 'Storage Settings',
      hasIcons: false,
      children: [
        SettingsSwitchRow(
          title: l10n?.storageAutoCleanup ?? 'Auto Cleanup',
          subtitle:
              l10n?.storageAutoCleanupDesc(config.autoCleanupDays) ??
              'Automatically clean files older than ${config.autoCleanupDays} days',
          value: config.autoCleanupEnabled,
          onChanged: (value) =>
              bloc.add(UpdateStorageConfig(autoCleanupEnabled: value)),
        ),
        SettingsRow(
          title: l10n?.storageCleanupPeriod ?? 'Cleanup Period',
          trailing: DropdownButton<int>(
            value: config.autoCleanupDays,
            underline: const SizedBox.shrink(),
            items: [
              for (final days in [30, 60, 90, 180, 365])
                DropdownMenuItem(
                  value: days,
                  child: Text(l10n?.storageDays(days) ?? '$days days'),
                ),
            ],
            onChanged: (days) {
              if (days != null) {
                bloc.add(UpdateStorageConfig(autoCleanupDays: days));
              }
            },
          ),
        ),
        SettingsSwitchRow(
          title: l10n?.storagePreserveThumbnails ?? 'Preserve Thumbnails',
          subtitle:
              l10n?.storagePreserveThumbnailsDesc ??
              'Keep image thumbnails during cleanup',
          value: config.preserveThumbnails,
          onChanged: (value) =>
              bloc.add(UpdateStorageConfig(preserveThumbnails: value)),
        ),
      ],
    );
  }
}

/// 清除缓存按钮
class _ClearCacheButton extends StatelessWidget {
  final StorageManagementState state;

  const _ClearCacheButton({required this.state});

  @override
  Widget build(BuildContext context) {
    return SettingsGroup(
      children: [
        SettingsRow(
          icon: Icons.cleaning_services_outlined,
          title: S.of(context)?.clearCache ?? 'Clear Cache',
          value: state.storageInfo?.formattedCache,
          trailing: state.isCleaning
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
          onTap: state.isCleaning ? null : () => _confirmClearCache(context),
        ),
      ],
    );
  }

  void _confirmClearCache(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.of(context)?.clearCache ?? 'Clear Cache'),
        content: Text(
          S.of(context)?.confirmClearCache ?? 'Clear all cache data?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              context.read<StorageManagementBloc>().add(const ClearCache());
            },
            child: Text(
              S.of(context)?.commonConfirm ?? 'OK',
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

/// 环形图绘制器
class _StorageRingPainter extends CustomPainter {
  final double mediaRatio;
  final double fileRatio;
  final double cacheRatio;
  final double otherRatio;
  final bool isDark;

  _StorageRingPainter({
    required this.mediaRatio,
    required this.fileRatio,
    required this.cacheRatio,
    required this.otherRatio,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    const strokeWidth = 16.0;
    final rect = Rect.fromCircle(
      center: center,
      radius: radius - strokeWidth / 2,
    );

    // 背景圆环
    final bgPaint = Paint()
      ..color = AppColors.placeholderOf(isDark)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius - strokeWidth / 2, bgPaint);

    if (mediaRatio + fileRatio + cacheRatio + otherRatio == 0) return;

    // 绘制各段
    var startAngle = -math.pi / 2;
    void drawArc(double ratio, Color color) {
      if (ratio <= 0) return;
      final sweep = ratio * 2 * math.pi;
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(rect, startAngle, sweep, false, paint);
      startAngle += sweep;
    }

    drawArc(mediaRatio, AppColors.info);
    drawArc(fileRatio, AppColors.warning);
    drawArc(cacheRatio, AppColors.success);
    drawArc(otherRatio, AppColors.textTertiary);
  }

  @override
  bool shouldRepaint(covariant _StorageRingPainter oldDelegate) {
    return mediaRatio != oldDelegate.mediaRatio ||
        fileRatio != oldDelegate.fileRatio ||
        cacheRatio != oldDelegate.cacheRatio ||
        otherRatio != oldDelegate.otherRatio ||
        isDark != oldDelegate.isDark;
  }
}
