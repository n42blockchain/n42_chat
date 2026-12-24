import 'sticker_subscriptions_page.dart';

import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../widgets/chat/sticker_thumb.dart';
import 'sticker_import_page.dart';

import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/services/ai_sticker_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../domain/entities/sticker_pack_entity.dart';
import '../../../domain/repositories/sticker_repository.dart';
import '../../widgets/common/common_widgets.dart';
import 'ai_sticker_generate_page.dart';
import 'custom_sticker_pack_page.dart';

/// 贴纸商店页面
class StickerStorePage extends StatefulWidget {
  const StickerStorePage({super.key});

  @override
  State<StickerStorePage> createState() => _StickerStorePageState();
}

class _StickerStorePageState extends State<StickerStorePage>
    with SingleTickerProviderStateMixin {
  late final IStickerRepository _repository;
  late final TabController _tabController;

  List<StickerCategory> _categories = [];
  List<StickerPack> _installedPacks = [];
  List<StickerPack> _storePacks = [];
  String? _selectedCategory;
  bool _isLoading = true;
  bool _loadFailed = false;

  /// Packs with an install request in flight (blocks double taps).
  final Set<String> _installingIds = {};

  @override
  void initState() {
    super.initState();
    _repository = getIt<IStickerRepository>();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      final categories = await _repository.getCategories();
      final installed = await _repository.getInstalledPacks();
      final store = await _repository.getStorePacks();

      if (!mounted) return;
      setState(() {
        _categories = categories;
        _installedPacks = installed;
        _storePacks = store;
        _isLoading = false;
        _loadFailed = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadFailed = true;
      });
    }
  }

  Future<void> _openImport() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const StickerImportPage()),
    );
    if (mounted) await _loadData();
  }

  Future<void> _openAiGenerate() async {
    final added = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const AiStickerGeneratePage()),
    );
    if (added == true && mounted) {
      await _loadData(); // 新 AI 贴纸入「My Stickers」后刷新
    }
  }

  /// 新建自定义贴纸包（输入名称 → 创建 → 进入管理页上传贴纸）。
  Future<void> _createPack() async {
    final controller = TextEditingController();
    final s = S.of(context);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => DialogControllerScope(
        controllers: [controller],
        child: AlertDialog(
          backgroundColor: ctx.surfaceColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
          ),
          title: Text(
            s?.ui3StickerNewPack ?? 'New sticker pack',
            style: TextStyle(color: ctx.textPrimary),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(
              hintText: s?.ui3StickerPackName ?? 'Pack name',
              border: InputBorder.none,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                s?.commonCancel ?? 'Cancel',
                style: TextStyle(color: ctx.textSecondary),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, controller.text.trim()),
              child: Text(
                s?.ui3StickerCreate ?? 'Create',
                style: TextStyle(
                  color: AppColors.primaryOnTintOf(ctx),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (name == null || name.isEmpty || !mounted) return;
    final pack = await _repository.createCustomPack(name: name);
    if (!mounted) return;
    if (pack == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.ui3StickerCreateFailed ?? 'Failed to create pack',
          ),
        ),
      );
      return;
    }
    await _openCustomPack(pack.id);
  }

  /// 打开自定义包管理页；返回后刷新（贴纸增删/删包都会反映）。
  Future<void> _openCustomPack(String packId) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CustomStickerPackPage(packId: packId),
      ),
    );
    if (mounted) await _loadData();
  }

  Future<void> _installPack(StickerPack pack) async {
    if (_installingIds.contains(pack.id)) return;
    setState(() => _installingIds.add(pack.id));
    var success = false;
    try {
      success = await _repository.installPack(pack.id);
    } catch (_) {
      // Reported below like any other refused install.
    } finally {
      if (mounted) setState(() => _installingIds.remove(pack.id));
    }
    if (!mounted) return;
    if (success) {
      setState(() {
        _installedPacks = [
          ..._installedPacks,
          pack.copyWith(isInstalled: true),
        ];
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              S.of(context)?.ui3StickerInstalled(pack.name) ??
                  'Installed "${pack.name}"',
            ),
          ),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.stickerImportFailed ??
                'Could not add this pack. Try again.',
          ),
        ),
      );
    }
  }

  Future<void> _uninstallPack(StickerPack pack) async {
    final s = S.of(context);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
        ),
        title: Text(
          s?.ui3StickerRemovePackTitle ?? 'Remove Sticker Pack',
          style: TextStyle(color: ctx.textPrimary),
        ),
        content: Text(
          s?.ui3StickerRemovePackConfirm(pack.name) ??
              'Remove "${pack.name}" from your stickers?',
          style: TextStyle(color: ctx.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              s?.commonCancel ?? 'Cancel',
              style: TextStyle(color: ctx.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              s?.commonRemove ?? 'Remove',
              style: TextStyle(color: AppColors.errorTextOf(ctx)),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final success = await _repository.uninstallPack(pack.id);
    if (!mounted) return;
    if (success) {
      setState(() {
        _installedPacks = [
          for (final p in _installedPacks)
            if (p.id != pack.id) p,
        ];
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              S.of(context)?.ui3StickerRemoved(pack.name) ??
                  'Removed "${pack.name}"',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    final accent = AppColors.primaryOf(context);

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: AppBar(
        title: Text(
          S.of(context)?.profileStickers ?? 'Stickers',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.headlineSmall.copyWith(
            color: context.textPrimary,
          ),
        ),
        backgroundColor: context.navBarColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(
            AppIcons.back,
            color: context.textPrimary,
            size: AppDimensions.iconSizeSmall,
          ),
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            key: const ValueKey('sticker_store_subscriptions'),
            tooltip:
                S.of(context)?.stickerSubscriptions ?? 'Sticker subscriptions',
            icon: Icon(Icons.sync, color: AppColors.primaryOf(context)),
            onPressed: () async {
              await Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => const StickerSubscriptionsPage(),
                ),
              );
              if (mounted) await _loadData();
            },
          ),
          IconButton(
            key: const ValueKey('sticker_store_import'),
            tooltip: S.of(context)?.stickerImportTitle ?? 'Import sticker pack',
            icon: Icon(
              Icons.file_download_outlined,
              color: AppColors.primaryOf(context),
            ),
            onPressed: _openImport,
          ),
          IconButton(
            tooltip: S.of(context)?.ui3StickerNewPack ?? 'New sticker pack',
            icon: Icon(
              Icons.create_new_folder_outlined,
              color: AppColors.primaryOf(context),
            ),
            onPressed: _createPack,
          ),
          if (getIt<AiStickerService>().isAvailable)
            IconButton(
              tooltip: S.of(context)?.ui3StickerAiSticker ?? 'AI Sticker',
              icon: Icon(
                Icons.auto_awesome,
                color: AppColors.primaryOf(context),
              ),
              onPressed: _openAiGenerate,
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          // V3 elevFlat：不画默认 1px 深色分割线。
          dividerHeight: 0,
          indicatorColor: accent,
          indicatorWeight: 2,
          labelColor: AppColors.primaryOnTintOf(context),
          unselectedLabelColor: context.textSecondary,
          labelStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: const TextStyle(fontSize: 15),
          tabs: [
            Tab(text: S.of(context)?.ui3StickerStoreTab ?? 'Store'),
            Tab(text: S.of(context)?.ui3StickerMyStickersTab ?? 'My Stickers'),
          ],
        ),
      ),
      body: _isLoading && _storePacks.isEmpty && _installedPacks.isEmpty
          ? const _StoreSkeleton()
          : _loadFailed && _storePacks.isEmpty && _installedPacks.isEmpty
          ? N42EmptyState.error(
              title: S.of(context)?.commonLoadFailed ?? 'Failed to load',
              description:
                  S.of(context)?.ui3CheckNetworkRetry ??
                  'Check your network and try again',
              buttonText: S.of(context)?.commonRetry ?? 'Retry',
              onButtonPressed: _loadData,
            )
          : TabBarView(
              controller: _tabController,
              children: [_buildStoreTab(isDark), _buildMyStickersTab(isDark)],
            ),
    );
  }

  Widget _buildStoreTab(bool isDark) {
    return Column(
      children: [
        // 分类标签
        _buildCategoryTabs(),

        // 贴纸包列表
        Expanded(child: _buildStoreList(isDark)),
      ],
    );
  }

  Widget _buildCategoryTabs() {
    return Container(
      height: AppDimensions.buttonHeight + AppDimensions.spacingM * 2,
      color: context.pageBackground,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spacing,
          vertical: AppDimensions.spacingM,
        ),
        itemCount: _categories.length + 1,
        separatorBuilder: (_, _) =>
            const SizedBox(width: AppDimensions.spacingS),
        itemBuilder: (context, index) {
          final String label;
          final String emoji;
          final bool selected;
          final VoidCallback onTap;
          if (index == 0) {
            label = S.of(context)?.commonAll ?? 'All';
            emoji = '🌟';
            selected = _selectedCategory == null;
            onTap = () => setState(() => _selectedCategory = null);
          } else {
            final category = _categories[index - 1];
            label = category.name;
            emoji = category.icon ?? '📦';
            selected = _selectedCategory == category.id;
            onTap = () => setState(() => _selectedCategory = category.id);
          }
          return ChatFilterChip(
            label: label,
            emoji: emoji,
            selected: selected,
            onSelected: (_) => onTap(),
          );
        },
      ),
    );
  }

  Widget _buildStoreList(bool isDark) {
    final filteredPacks = _storePacks.where((pack) {
      if (_selectedCategory == null) return true;
      switch (_selectedCategory) {
        case 'popular':
        case 'new':
          return true;
        case 'animals':
          return pack.id.contains('animal');
        case 'emotions':
          return pack.id.contains('emotion');
        case 'food':
          return pack.id.contains('food');
        case 'celebration':
          return pack.id.contains('celebration');
        default:
          return false;
      }
    }).toList();

    if (filteredPacks.isEmpty) {
      return N42EmptyState(
        icon: Icons.emoji_emotions_outlined,
        iconSize: 64,
        iconColor: context.textTertiary,
        title: S.of(context)?.ui3StickerNoneFound ?? 'No stickers found',
      );
    }

    return ListView.builder(
      padding: EdgeInsets.fromLTRB(
        AppDimensions.spacing,
        AppDimensions.spacingXS,
        AppDimensions.spacing,
        AppDimensions.spacing + MediaQuery.paddingOf(context).bottom,
      ),
      itemCount: filteredPacks.length,
      itemBuilder: (context, index) {
        final pack = filteredPacks[index];
        final isInstalled = _installedPacks.any((p) => p.id == pack.id);
        return _buildPackCard(pack, isInstalled, isDark);
      },
    );
  }

  Widget _buildPackCard(StickerPack pack, bool isInstalled, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppDimensions.spacingXS),
      child: Material(
        type: MaterialType.transparency,
        child: Ink(
          decoration: chatCardDecoration(context),
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.spacing),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 头部信息
                Row(
                  children: [
                    // 贴纸包图标
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.placeholderOf(isDark),
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusM,
                        ),
                      ),
                      child: Center(
                        child: pack.stickers.isNotEmpty
                            ? Text(
                                pack.stickers.first.emoji ?? '📦',
                                style: const TextStyle(fontSize: 28),
                              )
                            : const Icon(Icons.emoji_emotions),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.spacingM),

                    // 名称和描述
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  pack.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.headlineSmall.copyWith(
                                    color: context.textPrimary,
                                  ),
                                ),
                              ),
                              if (pack.isOfficial) ...[
                                const SizedBox(width: AppDimensions.spacingXS),
                                Icon(
                                  Icons.verified,
                                  size: 16,
                                  color: AppColors.primaryOf(context),
                                ),
                              ],
                            ],
                          ),
                          if (pack.author != null)
                            Text(
                              S.of(context)?.ui3StickerByAuthor(pack.author!) ??
                                  'by ${pack.author}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: context.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),

                    // 自定义包：管理（增删贴纸/改名/删包）
                    if (pack.source == StickerPackSource.custom)
                      _buildSecondaryButton(
                        S.of(context)?.ui3StickerManage ?? 'Manage',
                        () => _openCustomPack(pack.id),
                      )
                    // 安装/已安装按钮
                    else if (isInstalled)
                      _buildSecondaryButton(
                        S.of(context)?.commonRemove ?? 'Remove',
                        () => _uninstallPack(pack),
                      )
                    else
                      N42Button.primary(
                        text: S.of(context)?.commonAdd ?? 'Add',
                        size: N42ButtonSize.small,
                        expanded: false,
                        isLoading: _installingIds.contains(pack.id),
                        onPressed: () => _installPack(pack),
                      ),
                  ],
                ),

                const SizedBox(height: AppDimensions.spacingM),

                // 贴纸预览
                SizedBox(
                  height: 48,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: pack.previewStickers.length,
                    itemBuilder: (context, index) {
                      final sticker = pack.previewStickers[index];
                      return Container(
                        width: 48,
                        height: 48,
                        margin: const EdgeInsets.only(
                          right: AppDimensions.spacingS,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.placeholderOf(isDark),
                          borderRadius: BorderRadius.circular(
                            AppDimensions.radiusM,
                          ),
                        ),
                        child: StickerThumb(sticker: sticker),
                      );
                    },
                  ),
                ),

                const SizedBox(height: AppDimensions.spacingS),

                // 统计信息
                Row(
                  children: [
                    if (pack.downloadCount > 0) ...[
                      Icon(
                        Icons.download,
                        size: 14,
                        color: context.textSecondary,
                      ),
                      const SizedBox(width: AppDimensions.spacingXS),
                      Text(
                        '${pack.downloadCount}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: context.textSecondary,
                        ),
                      ),
                      const SizedBox(width: AppDimensions.spacing),
                    ],
                    Icon(
                      Icons.emoji_emotions_outlined,
                      size: 14,
                      color: context.textSecondary,
                    ),
                    const SizedBox(width: AppDimensions.spacingXS),
                    Text(
                      S.of(context)?.ui3StickerCount(pack.stickerCount) ??
                          '${pack.stickerCount} stickers',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMyStickersTab(bool isDark) {
    if (_installedPacks.isEmpty) {
      return N42EmptyState(
        icon: Icons.emoji_emotions_outlined,
        iconSize: 64,
        iconColor: context.textTertiary,
        title:
            S.of(context)?.ui3StickerNoneInstalled ?? 'No stickers installed',
        description:
            S.of(context)?.ui3StickerGetFromStore ??
            'Get stickers from the store',
        buttonText: S.of(context)?.ui3StickerBrowseStore ?? 'Browse Store',
        onButtonPressed: () => _tabController.animateTo(0),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.fromLTRB(
        AppDimensions.spacing,
        AppDimensions.spacingXS,
        AppDimensions.spacing,
        AppDimensions.spacing + MediaQuery.paddingOf(context).bottom,
      ),
      itemCount: _installedPacks.length,
      itemBuilder: (context, index) {
        final pack = _installedPacks[index];
        return _buildPackCard(pack, true, isDark);
      },
    );
  }

  /// V3 次级按钮：中性描边 + 主文字色，44pt 高、12pt 圆角。
  Widget _buildSecondaryButton(String label, VoidCallback onPressed) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: context.textPrimary,
        side: BorderSide(color: context.dividerColor),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.buttonRadius),
        ),
        minimumSize: const Size(44, AppDimensions.buttonHeight),
        padding: const EdgeInsets.symmetric(horizontal: AppDimensions.spacingM),
      ),
      child: Text(label),
    );
  }
}

/// Loading placeholder with the shape of the category bar and pack cards.
class _StoreSkeleton extends StatelessWidget {
  const _StoreSkeleton();

  @override
  Widget build(BuildContext context) {
    final fill = AppColors.disabledBgOf(context.isDarkMode);
    Widget block(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
    );
    return ListView.builder(
      padding: const EdgeInsets.all(AppDimensions.spacing),
      itemCount: 4,
      itemBuilder: (_, _) => Container(
        margin: const EdgeInsets.only(bottom: AppDimensions.spacingS),
        padding: const EdgeInsets.all(AppDimensions.spacing),
        decoration: chatCardDecoration(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppDimensions.spacingM,
          children: [
            Row(
              spacing: AppDimensions.spacingM,
              children: [block(48, 48), block(140, 16)],
            ),
            Row(
              spacing: AppDimensions.spacingS,
              children: [for (var i = 0; i < 5; i++) block(48, 48)],
            ),
          ],
        ),
      ),
    );
  }
}
