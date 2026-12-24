import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../domain/entities/mini_app_entity.dart';
import '../../helpers/mini_app_launcher_helper.dart';
import '../../widgets/common/common_widgets.dart';

/// Mini App 市场页面
///
/// 展示内置和第三方 Mini App，用户可从聊天室内直接启动 DApps。
/// 这是 N42 对标 Telegram Mini App 的核心功能入口。
class MiniAppMarketPage extends StatefulWidget {
  /// 当前聊天室 ID（传给 Mini App Bridge）
  final String roomId;
  final MiniAppCategory? initialCategory;

  const MiniAppMarketPage({
    super.key,
    required this.roomId,
    this.initialCategory,
  });

  @override
  State<MiniAppMarketPage> createState() => _MiniAppMarketPageState();
}

class _MiniAppMarketPageState extends State<MiniAppMarketPage> {
  final _searchController = TextEditingController();
  MiniAppCategory? _category;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(title: l10n?.miniAppMarketTitle ?? 'Mini Apps'),
      body: Column(
        children: [
          _buildCategoryBar(l10n),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.screenPaddingH,
              AppDimensions.spacingS,
              AppDimensions.screenPaddingH,
              AppDimensions.spacingXS,
            ),
            child: N42SearchBar(
              controller: _searchController,
              hintText: l10n?.miniAppSearch ?? 'Search apps...',
              onChanged: (v) => setState(() => _searchQuery = v.trim()),
              showCancelButton: false,
            ),
          ),
          Expanded(child: _buildAppList(l10n)),
        ],
      ),
    );
  }

  Widget _buildCategoryBar(S? l10n) {
    final categories = <MiniAppCategory?>[null, ...MiniAppCategory.values];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.screenPaddingH,
        vertical: AppDimensions.spacingS,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppDimensions.spacingS,
        children: [
          for (final category in categories)
            ChatFilterChip(
              label: category == null
                  ? l10n?.miniAppCategoryAll ?? 'All'
                  : category.label,
              selected: _category == category,
              onSelected: (_) => setState(() => _category = category),
            ),
        ],
      ),
    );
  }

  Widget _buildAppList(S? l10n) {
    var apps = _category == null
        ? BuiltInMiniApps.all
        : BuiltInMiniApps.byCategory(_category!);

    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      apps = apps
          .where(
            (a) =>
                a.name.toLowerCase().contains(q) ||
                a.description.toLowerCase().contains(q),
          )
          .toList();
    }

    if (apps.isEmpty) {
      return N42EmptyState(
        icon: Icons.search_off,
        iconSize: 56,
        title: l10n?.miniAppNoResults ?? 'No apps found',
      );
    }

    final header = _category == null && _searchQuery.isEmpty;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.screenPaddingH,
        AppDimensions.spacingS,
        AppDimensions.screenPaddingH,
        AppDimensions.spacingL,
      ),
      itemCount: apps.length + (header ? 1 : 0),
      itemBuilder: (context, index) {
        // Featured section (only on All tab)
        if (header && index == 0) return _buildHeader(l10n);
        final app = apps[index - (header ? 1 : 0)];
        return _AppListTile(app: app, onTap: () => _openApp(app));
      },
    );
  }

  Widget _buildHeader(S? l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFeaturedSection(l10n),
        const SizedBox(height: AppDimensions.spacingXL),
        Text(
          l10n?.miniAppAllApps ?? 'All Apps',
          style: AppTextStyles.headlineSmall.copyWith(
            color: context.textPrimary,
          ),
        ),
        const SizedBox(height: AppDimensions.spacingM),
      ],
    );
  }

  Widget _buildFeaturedSection(S? l10n) {
    final featured = BuiltInMiniApps.featured;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n?.miniAppFeatured ?? 'Featured',
          style: AppTextStyles.headlineSmall.copyWith(
            color: context.textPrimary,
          ),
        ),
        const SizedBox(height: AppDimensions.spacingM),
        SizedBox(
          // Icon and gaps, then a two-line name and the category.
          height: 80 + MediaQuery.textScalerOf(context).scale(64),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: featured.length,
            separatorBuilder: (_, _) =>
                const SizedBox(width: AppDimensions.spacingM),
            itemBuilder: (context, index) => _FeaturedCard(
              app: featured[index],
              onTap: () => _openApp(featured[index]),
            ),
          ),
        ),
      ],
    );
  }

  void _openApp(MiniAppEntity app) {
    if (!app.isAvailable) {
      final s = S.of(context);
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            s?.commonFeatureComingSoon(app.name) ?? '${app.name} coming soon',
          ),
        ),
      );
      return;
    }
    unawaited(
      MiniAppLauncherHelper.openApp<void>(
        context,
        app: app,
        roomId: widget.roomId,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Widgets
// ─────────────────────────────────────────────────────────────────────────────

class _AppListTile extends StatelessWidget {
  final MiniAppEntity app;
  final VoidCallback? onTap;

  const _AppListTile({required this.app, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    final users = _formatCount(app.userCount ?? 0);
    final radius = BorderRadius.circular(AppDimensions.cardRadius);
    final accent = AppColors.primaryOf(context);
    final iconColor = AppColors.primaryOnTintOf(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.spacingS),
      child: DecoratedBox(
        decoration: chatCardDecoration(context),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.spacingM),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusL,
                      ),
                    ),
                    child: Icon(
                      _categoryIcon(app.category),
                      color: iconColor,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: AppDimensions.spacingM),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                app.name,
                                style: AppTextStyles.bodyMedium.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: context.textPrimary,
                                ),
                              ),
                            ),
                            if (app.isBuiltIn)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(
                                    AppDimensions.radiusS,
                                  ),
                                ),
                                child: Text(
                                  l10n?.ui3MiniAppOfficial ?? 'Official',
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: iconColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: AppDimensions.spacingXS),
                        Text(
                          app.description,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: context.textSecondary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (!app.isAvailable) ...[
                          const SizedBox(height: AppDimensions.spacingXS),
                          Text(
                            'Coming soon',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: context.textSecondary,
                            ),
                          ),
                        ],
                        if (app.userCount != null) ...[
                          const SizedBox(height: AppDimensions.spacingXS),
                          Text(
                            l10n?.ui3MiniAppUserCount(users) ?? '$users users',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: context.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (app.isAvailable) ...[
                    const SizedBox(width: AppDimensions.spacingS),
                    Icon(
                      AppIcons.chevron,
                      size: AppDimensions.iconSizeSmall,
                      color: context.textTertiary,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatCount(int count) {
    if (count >= 1000) return '${(count / 1000).toStringAsFixed(1)}k';
    return count.toString();
  }
}

class _FeaturedCard extends StatelessWidget {
  final MiniAppEntity app;
  final VoidCallback? onTap;

  const _FeaturedCard({required this.app, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppDimensions.cardRadius);
    final accent = AppColors.primaryOf(context);
    final iconColor = AppColors.primaryOnTintOf(context);

    return SizedBox(
      width: 128,
      child: DecoratedBox(
        decoration: chatCardDecoration(context),
        // Ink on a transparent Material so the pressed state shows on the card.
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                  ),
                  child: Icon(
                    _categoryIcon(app.category),
                    color: iconColor,
                    size: 28,
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingS),
                Text(
                  app.name,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: context.textPrimary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppDimensions.spacingXS),
                Text(
                  app.category.label,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: context.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────────────────────────────────────

IconData _categoryIcon(MiniAppCategory category) => switch (category) {
  MiniAppCategory.defi => Icons.swap_horiz_rounded,
  MiniAppCategory.nft => Icons.image_outlined,
  MiniAppCategory.commerce => Icons.storefront_outlined,
  MiniAppCategory.games => Icons.sports_esports_outlined,
  MiniAppCategory.tools => Icons.build_outlined,
  MiniAppCategory.social => Icons.people_outlined,
  MiniAppCategory.finance => Icons.account_balance_wallet_outlined,
};
