import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';

/// Failure state of the full-screen viewers, which always sit on black.
class MediaLoadError extends StatelessWidget {
  const MediaLoadError({
    super.key,
    required this.message,
    this.detail,
    this.onRetry,
  });

  final String message;
  final String? detail;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.spacingXXL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.broken_image_outlined,
              color: Colors.white70,
              size: 56,
            ),
            const SizedBox(height: AppDimensions.spacing),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.onMedia,
                fontSize: AppFontSize.body,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (detail != null) ...[
              const SizedBox(height: AppDimensions.spacingS),
              Text(
                detail!,
                textAlign: TextAlign.center,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: AppFontSize.footnote,
                ),
              ),
            ],
            if (onRetry != null) ...[
              const SizedBox(height: AppDimensions.spacingXL),
              FilledButton(
                onPressed: onRetry,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white24,
                  foregroundColor: AppColors.onMedia,
                  minimumSize: const Size(120, AppDimensions.buttonHeight),
                ),
                child: Text(S.of(context)?.commonRetry ?? 'Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
