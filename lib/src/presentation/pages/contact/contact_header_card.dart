import 'package:flutter/material.dart';

import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/theme/chat_colors.dart';
import '../../widgets/common/common_widgets.dart';

/// Avatar, name and one caption line on top of a contact page.
class ContactHeaderCard extends StatelessWidget {
  const ContactHeaderCard({
    super.key,
    required this.name,
    required this.avatarUrl,
    required this.caption,
    this.isStarred = false,
    this.isOnline = false,
  });

  final String name;
  final String? avatarUrl;
  final Widget caption;
  final bool isStarred;
  final bool isOnline;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppDimensions.spacing),
    decoration: chatCardDecoration(context),
    child: Row(
      children: [
        Stack(
          children: [
            N42Avatar(
              imageUrl: avatarUrl,
              name: name,
              size: AppDimensions.avatarSizeProfile,
              borderRadius: AppDimensions.radiusXL,
            ),
            if (isOnline)
              Positioned(
                right: 2,
                bottom: 2,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                    border: Border.all(color: context.surfaceColor, width: 2),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(width: AppDimensions.spacing),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.headlineLarge.copyWith(
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: AppDimensions.spacingXS),
              DefaultTextStyle.merge(
                style: AppTextStyles.bodySmall.copyWith(
                  color: context.textSupporting,
                ),
                child: caption,
              ),
            ],
          ),
        ),
        if (isStarred)
          Icon(
            Icons.star_rounded,
            color: ChatColors.of(context).warningText,
            size: AppDimensions.iconSize,
          ),
      ],
    ),
  );
}
