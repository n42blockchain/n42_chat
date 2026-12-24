import 'package:flutter/material.dart';

import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/theme/chat_colors.dart';
import '../common/common_widgets.dart';
import '../common/me_style_widgets.dart';
import '../../../core/theme/app_dimensions.dart';

class SettingsHubOverviewCard extends StatelessWidget {
  final String? avatarUrl;
  final String? avatarName;
  final String title;
  final String subtitle;
  final List<String> chips;

  const SettingsHubOverviewCard({
    super.key,
    this.avatarUrl,
    this.avatarName,
    required this.title,
    required this.subtitle,
    this.chips = const [],
  });

  @override
  Widget build(BuildContext context) {
    final titleColor = context.textPrimary;
    final subtitleColor = context.textSecondary;

    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacing),
      decoration: chatCardDecoration(context),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          N42Avatar(
            imageUrl: avatarUrl,
            name: avatarName ?? title,
            size: 56,
            borderRadius: AppDimensions.cardRadius,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: titleColor,
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingXS),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 13, color: subtitleColor),
                ),
                if (chips.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: chips
                        .map((chip) => SettingsHubChip(label: chip))
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SettingsHubSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const SettingsHubSection({
    super.key,
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return meGroupCard(
      context,
      children: [
        meSectionTitle(context, title),
        ...List.generate(children.length * 2 - 1, (index) {
          if (index.isOdd) return meDivider(context);
          return children[index ~/ 2];
        }),
      ],
    );
  }
}

class SettingsHubActionTile extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const SettingsHubActionTile({
    super.key,
    required this.icon,
    this.iconColor,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return meMenuItem(
      context,
      icon: icon,
      title: title,
      subtitle: subtitle,
      onTap: onTap,
      enabled: onTap != null,
    );
  }
}

class SettingsHubChip extends StatelessWidget {
  final String label;

  const SettingsHubChip({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    final primary = AppColors.primaryOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: ChatColors.of(context).brandTintSoft(primary),
        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: primary,
        ),
      ),
    );
  }
}
