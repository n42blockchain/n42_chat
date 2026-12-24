import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/theme/chat_colors.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../../core/theme/app_icons.dart';
import '../../widgets/common/chat_filter_chip.dart';
import '../../widgets/common/n42_app_bar.dart';
import '../../widgets/common/n42_button.dart';
import '../../widgets/common/n42_tap_area.dart';

class SendRedPacketPage extends StatefulWidget {
  /// 接收者名称
  final String receiverName;

  /// 是否是群聊
  final bool isGroup;

  /// 群成员数量
  final int memberCount;

  /// 发送回调
  final Future<bool> Function(
    String amount,
    String token,
    String greeting,
    int count,
    bool isLucky,
  )
  onSend;

  const SendRedPacketPage({
    super.key,
    required this.receiverName,
    this.isGroup = false,
    this.memberCount = 1,
    required this.onSend,
  });

  @override
  State<SendRedPacketPage> createState() => _SendRedPacketPageState();
}

class _SendRedPacketPageState extends State<SendRedPacketPage> {
  final _amountController = TextEditingController();
  final _countController = TextEditingController(text: '1');
  late final TextEditingController _greetingController;

  String _selectedToken = 'CNY';
  bool _isLucky = false;
  var _isSending = false;
  int _selectedCoverIndex = 0;
  RegExp? _cachedAmountRegex;
  String? _cachedAmountPattern;

  final List<String> _tokens = ['CNY', 'ETH', 'USDT', 'BTC'];

  /// 可用的红包封面
  static const List<_RedPacketCover> _covers = [
    _RedPacketCover(
      id: 'default',
      colors: [Color(0xFFE64340), Color(0xFFD63030)],
      name: 'Classic Red',
    ),
    _RedPacketCover(
      id: 'gold',
      colors: [Color(0xFFFFB800), Color(0xFFFF8C00)],
      name: 'Golden',
    ),
    _RedPacketCover(
      id: 'purple',
      colors: [Color(0xFF9C27B0), Color(0xFF7B1FA2)],
      name: 'Purple',
    ),
    _RedPacketCover(
      id: 'blue',
      colors: [Color(0xFF2196F3), Color(0xFF1976D2)],
      name: 'Ocean Blue',
    ),
    _RedPacketCover(
      id: 'green',
      colors: [Color(0xFF4CAF50), Color(0xFF388E3C)],
      name: 'Nature Green',
    ),
    _RedPacketCover(
      id: 'pink',
      colors: [Color(0xFFE91E63), Color(0xFFC2185B)],
      name: 'Rose Pink',
    ),
  ];

  /// 常用表情列表
  static const List<String> _emojis = [
    '🎉',
    '🎊',
    '💰',
    '🧧',
    '💵',
    '💴',
    '💶',
    '💷',
    '🤑',
    '💸',
    '🏆',
    '🎁',
    '🎈',
    '🎀',
    '✨',
    '⭐',
    '❤️',
    '🧡',
    '💛',
    '💚',
    '💙',
    '💜',
    '🖤',
    '🤍',
    '😊',
    '😄',
    '🥳',
    '😎',
    '🤩',
    '😍',
    '🙏',
    '👍',
    '🐉',
    '🐅',
    '🐇',
    '🐕',
    '🐖',
    '🐂',
    '🐏',
    '🐔',
  ];

  String _coverName(BuildContext context, _RedPacketCover cover) {
    final s = S.of(context);
    final localized = switch (cover.id) {
      'gold' => s?.ui3RedPacketCoverGolden,
      'purple' => s?.ui3RedPacketCoverPurple,
      'blue' => s?.ui3RedPacketCoverOceanBlue,
      'green' => s?.ui3RedPacketCoverNatureGreen,
      'pink' => s?.ui3RedPacketCoverRosePink,
      _ => s?.ui3RedPacketCoverClassic,
    };
    return localized ?? cover.name;
  }

  double get _amount {
    final text = _amountController.text.trim();
    if (text.isEmpty) return 0.0;
    return double.tryParse(text) ?? 0.0;
  }

  /// 获取当前币种的小数位数限制
  int get _decimalPlaces {
    switch (_selectedToken) {
      case 'BTC':
        return 8; // BTC 最多 8 位小数
      case 'ETH':
        return 18; // ETH 最多 18 位小数
      case 'CNY':
      case 'USDT':
      default:
        return 2; // CNY/USDT 最多 2 位小数
    }
  }

  /// 获取金额输入的正则表达式
  String get _amountPattern =>
      r'^\d*\.?\d{0,' + _decimalPlaces.toString() + r'}';

  RegExp get _amountRegex {
    final pattern = _amountPattern;
    if (_cachedAmountPattern == pattern && _cachedAmountRegex != null) {
      return _cachedAmountRegex!;
    }
    _cachedAmountPattern = pattern;
    _cachedAmountRegex = RegExp(pattern);
    return _cachedAmountRegex!;
  }

  /// 切换币种时验证并截断金额小数位
  void _validateAmountDecimals() {
    final text = _amountController.text;
    if (text.isEmpty) return;

    final dotIndex = text.indexOf('.');
    if (dotIndex == -1) return; // 没有小数点，不需要处理

    final decimals = text.length - dotIndex - 1;
    if (decimals > _decimalPlaces) {
      // 截断多余的小数位
      _amountController.text = text.substring(0, dotIndex + 1 + _decimalPlaces);
      _amountController.selection = TextSelection.fromPosition(
        TextPosition(offset: _amountController.text.length),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _greetingController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_greetingController.text.isEmpty) {
      _greetingController.text =
          S.of(context)?.commonRedPacketDefaultGreeting ?? 'Best wishes';
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _countController.dispose();
    _greetingController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_isSending) return;

    final amount = _amountController.text.trim();
    if (amount.isEmpty || _amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(S.of(context)?.commonEnterAmount ?? 'Enter amount'),
        ),
      );
      return;
    }

    final count = int.tryParse(_countController.text) ?? 1;
    if (widget.isGroup && _isLucky && count < 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.commonRedPacketCountMin ??
                'At least 1 red packet required',
          ),
        ),
      );
      return;
    }

    setState(() => _isSending = true);

    final success = await widget.onSend(
      amount,
      _selectedToken,
      _greetingController.text.trim(),
      count,
      _isLucky,
    );

    if (!mounted) return;

    if (success) {
      Navigator.of(context).pop();
      return;
    }

    setState(() => _isSending = false);
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.pageBackground,
    child: SafeArea(bottom: false, child: _buildScaffold(context)),
  );

  Widget _buildScaffold(BuildContext context) {
    final l10n = S.of(context);
    final bgColor = context.pageBackground;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: N42AppBar(
        backgroundColor: bgColor,
        title: l10n?.commonSendRedPacket ?? 'Send Red Packet',
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                vertical: AppDimensions.spacingS,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildDemoNotice(context),
                  _buildAmountCard(context),
                  _buildGreetingCard(context),
                  _buildCoverCard(context),
                  if (widget.isGroup) ...[
                    const SizedBox(height: AppDimensions.spacing),
                    ..._buildGroupOptions(context),
                  ],
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.spacingXXL,
                      vertical: AppDimensions.spacing,
                    ),
                    child: Text(
                      l10n?.commonRedPacketRefundNotice ?? 'Unclaimed red packets will be refunded after 24 hours',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: context.textSupporting,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            left: false,
            right: false,
            minimum: const EdgeInsets.only(bottom: AppDimensions.spacing),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.spacing,
                AppDimensions.spacingS,
                AppDimensions.spacing,
                0,
              ),
              // Typing only rebuilds the button, not the form.
              child: ListenableBuilder(
                listenable: _amountController,
                builder: (context, _) => N42Button(
                  text: l10n?.commonPutMoneyInRedPacket ?? 'Put money in',
                  size: N42ButtonSize.large,
                  isLoading: _isSending,
                  onPressed: _amount > 0 && !_isSending
                      ? () {
                          unawaited(_send());
                        }
                      : null,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 免责横幅:红包为聊天内记账,不涉及真实链上资产转移
  // (接线复审第二轮 P1:此前做真实余额校验+真币种却从不上链,
  //  误导用户以为发了真币)。
  Widget _buildDemoNotice(BuildContext context) {
    // Orange on its own 12% tint is about 1.8:1; derive a shade that
    // reaches 4.5:1 over the page background.
    final warningText = ChatContrast.onTint(
      AppColors.warning,
      [context.pageBackground],
      dark: context.isDarkMode,
      alpha: 0.12,
    );
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppDimensions.spacing,
        0,
        AppDimensions.spacing,
        AppDimensions.spacingM,
      ),
      padding: const EdgeInsets.all(AppDimensions.spacingM),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline,
            size: AppDimensions.iconSizeXSmall,
            color: warningText,
          ),
          const SizedBox(width: AppDimensions.spacingS),
          Expanded(
            child: Text(
              S.of(context)?.ui3RedPacketDemoNotice ??
                  'Demo red packet — an in-chat record '
                      'only, no real on-chain asset is '
                      'transferred.',
              style: AppTextStyles.bodySmall.copyWith(color: warningText),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAmountCard(BuildContext context) {
    final l10n = S.of(context);
    return _buildMenuItem(
      context: context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n?.commonTransferAmount ?? 'Amount',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: context.textSecondary,
                  ),
                ),
              ),
              N42TapArea(
                onTap: _showTokenPicker,
                tooltip: l10n?.chatSelectCurrency ?? 'Select currency',
                borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
                child: Ink(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimensions.spacingM,
                    AppDimensions.spacingXS,
                    AppDimensions.spacingS,
                    AppDimensions.spacingXS,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.disabledBgOf(context.isDarkMode),
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusFull,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _selectedToken,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: context.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Icon(
                        Icons.arrow_drop_down,
                        color: context.textSecondary,
                        size: AppDimensions.iconSizeSmall,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          TextField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(_amountRegex)],
            style: _amountStyle.copyWith(color: context.textPrimary),
            decoration: _plainDecoration(
              context,
              hint: _decimalPlaces > 2
                  ? '0.0'
                  : (l10n?.transferAmountHintZero ?? '0.00'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGreetingCard(BuildContext context) => _buildMenuItem(
    context: context,
    padding: const EdgeInsets.only(left: AppDimensions.spacing),
    child: Row(
      children: [
        Expanded(
          child: TextField(
            controller: _greetingController,
            maxLength: 30,
            style: AppTextStyles.bodyLarge.copyWith(color: context.textPrimary),
            decoration: _plainDecoration(
              context,
              hint:
                  S.of(context)?.commonRedPacketDefaultGreeting ??
                  'Best wishes',
            ),
          ),
        ),
        N42IconButton(
          icon: Icons.emoji_emotions_outlined,
          size: AppDimensions.iconSize,
          color: AppColors.primaryOf(context),
          tooltip: S.of(context)?.chatSelectEmoji ?? 'Select Emoji',
          onPressed: _showEmojiPicker,
        ),
      ],
    ),
  );

  Widget _buildCoverCard(BuildContext context) => _buildMenuItem(
    context: context,
    onTap: _showCoverPicker,
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                S.of(context)?.commonRedPacketCover ?? 'Red Packet Cover',
                style: AppTextStyles.bodyLarge.copyWith(
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                _coverName(context, _covers[_selectedCoverIndex]),
                style: AppTextStyles.bodySmall.copyWith(
                  color: context.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 36,
          height: 48,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: _covers[_selectedCoverIndex].colors,
            ),
            borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          ),
          child: Center(child: _buildRedPacketIcon(24)),
        ),
        const SizedBox(width: AppDimensions.spacingS),
        Icon(AppIcons.chevron, color: AppColors.primaryOf(context)),
      ],
    ),
  );

  List<Widget> _buildGroupOptions(BuildContext context) {
    final l10n = S.of(context);
    return [
      _buildMenuItem(
        context: context,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n?.commonRedPacketType ?? 'Red Packet Type',
              style: AppTextStyles.bodyMedium.copyWith(
                color: context.textSecondary,
              ),
            ),
            const SizedBox(height: AppDimensions.spacingS),
            Wrap(
              spacing: AppDimensions.spacingS,
              runSpacing: AppDimensions.spacingS,
              children: [
                ChatFilterChip(
                  label: l10n?.commonNormalRedPacket ?? 'Normal',
                  selected: !_isLucky,
                  onSelected: (_) => setState(() => _isLucky = false),
                ),
                ChatFilterChip(
                  label: l10n?.commonLuckyRedPacket ?? 'Lucky',
                  selected: _isLucky,
                  onSelected: (_) => setState(() => _isLucky = true),
                ),
              ],
            ),
          ],
        ),
      ),
      if (_isLucky)
        _buildMenuItem(
          context: context,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n?.commonRedPacketCount ?? 'Red Packet Count',
                  style: AppTextStyles.bodyLarge.copyWith(
                    color: context.textPrimary,
                  ),
                ),
              ),
              SizedBox(
                width: 96,
                child: TextField(
                  controller: _countController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textAlign: TextAlign.right,
                  style: AppTextStyles.bodyLarge.copyWith(
                    color: context.textPrimary,
                  ),
                  decoration: _plainDecoration(context).copyWith(
                    suffixText: l10n?.commonPieces ?? 'pcs',
                    suffixStyle: AppTextStyles.bodyLarge.copyWith(
                      color: context.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
    ];
  }

  /// The one large number on the page.
  static const TextStyle _amountStyle = TextStyle(
    fontSize: 40,
    height: 1.2,
    fontWeight: FontWeight.w700,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  // The host inputDecorationTheme draws its own borders and fill, so each one
  // is overridden here.
  InputDecoration _plainDecoration(BuildContext context, {String? hint}) =>
      InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: context.textSecondary),
        filled: false,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
        counterText: '',
        contentPadding: const EdgeInsets.symmetric(
          vertical: AppDimensions.spacingS,
        ),
        isDense: true,
      );

  /// 红包图标（红色方形背景，金色¥符号）
  Widget _buildRedPacketIcon(double size) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 金色圆形背景
          Container(
            width: size * 0.6,
            height: size * 0.6,
            decoration: const BoxDecoration(
              color: Color(0xFFFFD700),
              shape: BoxShape.circle,
            ),
          ),
          // ¥符号
          Text(
            '¥',
            style: TextStyle(
              fontSize: size * 0.4,
              fontWeight: FontWeight.bold,
              color: const Color(0xFFD4380D),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem({
    required BuildContext context,
    required Widget child,
    VoidCallback? onTap,
    EdgeInsets padding = const EdgeInsets.symmetric(
      horizontal: AppDimensions.spacing,
      vertical: AppDimensions.spacingM,
    ),
  }) {
    // 透明 Material 让 InkWell 水波纹绘制在卡片之上。
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spacing,
        vertical: AppDimensions.spacingXS,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
          child: Ink(
            decoration: chatCardDecoration(context),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(padding: padding, child: child),
            ),
          ),
        ),
      ),
    );
  }

  void _showTokenPicker() {
    final surfaceColor = context.surfaceColor;
    final textColor = context.textPrimary;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: surfaceColor,
      showDragHandle: false,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.72,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.dialogRadius),
        ),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppDimensions.spacing),
              child: Text(
                S.of(ctx)?.chatSelectCurrency ?? 'Select currency',
                style: AppTextStyles.headlineSmall.copyWith(color: textColor),
              ),
            ),
            ..._tokens.map(
              (token) => ListTile(
                title: Text(token, style: TextStyle(color: textColor)),
                trailing: _selectedToken == token
                    ? Icon(Icons.check, color: AppColors.primaryOf(ctx))
                    : null,
                onTap: () {
                  setState(() {
                    _selectedToken = token;
                    // 切换币种时验证金额小数位
                    _validateAmountDecimals();
                  });
                  Navigator.pop(ctx);
                },
              ),
            ),
            const SizedBox(height: AppDimensions.spacing),
          ],
        ),
      ),
    );
  }

  /// 显示表情选择器
  void _showEmojiPicker() {
    final surfaceColor = context.surfaceColor;
    final textColor = context.textPrimary;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: surfaceColor,
      showDragHandle: false,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.72,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.dialogRadius),
        ),
      ),
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.6,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppDimensions.spacing),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        S.of(ctx)?.chatSelectEmoji ?? 'Select Emoji',
                        style: AppTextStyles.headlineSmall.copyWith(
                          color: textColor,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.spacing,
                  ),
                  // Cells of >= 44pt (spacing moved inside each cell so the
                  // whole cell is tappable): 7 columns at 375pt, 6 at 320pt.
                  child: GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 52,
                        ),
                    itemCount: _emojis.length,
                    itemBuilder: (context, index) {
                      return InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () {
                          // 在当前光标位置插入表情
                          final text = _greetingController.text;
                          // The field has no caret until it was focused.
                          final selection =
                              _greetingController.selection.isValid
                              ? _greetingController.selection
                              : TextSelection.collapsed(offset: text.length);
                          final newText = text.replaceRange(
                            selection.start,
                            selection.end,
                            _emojis[index],
                          );
                          _greetingController.text = newText;
                          _greetingController
                              .selection = TextSelection.fromPosition(
                            TextPosition(
                              offset: selection.start + _emojis[index].length,
                            ),
                          );
                          Navigator.pop(ctx);
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Ink(
                            decoration: BoxDecoration(
                              color: ChatColors.of(context).redPacketFieldBg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Center(
                              child: Text(
                                _emojis[index],
                                style: const TextStyle(fontSize: 24),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  /// 显示红包封面选择器
  void _showCoverPicker() {
    final surfaceColor = context.surfaceColor;
    final textColor = context.textPrimary;
    final secondaryTextColor = context.textSecondary;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: surfaceColor,
      isScrollControlled: true,
      showDragHandle: false,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.72,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.dialogRadius),
        ),
      ),
      builder: (ctx) => SafeArea(
        child: Container(
          height: MediaQuery.of(ctx).size.height * 0.6,
          padding: const EdgeInsets.only(top: AppDimensions.spacing),
          child: Column(
            children: [
              // 标题
              Text(
                S.of(ctx)?.chatSelectRedPacketCover ?? 'Select Cover',
                style: AppTextStyles.headlineSmall.copyWith(color: textColor),
              ),
              const SizedBox(height: AppDimensions.spacing),
              // 封面网格：限制最大宽度并收紧宽高比，宽屏下首行封面依然完整可见
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.spacing,
                      ),
                      child: GridView.builder(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              mainAxisSpacing: AppDimensions.spacing,
                              crossAxisSpacing: AppDimensions.spacing,
                              childAspectRatio: 0.8,
                            ),
                        itemCount: _covers.length,
                        itemBuilder: (context, index) {
                          final cover = _covers[index];
                          final isSelected = _selectedCoverIndex == index;
                          final accent = AppColors.primaryFillOf(ctx);
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedCoverIndex = index;
                              });
                              Navigator.pop(ctx);
                            },
                            child: Column(
                              children: [
                                Expanded(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: cover.colors,
                                      ),
                                      borderRadius: BorderRadius.circular(
                                        AppDimensions.radiusL,
                                      ),
                                      border: isSelected
                                          ? Border.all(color: accent, width: 3)
                                          : null,
                                    ),
                                    child: Stack(
                                      children: [
                                        // 红包图标
                                        Center(child: _buildRedPacketIcon(36)),
                                        // 选中标记
                                        if (isSelected)
                                          Positioned(
                                            top: AppDimensions.spacingS,
                                            right: AppDimensions.spacingS,
                                            child: Container(
                                              width: 24,
                                              height: 24,
                                              decoration: BoxDecoration(
                                                color: accent,
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(
                                                Icons.check,
                                                color: Colors.white,
                                                size: 16,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: AppDimensions.spacingS),
                                Text(
                                  _coverName(context, cover),
                                  style: TextStyle(
                                    color: isSelected
                                        ? AppColors.primaryOf(ctx)
                                        : secondaryTextColor,
                                    fontSize: AppFontSize.footnote,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.spacing),
            ],
          ),
        ),
      ),
    );
  }
}

/// 红包封面数据
class _RedPacketCover {
  final String id;
  final List<Color> colors;
  final String name;

  const _RedPacketCover({
    required this.id,
    required this.colors,
    required this.name,
  });
}

/// 发红包弹窗（保留兼容性）
