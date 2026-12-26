import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../domain/entities/story_entity.dart';
import '../../widgets/common/n42_avatar.dart';
import '../../widgets/common/n42_empty_state.dart';
import '../../../core/theme/app_dimensions.dart';

/// Story viewers page
///
/// A simple page showing who viewed a Story.
class StoryViewersPage extends StatelessWidget {
  /// Story ID
  final String storyId;

  /// List of viewers
  final List<StoryViewer> viewers;

  /// Optional callback when tapping a viewer
  final void Function(String userId)? onUserTap;

  const StoryViewersPage({
    super.key,
    required this.storyId,
    required this.viewers,
    this.onUserTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: AppBar(
        scrolledUnderElevation: 0,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n?.storyViewers ?? 'Viewers'),
            if (viewers.isNotEmpty)
              Text(
                '${viewers.length}',
                style: TextStyle(
                  fontSize: AppFontSize.footnote,
                  fontWeight: FontWeight.normal,
                  color: context.textSecondary,
                ),
              ),
          ],
        ),
        centerTitle: true,
        backgroundColor: context.navBarColor,
        foregroundColor: context.textPrimary,
        elevation: 0,
      ),
      body: viewers.isEmpty
          ? N42EmptyState(
              icon: Icons.visibility_off_outlined,
              title: l10n?.storyNoViewers ?? 'No viewers yet',
              iconSize: 64,
            )
          : ListView.builder(
              padding: EdgeInsets.only(
                top: AppDimensions.spacingS,
                bottom: MediaQuery.paddingOf(context).bottom,
              ),
              itemCount: viewers.length,
              itemBuilder: (context, index) {
                final viewer = viewers[index];
                return _ViewerListTile(
                  viewer: viewer,
                  onTap: onUserTap != null
                      ? () => onUserTap!(viewer.userId)
                      : null,
                );
              },
            ),
    );
  }
}

/// A single viewer list tile
class _ViewerListTile extends StatelessWidget {
  final StoryViewer viewer;
  final VoidCallback? onTap;

  const _ViewerListTile({required this.viewer, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.surfaceColor,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spacing,
            vertical: AppDimensions.spacingM,
          ),
          child: Row(
            children: [
              // Avatar
              N42Avatar(
                imageUrl: viewer.avatarUrl,
                name: viewer.userName,
                size: 48,
                borderRadius: 24,
              ),
              const SizedBox(width: AppDimensions.spacingM),
              // User info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      viewer.userName,
                      style: TextStyle(
                        fontSize: AppFontSize.body,
                        fontWeight: FontWeight.w600,
                        color: context.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppDimensions.spacingXS),
                    Text(
                      _formatTimeAgo(context, viewer.viewedAt),
                      style: TextStyle(
                        fontSize: AppFontSize.footnote,
                        color: context.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              // Arrow indicator if tappable
              if (onTap != null)
                Icon(AppIcons.chevron, color: context.textTertiary, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  /// Format time as "X ago" format (e.g., "2h ago")
  String _formatTimeAgo(BuildContext context, DateTime dateTime) {
    final l10n = S.of(context);
    final now = DateTime.now();
    final diff = now.difference(dateTime);

    if (diff.inMinutes < 1) {
      return l10n?.chatJustNow ?? 'Just now';
    } else if (diff.inMinutes < 60) {
      return l10n?.momentMinutesAgo(diff.inMinutes) ?? '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return l10n?.momentHoursAgo(diff.inHours) ?? '${diff.inHours}h ago';
    } else {
      return l10n?.momentDaysAgo(diff.inDays) ?? '${diff.inDays}d ago';
    }
  }
}
