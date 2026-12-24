import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/services/local_llm_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/chat_colors.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/me_style_widgets.dart';
import '../../widgets/common/n42_button.dart';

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
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: ChatColors.of(ctx)
                                    .brandTintSoft(primary),
                                borderRadius: BorderRadius.circular(
                                  AppDimensions.radiusL,
                                ),
                              ),
                              child: Icon(
                                Icons.memory,
                                color: available ? primary : ctx.textSecondary,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: AppDimensions.spacingM),
                            Expanded(
                              child: Text(
                                _statusLabel(state),
                                style: TextStyle(
                                  color: ctx.textPrimary,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          l10n?.ui3LocalLlmDescription ?? 'When enabled and ready, AI features (summarize, rewrite, translate, replies) run fully on-device — data never leaves your phone. Otherwise they use the cloud provider.',
                          style: TextStyle(
                            color: ctx.textSecondary,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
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
                      style: TextStyle(fontSize: 17, color: ctx.textPrimary),
                    ),
                    subtitle: Text(
                      l10n?.ui3UseOnDeviceAiDesc ??
                          'Prefer local inference when ready',
                    ),
                    value: _service.enabled,
                    activeThumbColor: primary,
                    onChanged: available
                        ? (v) => setState(() => _service.enabled = v)
                        : null,
                  ),
                ],
              ),
              if (state == LocalLlmState.notDownloaded) ...[
                const SizedBox(height: AppDimensions.spacingM),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.spacing,
                  ),
                  child: N42Button.primary(
                    text: l10n?.ui3DownloadModel ?? 'Download model',
                    icon: Icons.download,
                    onPressed: () => _service.download(),
                  ),
                ),
              ],
              if (state == LocalLlmState.downloading)
                const Padding(
                  padding: EdgeInsets.all(AppDimensions.spacing),
                  child: Center(child: CircularProgressIndicator()),
                ),
              if (!available)
                Padding(
                  padding: const EdgeInsets.all(AppDimensions.spacing),
                  child: Text(
                    l10n?.ui3LocalLlmRuntimeRequired ?? 'On-device inference requires the native runtime (Android MediaPipe / iOS Core ML). It will activate automatically once the platform handler is available.',
                    style: TextStyle(color: ctx.textSecondary, fontSize: 12),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
