import 'package:flutter/material.dart';

import 'chat_contrast.dart';

/// Default Apple semantic palette. Host-aware components use Theme colors;
/// constants remain available for const/decorative content.
abstract class AppColors {
  AppColors._();

  /// Resolve the brand accent from the host theme, including saved custom
  /// presets. Falls back to [primary] when no host theme is configured,
  /// i.e. the color scheme still carries Material's untouched default.
  static Color primaryOf(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fallback = scheme.brightness == Brightness.dark
        ? _materialDefaultDark
        : _materialDefaultLight;
    return scheme.primary == fallback ? primary : scheme.primary;
  }

  /// Brand-colored label on a brand tint (up to 15% alpha): the host
  /// accent with lightness shifted until it reaches 4.5:1 on the tint over
  /// the page, card and [over] backgrounds. Plain brand on its 10-15% tint
  /// measures about 3.0-3.5:1.
  static Color primaryOnTintOf(BuildContext context, {Color? over}) {
    final theme = Theme.of(context);
    return ChatContrast.onTint(primaryOf(context), [
      theme.scaffoldBackgroundColor,
      theme.colorScheme.surface,
      ?over,
    ], dark: theme.brightness == Brightness.dark);
  }

  /// Fill for brand-colored surfaces that carry white text (filled buttons,
  /// solid badges): the host accent darkened until white reaches 4.5:1.
  static Color primaryFillOf(BuildContext context) =>
      ChatContrast.fillForWhiteText(primaryOf(context));

  /// Destructive label on page/card backgrounds: [errorFill] (4.5:1 on
  /// white) in light mode, [error] in dark mode.
  static Color errorTextOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? error : errorFill;

  /// Fill for solid destructive buttons carrying white text (4.5:1);
  /// [error] itself measures about 3.55:1 with white.
  static final Color errorFill = ChatContrast.fillForWhiteText(error);

  // Material 3 defaults used by ThemeData() when an app sets no color scheme.
  static final Color _materialDefaultLight = ThemeData(
    brightness: Brightness.light,
  ).colorScheme.primary;
  static final Color _materialDefaultDark = ThemeData(
    brightness: Brightness.dark,
  ).colorScheme.primary;

  // ============================================
  // 主色调 - 品牌靛蓝 (AI-native, 与主 App 对齐 #5B6CFF)
  // 注意: 微信绿仅保留于消息气泡 / success / 在线 / 加密标识等语义场景,
  //       品牌 CTA / 强调 / 选中 / 焦点 / ripple 统一走品牌靛蓝。
  // ============================================

  /// 主色 - 品牌靛蓝
  static const Color primary = Color(0xFF007AFF);

  /// 主色 - 浅色变体
  static const Color primaryLight = Color(0xFF409CFF);

  /// 主色 - 深色变体
  static const Color primaryDark = Color(0xFF0A84FF);

  /// 主色 - 透明变体
  static const Color primaryWithOpacity = Color(0x1A007AFF);

  // ============================================
  // 背景色
  // ============================================

  /// 页面背景色 - 浅色模式
  static const Color background = Color(0xFFF2F2F7);

  /// 页面背景色 - 深色模式
  static const Color backgroundDark = Color(0xFF000000);

  /// 卡片/列表项背景色 - 浅色
  static const Color surface = Color(0xFFFFFFFF);

  /// 卡片/列表项背景色 - 深色
  static const Color surfaceDark = Color(0xFF1C1C1E);

  // ============================================
  // 导航栏
  // ============================================

  /// 导航栏背景 - 浅色
  static const Color navBar = Color(0xFFF2F2F7);

  /// 导航栏背景 - 深色
  static const Color navBarDark = Color(0xFF000000);

  /// 底部导航栏背景 - 浅色
  static const Color bottomNavBar = Color(0xFFF2F2F7);

  /// 底部导航栏背景 - 深色
  static const Color bottomNavBarDark = Color(0xFF1C1C1E);

  // ============================================
  // 分割线
  // ============================================

  /// 分割线 - 浅色
  static const Color divider = Color(0xFFC6C6C8);

  /// 分割线 - 深色
  static const Color dividerDark = Color(0xFF38383A);

  /// 细分割线 - 浅色
  static const Color dividerThin = Color(0xFFC6C6C8);

  /// 细分割线 - 深色
  static const Color dividerThinDark = Color(0xFF38383A);

  /// 选中胶囊未选底色（与宿主 V3 AppColorTokens.disabledBg 一致）
  static const Color disabledBg = Color(0xFFEDEFF2);

  /// 选中胶囊未选底色 - 深色
  static const Color disabledBgDark = Color(0xFF373739);

  static Color disabledBgOf(bool isDark) =>
      isDark ? disabledBgDark : disabledBg;

  // ============================================
  // 文字颜色
  // ============================================

  /// 主要文字 - 浅色模式
  static const Color textPrimary = Color(0xFF000000);

  /// 主要文字 - 深色模式
  static const Color textPrimaryDark = Color(0xFFFFFFFF);

  /// 次要文字 - 浅色模式
  ///
  /// #6C6C70 instead of secondaryLabel's #8A8A8E, which measures 3.4:1 on
  /// white and 3.1:1 on #F2F2F7; this reaches 5.2:1 / 4.7:1 (HIG
  /// accessibility: 4.5:1 for text up to 17pt).
  static const Color textSecondary = Color(0xFF6C6C70);

  /// 次要文字 - 深色模式
  static const Color textSecondaryDark = Color(0xFF98989D);

  /// 辅助文字 - 浅色模式
  static const Color textTertiary = Color(0xFFC4C4C6);

  /// 辅助文字 - 深色模式（比 textSecondaryDark 浅一档，避免与之同色失去层次）
  static const Color textTertiaryDark = Color(0xFF48484A);

  /// 禁用文字 - 浅色
  static const Color textDisabled = Color(0xFFCCCCCC);

  /// 禁用文字 - 深色
  static const Color textDisabledDark = Color(0xFF555555);

  /// 链接颜色（textLink 是别名，新代码请用 link）
  static const Color link = Color(0xFF007AFF);
  @Deprecated('Use AppColors.link')
  static const Color textLink = link;

  // ============================================
  // 消息气泡
  // ============================================

  /// 发送消息气泡 - 浅色 (微信绿)
  static const Color bubbleSelf = Color(0xFF007AFF);

  /// 发送消息气泡 - 深色
  static const Color bubbleSelfDark = Color(0xFF0A84FF);

  /// 接收消息气泡 - 浅色
  static const Color bubbleOther = Color(0xFFFFFFFF);

  /// 接收消息气泡 - 深色（比 backgroundDark 浅一档，保证可视边界）
  static const Color bubbleOtherDark = Color(0xFF1C1C1E);

  /// 消息文字 - 发送方（深浅都用黑——亮绿气泡上黑字最清晰）
  static const Color messageTextSent = Color(0xFFFFFFFF);

  /// 消息文字 - 接收方（白底黑字 / 深底白字由 messageTextReceived* 切换）
  static const Color messageTextReceived = Color(0xFF181818);

  /// 接收消息文字 - 深色
  static const Color messageTextReceivedDark = Color(0xFFE5E5E5);

  // 旧别名（保留为弃用兼容）
  @Deprecated('Use AppColors.bubbleSelf')
  static const Color messageSent = bubbleSelf;
  @Deprecated('Use AppColors.bubbleOther')
  static const Color messageReceived = bubbleOther;
  @Deprecated('Use AppColors.bubbleSelfDark')
  static const Color messageSentDark = bubbleSelfDark;
  @Deprecated('Use AppColors.bubbleOtherDark')
  static const Color messageReceivedDark = bubbleOtherDark;

  /// 自己气泡颜色（微信风格：浅色亮绿，深色暗绿）
  static Color selfBubble(bool isDark) => isDark ? bubbleSelfDark : bubbleSelf;

  /// 发送消息文字颜色（微信风格：始终黑色，不论深浅模式）
  static Color sentText(bool isDark) => messageTextSent;

  /// 接收消息文字颜色（深浅模式自适应）
  static Color receivedText(bool isDark) =>
      isDark ? messageTextReceivedDark : messageTextReceived;

  // ============================================
  // 状态颜色
  // ============================================

  /// 错误/危险
  static const Color error = Color(0xFFFF3B30);

  /// 错误背景（浅色淡红，用于 SnackBar / 错误提示框等）
  static const Color errorBg = Color(0x14FF3B30);

  /// 警告
  static const Color warning = Color(0xFFFF9500);

  /// 警告背景
  static const Color warningBg = Color(0x14FF9500);

  /// 成功（对齐设计系统 success 绿 #1FB67A，§1.1；微信绿仅保留给聊天气泡）
  static const Color success = Color(0xFF34C759);

  /// 成功背景
  static const Color successBg = Color(0x1434C759);

  /// 信息
  static const Color info = Color(0xFF10AEFF);

  /// 信息背景
  static const Color infoBg = Color(0x1410AEFF);

  // ============================================
  // 徽章/红点
  // ============================================

  /// 红点徽章
  static const Color badge = Color(0xFFFF3B30);

  /// 免打扰标识
  static const Color muted = Color(0xFFCCCCCC);

  // ============================================
  // 输入框
  // ============================================

  /// 输入框背景
  static const Color inputBackground = Color(0xFFF2F2F7);

  /// 输入框边框
  static const Color inputBorder = Color(0xFFC6C6C8);

  /// 输入框焦点边框 (品牌强调)
  static const Color inputFocusBorder = Color(0xFF007AFF);

  /// 搜索框背景
  static const Color searchBackground = Color(0xFFEDEDED);

  /// 输入栏背景 - 浅色
  static const Color inputBar = Color(0xFFF2F2F7);

  /// 输入栏背景 - 深色
  static const Color inputBarDark = Color(0xFF1C1C1E);

  // ============================================
  // 遮罩/覆盖层
  // ============================================

  /// 半透明遮罩
  static const Color overlay = Color(0x80000000);

  /// 浅色遮罩
  static const Color overlayLight = Color(0x33000000);

  /// 图片加载占位背景 - 浅色
  static const Color placeholder = Color(0xFFE5E5E5);

  /// 图片加载占位背景 - 深色
  static const Color placeholderDark = Color(0xFF2A2A2A);

  /// 卡片阴影色（与宿主 AppColorTokens.shadow 同值，配合 alpha 0.08 使用）
  static const Color cardShadow = Color(0xFF101828);

  // ============================================
  // 特殊用途
  // ============================================

  /// 在线状态（对齐设计系统 success 绿 #1FB67A，§1.1）
  static const Color online = Color(0xFF1FB67A);

  /// 离线状态
  static const Color offline = Color(0xFFCCCCCC);

  /// Selected-state tint (10% of [primary]). Prefer
  /// `primaryOf(context).withValues(alpha: 0.1)` where a context exists so
  /// the tint follows the host accent.
  static const Color selected = Color(0x1A007AFF);

  /// Brand ripple / highlight tints (10% / 5% of [primary]).
  static const Color brandRipple10 = Color(0x1A007AFF);
  static const Color brandRipple05 = Color(0x0D007AFF);

  /// 按压状态 - 浅色
  static const Color pressed = Color(0x0D000000);

  /// 按压状态 - 深色
  static const Color pressedDark = Color(0x1FFFFFFF);

  /// 加密标识（对齐设计系统 success 绿 #1FB67A，§1.1）
  static const Color encrypted = Color(0xFF1FB67A);

  /// 红包
  static const Color redPacket = Color(0xFFFD9B2D);

  /// 时间分隔器文字（已弃用背景色，改为纯文字）
  static const Color timeSeparator = Color(0xFF808080);

  // ============================================
  // Media overlays (fixed: they sit on photos, video frames and colored
  // placeholders, so they never follow the light/dark theme)
  // ============================================

  /// Foreground on media / colored placeholders (play icons, durations).
  static const Color onMedia = Color(0xFFFFFFFF);

  /// Scrim base for labels over media; apply alpha at the call site.
  static const Color mediaScrim = Color(0xFF000000);

  /// Video thumbnail placeholder gradient.
  static const Color videoPlaceholderTop = Color(0xFF424242);
  static const Color videoPlaceholderBottom = Color(0xFF212121);

  /// Expired / unavailable media placeholder gradient.
  static const Color mediaUnavailableTop = Color(0xFFBDBDBD);
  static const Color mediaUnavailableBottom = Color(0xFF757575);

  /// Static map placeholder tile and its pin.
  static const Color mapPlaceholder = Color(0xFFE8EEF0);
  static const Color mapPlaceholderIcon = Color(0xFFB0BEC5);

  /// Inset fill (quotes, link previews) inside the own brand bubble.
  static const Color selfBubbleInset = Color(0x1A000000);

  /// Gift card gradient.
  static const Color giftGradientStart = Color(0xFFFF6B9D);
  static const Color giftGradientEnd = Color(0xFFFF9A56);

  // ============================================
  // 主题解析器 (Theme resolvers)
  // 设计文档 §3：消除散落的 `isDark ? light : dark` 三元，统一走命名令牌解析。
  // 暗色采用设计系统既定档（如主文字 #E5E5E5 而非纯白、辅助文字 #6B6B6B），
  // 故个别站点从裸 white/black/grey[N]/inline-hex 归一到这些档会有细微但合规的位移。
  // 仅用于「成对语义色」；纯 alpha 调节(primary.withValues)/非色值(brightness/elevation) 不在此列。
  // ============================================

  /// 页面背景：浅 #EDEDED / 深 #111111
  static Color bgOf(bool isDark) => isDark ? backgroundDark : background;

  /// 卡片 / Sheet / 弹层表面：浅 #FFFFFF / 深 #1E1E1E
  static Color surfaceOf(bool isDark) => isDark ? surfaceDark : surface;

  /// 主文字：浅 #181818 / 深 #E5E5E5
  static Color textPrimaryOf(bool isDark) =>
      isDark ? textPrimaryDark : textPrimary;

  /// 次要文字：浅 #888888 / 深 #AAAAAA
  static Color textSecondaryOf(bool isDark) =>
      isDark ? textSecondaryDark : textSecondary;

  /// 辅助 / 占位 / hint 文字：浅 #B2B2B2 / 深 #6B6B6B
  static Color textTertiaryOf(bool isDark) =>
      isDark ? textTertiaryDark : textTertiary;

  /// 细分隔线颜色：跟随宿主主题强调色（用户可切换的主色）12% 透明，
  /// 与宿主 `AppColorTokens.brandSubtle` 保持一致，明暗模式自动适配。
  static Color brandSubtleOf(BuildContext context) =>
      primaryOf(context).withValues(alpha: 0.12);

  /// 分隔线 / 描边：浅 #E5E5E5 / 深 #3D3D3D
  static Color dividerOf(bool isDark) => isDark ? dividerDark : divider;

  /// 细分隔线：浅 #F0F0F0 / 深 #2A2A2A
  static Color dividerThinOf(bool isDark) =>
      isDark ? dividerThinDark : dividerThin;

  /// 输入 / 填充背景：浅 #F7F7F7 / 深 #2C2C2C
  static Color inputBgOf(bool isDark) =>
      isDark ? inputBarDark : inputBackground;

  /// 占位 / 图片加载底 / 中性填充：浅 #E5E5E5 / 深 #2A2A2A
  static Color placeholderOf(bool isDark) =>
      isDark ? placeholderDark : placeholder;
}

/// 颜色调色板
///
/// 用于头像、标签等需要动态颜色的场景
abstract class AppColorPalettes {
  AppColorPalettes._();

  /// 头像颜色列表
  static const List<Color> avatarColors = [
    Color(0xFF1AAD19), // 绿
    Color(0xFF576B95), // 蓝
    Color(0xFFFA9D3B), // 橙
    Color(0xFFE64340), // 红
    Color(0xFF9B59B6), // 紫
    Color(0xFF3498DB), // 浅蓝
    Color(0xFF1ABC9C), // 青
    Color(0xFFF39C12), // 黄
  ];

  /// 根据名称获取固定头像颜色
  ///
  /// 同一名称总是返回相同的颜色
  static Color getAvatarColor(String name) {
    if (name.isEmpty) return avatarColors[0];
    final index =
        name.codeUnits.fold<int>(0, (sum, c) => sum + c) % avatarColors.length;
    return avatarColors[index];
  }
}
