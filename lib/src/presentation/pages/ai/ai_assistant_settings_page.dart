import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../../domain/entities/ai_assistant_entity.dart';
import '../../blocs/ai_assistant/ai_assistant_bloc.dart';
import '../../blocs/ai_assistant/ai_assistant_state.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/me_style_widgets.dart';
import '../../../core/theme/app_dimensions.dart';

/// AI 助手设置页面
class AiAssistantSettingsPage extends StatelessWidget {
  const AiAssistantSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final l10n = S.of(context);

    return BlocBuilder<AiAssistantBloc, AiAssistantState>(
      buildWhen: (previous, current) =>
          previous.assistant != current.assistant ||
          previous.isAvailable != current.isAvailable,
      builder: (context, state) {
        final assistant = state.assistant ?? AiAssistantEntity.defaultAssistant;

        return Scaffold(
          backgroundColor: context.pageBackground,
          appBar: N42AppBar(title: l10n?.aiAssistantSettings ?? 'AI Settings'),
          body: ListView(
            padding: mePagePadding,
            children: [
              // 助手信息
              _buildSection(
                context,
                isDark,
                title: l10n?.aiAssistant ?? 'Assistant',
                children: [
                  _buildInfoTile(
                    context,
                    isDark,
                    icon: Icons.smart_toy_outlined,
                    title: l10n?.aiAssistant ?? 'Name',
                    subtitle: assistant.name,
                  ),
                  _buildInfoTile(
                    context,
                    isDark,
                    icon: Icons.memory_outlined,
                    title: l10n?.aiAssistantModel ?? 'Model',
                    subtitle: assistant.model ?? '—',
                  ),
                ],
              ),

              const SizedBox(height: AppDimensions.spacingXL),

              // 参数设置
              _buildSection(
                context,
                isDark,
                title: l10n?.aiAssistantSettings ?? 'Parameters',
                children: [
                  _buildInfoTile(
                    context,
                    isDark,
                    icon: Icons.thermostat_outlined,
                    title: l10n?.aiAssistantTemperature ?? 'Temperature',
                    subtitle: assistant.temperature.toStringAsFixed(1),
                  ),
                  _buildInfoTile(
                    context,
                    isDark,
                    icon: Icons.token_outlined,
                    title: l10n?.aiAssistantMaxTokens ?? 'Max Tokens',
                    subtitle: assistant.maxTokens.toString(),
                  ),
                  _buildInfoTile(
                    context,
                    isDark,
                    icon: Icons.history_outlined,
                    title: l10n?.aiAssistantContextWindow ?? 'Context Window',
                    subtitle:
                        '${assistant.contextWindow} ${l10n?.chatHistoryMessages ?? 'messages'}',
                  ),
                ],
              ),

              const SizedBox(height: AppDimensions.spacingXL),

              // 服务状态
              _buildSection(
                context,
                isDark,
                title: l10n?.aiAssistantServiceStatus ?? 'Service Status',
                children: [
                  _buildInfoTile(
                    context,
                    isDark,
                    icon: state.isAvailable
                        ? Icons.check_circle_outline
                        : Icons.error_outline,
                    title: l10n?.aiAssistantServiceStatus ?? 'Availability',
                    subtitle: state.isAvailable
                        ? (l10n?.aiAssistantAvailable ?? 'Available')
                        : (l10n?.aiAssistantUnavailable ?? 'Not configured'),
                    subtitleColor: state.isAvailable
                        ? AppColors.success
                        : AppColors.warning,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSection(
    BuildContext context,
    bool isDark, {
    required String title,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        meSectionTitle(context, title),
        meGroupCard(
          context,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0)
                Divider(
                  height: 1,
                  color: context.dividerThin,
                  indent: 56,
                  endIndent: AppDimensions.spacing,
                ),
              children[i],
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildInfoTile(
    BuildContext context,
    bool isDark, {
    required IconData icon,
    required String title,
    required String subtitle,
    Color? subtitleColor,
  }) {
    return Padding(
      padding: const EdgeInsets.all(AppDimensions.spacing),
      child: Row(
        children: [
          Icon(
            icon,
            color: context.textSecondary,
            size: AppDimensions.iconSize,
          ),
          const SizedBox(width: AppDimensions.spacing),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.45,
            ),
            child: Text(
              title,
              style: AppTextStyles.bodyLarge.copyWith(
                color: context.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: AppDimensions.spacingM),
          // Model names can be long: wrap them instead of cutting.
          Expanded(
            child: Text(
              subtitle,
              textAlign: TextAlign.end,
              style: AppTextStyles.bodyMedium.copyWith(
                // Status colors are shaded to 4.5:1 on the card.
                color: subtitleColor == null
                    ? context.textSecondary
                    : ChatContrast.onTint(
                        subtitleColor,
                        [context.surfaceColor],
                        dark: isDark,
                        alpha: 0,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
