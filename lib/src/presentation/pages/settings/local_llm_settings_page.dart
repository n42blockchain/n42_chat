import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/services/local_llm_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/me_style_widgets.dart';

/// 端侧 AI 设置页（设备能力 / 模型下载 / 启用开关）
class LocalLlmSettingsPage extends StatefulWidget {
  const LocalLlmSettingsPage({super.key});

  @override
  State<LocalLlmSettingsPage> createState() => _LocalLlmSettingsPageState();
}

class _LocalLlmSettingsPageState extends State<LocalLlmSettingsPage> {
  final LocalLlmService _service = getIt<LocalLlmService>();

  @override
  void initState() {
    super.initState();
    _service.init();
  }

  Future<void> _download() async {
    await _service.download();
    if (!mounted || _service.state == LocalLlmState.ready) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(S.of(context)?.downloadFailed ?? 'Download failed'),
      ),
    );
  }

  String _statusLabel(LocalLlmState s) {
    final l10n = S.of(context);
    switch (s) {
      case LocalLlmState.unavailable:
        return l10n?.ui3LocalLlmUnavailable ?? 'Not supported on this device';
      case LocalLlmState.notDownloaded:
        return l10n?.ui3LocalLlmNotDownloaded ?? 'Model not downloaded';
      case LocalLlmState.downloading:
        return l10n?.downloading ?? 'Downloading…';
      case LocalLlmState.ready:
        return l10n?.ui3LocalLlmReady ?? 'Ready (on-device)';
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(title: l10n?.ui3ProfileOnDeviceAi ?? 'On-device AI'),
      bottomNavigationBar: ValueListenableBuilder<LocalLlmState>(
        valueListenable: _service.stateNotifier,
        builder: (context, state, _) => state == LocalLlmState.notDownloaded
            ? SafeArea(
                minimum: const EdgeInsets.all(AppDimensions.spacing),
                child: N42Button.primary(
                  text: l10n?.ui3DownloadModel ?? 'Download model',
                  icon: Icons.download,
                  onPressed: _download,
                ),
              )
            : const SizedBox.shrink(),
      ),
      body: ValueListenableBuilder<LocalLlmState>(
        valueListenable: _service.stateNotifier,
        builder: (ctx, state, _) {
          final available = state != LocalLlmState.unavailable;
          final primary = AppColors.primaryOf(ctx);
          return ListView(
            padding: mePagePadding,
            children: [
              meGroupCard(
                ctx,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(AppDimensions.spacing),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            meIconBox(
                              ctx,
                              Icons.memory,
                              color: available ? primary : ctx.textSecondary,
                            ),
                            const SizedBox(width: AppDimensions.spacingM),
                            Expanded(
                              child: Text(
                                _statusLabel(state),
                                style: AppTextStyles.headlineSmall.copyWith(
                                  color: ctx.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppDimensions.spacingM),
                        Text(
                          l10n?.ui3LocalLlmDescription ?? 'When enabled and ready, AI features (summarize, rewrite, translate, replies) run fully on-device — data never leaves your phone. Otherwise they use the cloud provider.',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: ctx.textSecondary,
                          ),
                        ),
                        if (state == LocalLlmState.downloading) ...[
                          const SizedBox(height: AppDimensions.spacing),
                          _buildProgress(ctx),
                        ],
                      ],
                    ),
                  ),
                  meDivider(ctx),
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.spacing,
                      vertical: AppDimensions.spacingS,
                    ),
                    title: Text(
                      l10n?.ui3UseOnDeviceAi ?? 'Use on-device AI',
                      style: AppTextStyles.bodyLarge.copyWith(
                        color: ctx.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      l10n?.ui3UseOnDeviceAiDesc ??
                          'Prefer local inference when ready',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: ctx.textSecondary,
                      ),
                    ),
                    value: _service.enabled,
                    activeThumbColor: primary,
                    onChanged: available
                        ? (v) => setState(() => _service.enabled = v)
                        : null,
                  ),
                ],
              ),
              if (!available)
                Padding(
                  padding: const EdgeInsets.all(AppDimensions.spacing),
                  child: Text(
                    l10n?.ui3LocalLlmRuntimeRequired ?? 'On-device inference requires the native runtime (Android MediaPipe / iOS Core ML). It will activate automatically once the platform handler is available.',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: ctx.textSecondary,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  /// Bar plus percentage; the bar moves on its own until the size is known.
  Widget _buildProgress(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: _service.downloadProgress,
      builder: (context, progress, _) => Row(
        children: [
          Expanded(
            child: LinearProgressIndicator(
              value: progress > 0 ? progress : null,
              color: AppColors.primaryOf(context),
              backgroundColor: AppColors.disabledBgOf(context.isDarkMode),
              borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
            ),
          ),
          if (progress > 0) ...[
            const SizedBox(width: AppDimensions.spacingM),
            Text(
              '${(progress * 100).floor()}%',
              style: AppTextStyles.bodySmall.copyWith(
                color: context.textPrimary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
