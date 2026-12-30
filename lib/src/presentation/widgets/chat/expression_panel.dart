import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';

import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/services/recent_emoji_store.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/a11y_l10n.dart';
import '../../../domain/entities/sticker_pack_entity.dart';
import '../../../domain/repositories/sticker_repository.dart';
import 'emoji_picker.dart';
import 'sticker_picker.dart';
import 'sticker_thumb.dart';
import 'gif_picker.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';

/// 统一表情面板分页
enum ExpressionTab { recent, emoji, sticker, gif }

/// 统一「最近 / 表情 / 贴纸 / GIF」面板
///
/// 将原先分散的入口（emoji 在输入栏表情按钮、sticker/gif 埋在"+"菜单）
/// 合并为一个分页面板（竞品标准布局：底部分页切换）。各分页直接复用既有的
/// [EmojiPicker] / [StickerPicker] / [GifPicker]，发送回调由宿主透传，
/// 用 [IndexedStack] 保活避免切页重载。「最近」聚合最近用过的 emoji（本地存储）
/// 与贴纸（IStickerRepository）。
class ExpressionPanel extends StatefulWidget {
  final double height;
  final ExpressionTab initialTab;

  // Emoji
  final ValueChanged<String> onEmojiSelected;
  final VoidCallback? onBackspace;
  final VoidCallback? onSend;

  // Sticker
  final StickerSelectedCallback onStickerSelected;
  final StickerLongPressedCallback? onStickerLongPressed;
  final VoidCallback? onOpenStickerStore;

  // GIF
  final GifSelectedCallback onGifSelected;
  final GifLongPressedCallback? onGifLongPressed;

  const ExpressionPanel({
    super.key,
    this.height = 320,
    this.initialTab = ExpressionTab.emoji,
    required this.onEmojiSelected,
    this.onBackspace,
    this.onSend,
    required this.onStickerSelected,
    this.onStickerLongPressed,
    this.onOpenStickerStore,
    required this.onGifSelected,
    this.onGifLongPressed,
  });

  @override
  State<ExpressionPanel> createState() => _ExpressionPanelState();
}

class _ExpressionPanelState extends State<ExpressionPanel> {
  late ExpressionTab _tab = widget.initialTab;
  late final Set<ExpressionTab> _visited = {widget.initialTab};
  final RecentEmojiStore _recentEmoji = RecentEmojiStore();
  int _recentReloadToken = 0;

  @override
  void didUpdateWidget(covariant ExpressionPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _tab = widget.initialTab;
      _visited.add(_tab);
    }
  }

  /// emoji 选中：记录最近后透传
  void _handleEmoji(String emoji) {
    _recentEmoji.record(emoji);
    widget.onEmojiSelected(emoji);
  }

  void _switchTab(ExpressionTab tab) {
    setState(() {
      _tab = tab;
      _visited.add(tab);
      // 进入「最近」时刷新（IndexedStack 保活，靠 token 触发重载）
      if (tab == ExpressionTab.recent) _recentReloadToken++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tabBarHeight = 40 + MediaQuery.textScalerOf(context).scale(12) * 1.2;
    final bodyHeight = (widget.height - tabBarHeight).clamp(0.0, widget.height);
    return SizedBox(
      height: widget.height + MediaQuery.paddingOf(context).bottom,
      // Material (not a colored Container) so the ink of the recent tab is
      // painted visibly on the panel background.
      child: Material(
        color: context.inputBarColor,
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Expanded(
                child: IndexedStack(
                  index: _tab.index,
                  sizing: StackFit.expand,
                  children: [
                    if (_visited.contains(ExpressionTab.recent))
                      _RecentTab(
                        reloadToken: _recentReloadToken,
                        recentEmojiStore: _recentEmoji,
                        onEmojiSelected: _handleEmoji,
                        onStickerSelected: widget.onStickerSelected,
                        onGoToStickers: () => _switchTab(ExpressionTab.sticker),
                        onGoToEmojis: () => _switchTab(ExpressionTab.emoji),
                      )
                    else
                      const SizedBox.shrink(),
                    if (_visited.contains(ExpressionTab.emoji))
                      EmojiPicker(
                        height: bodyHeight,
                        onEmojiSelected: _handleEmoji,
                        onBackspace: widget.onBackspace,
                        onSend: widget.onSend,
                      )
                    else
                      const SizedBox.shrink(),
                    if (_visited.contains(ExpressionTab.sticker))
                      StickerPicker(
                        height: bodyHeight,
                        onStickerSelected: widget.onStickerSelected,
                        onStickerLongPressed: widget.onStickerLongPressed,
                        onOpenStore: widget.onOpenStickerStore,
                      )
                    else
                      const SizedBox.shrink(),
                    if (_visited.contains(ExpressionTab.gif))
                      GifPicker(
                        height: bodyHeight,
                        onGifSelected: widget.onGifSelected,
                        onGifLongPressed: widget.onGifLongPressed,
                      )
                    else
                      const SizedBox.shrink(),
                  ],
                ),
              ),
              _buildTabBar(context, tabBarHeight),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabBar(BuildContext context, double height) {
    // Material so the tab ink is visible on the bar background.
    return SizedBox(
      height: height,
      child: Material(
        color: context.surfaceColor,
        shape: Border(
          top: BorderSide(color: context.dividerColor, width: 0.5),
        ),
        child: Row(
          children: [
            _tabButton(
              context,
              ExpressionTab.recent,
              Icons.access_time_rounded,
            ),
            _tabButton(
              context,
              ExpressionTab.emoji,
              Icons.emoji_emotions_outlined,
            ),
            _tabButton(
              context,
              ExpressionTab.sticker,
              Icons.auto_awesome_outlined,
            ),
            _tabButton(context, ExpressionTab.gif, Icons.gif_box_outlined),
          ],
        ),
      ),
    );
  }

  Widget _tabButton(BuildContext context, ExpressionTab tab, IconData icon) {
    final selected = _tab == tab;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: _tabLabel(context, tab),
        // Keeps the tap action that excludeSemantics drops.
        onTap: () => _switchTab(tab),
        excludeSemantics: true,
        child: InkWell(
          key: ValueKey('expression-tab-${tab.name}'),
          onTap: () => _switchTab(tab),
          child: Container(
            alignment: Alignment.center,
            margin: const EdgeInsets.all(AppDimensions.spacingXS),
            decoration: BoxDecoration(
              color: selected
                  ? AppColors.primaryOf(context).withValues(alpha: 0.12)
                  : null,
              borderRadius: BorderRadius.circular(AppDimensions.radiusL),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: selected
                        ? AppColors.primaryOnTintOf(context)
                        : context.textSecondary,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _tabLabel(context, tab),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption.copyWith(
                      color: selected
                          ? AppColors.primaryOnTintOf(context)
                          : context.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _tabLabel(BuildContext context, ExpressionTab tab) {
    final a11y = A11yL10n.of(context);
    switch (tab) {
      case ExpressionTab.recent:
        return S.of(context)?.chatRecentPlayed ?? a11y.tabRecent;
      case ExpressionTab.emoji:
        return S.of(context)?.chatSelectEmoji ?? a11y.emoji;
      case ExpressionTab.sticker:
        return S.of(context)?.profileStickers ?? a11y.tabSticker;
      case ExpressionTab.gif:
        return a11y.tabGif;
    }
  }
}

/// 「最近」分页：最近 emoji + 最近贴纸
class _RecentTab extends StatefulWidget {
  final int reloadToken;
  final RecentEmojiStore recentEmojiStore;
  final ValueChanged<String> onEmojiSelected;
  final StickerSelectedCallback onStickerSelected;
  final VoidCallback onGoToStickers;
  final VoidCallback onGoToEmojis;

  const _RecentTab({
    required this.reloadToken,
    required this.recentEmojiStore,
    required this.onEmojiSelected,
    required this.onStickerSelected,
    required this.onGoToStickers,
    required this.onGoToEmojis,
  });

  @override
  State<_RecentTab> createState() => _RecentTabState();
}

class _RecentTabState extends State<_RecentTab> {
  List<String> _emojis = const [];
  List<RecentSticker> _stickers = const [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _RecentTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reloadToken != widget.reloadToken) {
      _load();
    }
  }

  Future<void> _load() async {
    final emojis = await widget.recentEmojiStore.getRecent();
    var stickers = const <RecentSticker>[];
    if (getIt.isRegistered<IStickerRepository>()) {
      try {
        stickers = await getIt<IStickerRepository>().getRecentStickers(
          limit: 16,
        );
      } catch (_) {
        stickers = const [];
      }
    }
    if (mounted) {
      setState(() {
        _emojis = emojis;
        _stickers = stickers;
        _loaded = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }
    if (_emojis.isEmpty && _stickers.isEmpty) {
      return _buildEmpty(context);
    }
    return ListView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spacingM,
        vertical: 10,
      ),
      children: [
        if (_emojis.isNotEmpty) ...[
          _sectionIcon(context, Icons.emoji_emotions_outlined),
          Wrap(
            children: _emojis
                .map(
                  (e) => InkWell(
                    onTap: () => widget.onEmojiSelected(e),
                    // 44pt emoji cells (was 40pt).
                    child: Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      child: Text(e, style: const TextStyle(fontSize: 26)),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
        if (_stickers.isNotEmpty) ...[
          const SizedBox(height: AppDimensions.spacingS),
          _sectionIcon(context, Icons.auto_awesome_outlined),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            children: _stickers
                .map(
                  (r) => InkWell(
                    onTap: () => widget.onStickerSelected(r.sticker, r.packId),
                    child: _StickerThumb(sticker: r.sticker),
                  ),
                )
                .toList(),
          ),
        ],
      ],
    );
  }

  Widget _sectionIcon(BuildContext context, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 2),
      child: Icon(icon, size: 16, color: context.textSecondary),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.access_time_rounded,
            size: 44,
            color: context.textTertiary,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              TextButton.icon(
                onPressed: widget.onGoToEmojis,
                icon: const Icon(Icons.emoji_emotions_outlined, size: 18),
                label: Text(S.of(context)?.chatSelectEmoji ?? 'Emoji'),
              ),
              TextButton.icon(
                onPressed: widget.onGoToStickers,
                icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                label: Text(S.of(context)?.profileStickers ?? 'Stickers'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 贴纸缩略图（统一渲染，见 [StickerThumb]）
class _StickerThumb extends StatelessWidget {
  final Sticker sticker;

  const _StickerThumb({required this.sticker});

  @override
  Widget build(BuildContext context) => StickerThumb(sticker: sticker);
}
