import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_contrast.dart';

/// "LIVE" pill of the voice room list and room page.
class VoiceRoomLiveBadge extends StatelessWidget {
  const VoiceRoomLiveBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spacingS,
        vertical: AppDimensions.spacingXS,
      ),
      decoration: BoxDecoration(
        // Darkened green keeps the white label at 4.5:1.
        color: ChatContrast.fillForWhiteText(AppColors.success),
        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.graphic_eq, size: 12, color: Colors.white),
          const SizedBox(width: AppDimensions.spacingXS),
          Text(
            S.of(context)?.voiceRoomLive ?? 'LIVE',
            style: const TextStyle(
              color: Colors.white,
              fontSize: AppFontSize.caption2,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
