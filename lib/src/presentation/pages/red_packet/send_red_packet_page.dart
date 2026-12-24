import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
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

  String get _currencySymbol {
    switch (_selectedToken) {
      case 'CNY':
        return '¥';
      case 'ETH':
        return 'Ξ';
      case 'BTC':
        return '₿';
      default:
        return '\$';
    }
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
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final bgColor = context.pageBackground;
    final textColor = context.textPrimary;
    final secondaryTextColor = context.textSecondary;

    return Scaffold(
      backgroundColor: bgColor,
      resizeToAvoidBottomInset: false,
      appBar: N42AppBar(
        backgroundColor: bgColor,
        title: S.of(context)?.commonSendRedPacket ?? 'Send Red Packet',
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.only(bottom: bottomInset > 0 ? bottomInset : 48),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight:
                MediaQuery.of(context).size.height -
                MediaQuery.of(context).padding.top -
                kToolbarHeight -
                (bottomInset > 0 ? bottomInset : 48) +
                (widget.isGroup ? 24 : 0),
          ),
          child: Builder(
            builder: (context) {
              final form = Column(
                children: [
                  const SizedBox(height: 16),

                  // 免责横幅:红包为聊天内记账,不涉及真实链上资产转移
                  // (接线复审第二轮 P1:此前做真实余额校验+真币种却从不上链,
                  //  误导用户以为发了真币)。
                  Container(
                    margin: const EdgeInsets.fromLTRB(
                      AppDimensions.spacing,
                      0,
                      AppDimensions.spacing,
                      AppDimensions.spacingM,
                    ),
                    padding: const EdgeInsets.all(AppDimensions.spacingM),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusL,
                      ),
                    ),
                    child: Builder(
                      builder: (context) {
                        // Orange on its own 12% tint is about 1.8:1; derive a
                        // shade that reaches 4.5:1 over the page background.
                        final warningText = ChatContrast.onTint(
                          AppColors.warning,
                          [bgColor],
                          dark: context.isDarkMode,
                          alpha: 0.12,
                        );
                        return Row(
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
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.4,
                                  color: warningText,
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),

                  // 金额输入
                  _buildMenuItem(
                    context: context,
                    label: S.of(context)?.commonTransferAmount ?? 'Amount',
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // 代币选择：V3 无描边胶囊，主题色强调，44pt 触控区。
                        N42TapArea(
                          onTap: _showTokenPicker,
                          tooltip:
                              S.of(context)?.chatSelectCurrency ??
                              'Select currency',
                          borderRadius: BorderRadius.circular(
                            AppDimensions.radiusFull,
                          ),
                          child: Ink(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppDimensions.spacingS,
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
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: AppColors.primaryOf(context),
                                    fontSize: 14,
                                    height: 1.3,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Icon(
                                  Icons.arrow_drop_down,
                                  color: AppColors.primaryOf(context),
                                  size: AppDimensions.iconSizeSmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: AppDimensions.spacingS),
                        SizedBox(
                          width: 140,
                          child: TextField(
                            controller: _amountController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(_amountRegex),
                            ],
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              color: textColor,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                            decoration: InputDecoration(
                              hintText: _decimalPlaces > 2
                                  ? '0.0'
                                  : (S.of(context)?.transferAmountHintZero ??
                                        '0.00'),
                              hintStyle: TextStyle(
                                color: secondaryTextColor.withValues(
                                  alpha: 0.5,
                                ),
                              ),
                              // 逐项覆盖主题 inputDecorationTheme 的边框，
                              // 避免金额输入框出现多余内框。
                              filled: false,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              disabledBorder: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 8,
                              ),
                              isDense: true,
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 祝福语输入
                  _buildMenuItem(
                    context: context,
                    child: TextField(
                      controller: _greetingController,
                      maxLength: 30,
                      style: TextStyle(color: textColor, fontSize: 16),
                      decoration: InputDecoration(
                        hintText:
                            S.of(context)?.commonRedPacketDefaultGreeting ??
                            'Best wishes',
                        hintStyle: TextStyle(
                          color: secondaryTextColor.withValues(alpha: 0.5),
                        ),
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        counterText: '',
                        contentPadding: EdgeInsets.zero,
                        isDense: true,
                        suffixIcon: N42IconButton(
                          icon: Icons.emoji_emotions_outlined,
                          size: AppDimensions.iconSizeSmall,
                          color: AppColors.primaryOf(context),
                          tooltip:
                              S.of(context)?.chatSelectEmoji ?? 'Select Emoji',
                          onPressed: _showEmojiPicker,
                        ),
                      ),
                    ),
                  ),

                  // 红包封面
                  _buildMenuItem(
                    context: context,
                    onTap: _showCoverPicker,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                S.of(context)?.commonRedPacketCover ??
                                    'Red Packet Cover',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: textColor,
                                  fontSize: 16,
                                  height: 1.3,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _coverName(
                                  context,
                                  _covers[_selectedCoverIndex],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: secondaryTextColor,
                                  fontSize: 13,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // 封面预览
                        Container(
                          width: 60,
                          height: 80,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: _covers[_selectedCoverIndex].colors,
                            ),
                            borderRadius: BorderRadius.circular(
                              AppDimensions.radiusM,
                            ),
                          ),
                          child: Center(
                            child: _buildRedPacketIcon(28, Colors.white70),
                          ),
                        ),
                        const SizedBox(width: AppDimensions.spacingS),
                        Icon(
                          AppIcons.chevron,
                          color: AppColors.primaryOf(context),
                        ),
                      ],
                    ),
                  ),

                  // 群聊选项
                  if (widget.isGroup) ...[
                    const SizedBox(height: 16),
                    _buildMenuItem(
                      context: context,
                      label:
                          S.of(context)?.commonRedPacketType ??
                          'Red Packet Type',
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ChatFilterChip(
                            label:
                                S.of(context)?.commonNormalRedPacket ??
                                'Normal',
                            selected: !_isLucky,
                            onSelected: (_) {
                              setState(() => _isLucky = false);
                            },
                          ),
                          const SizedBox(width: AppDimensions.spacingS),
                          ChatFilterChip(
                            label:
                                S.of(context)?.commonLuckyRedPacket ?? 'Lucky',
                            selected: _isLucky,
                            onSelected: (_) {
                              setState(() => _isLucky = true);
                            },
                          ),
                        ],
                      ),
                    ),
                    if (_isLucky)
                      _buildMenuItem(
                        context: context,
                        label:
                            S.of(context)?.commonRedPacketCount ??
                            'Red Packet Count',
                        trailing: SizedBox(
                          width: 80,
                          child: TextField(
                            controller: _countController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            textAlign: TextAlign.right,
                            style: TextStyle(color: textColor, fontSize: 16),
                            decoration: InputDecoration(
                              filled: false,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              disabledBorder: InputBorder.none,
                              contentPadding: EdgeInsets.zero,
                              isDense: true,
                              suffixText: S.of(context)?.commonPieces ?? 'pcs',
                              suffixStyle: TextStyle(
                                color: secondaryTextColor,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],

                  if (widget.isGroup)
                    const SizedBox(height: 16)
                  else
                    const Spacer(),

                  const SizedBox(height: AppDimensions.spacingXL),

                  // 金额显示
                  Text(
                    '$_currencySymbol ${_amount.toStringAsFixed(2)}',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 40,
                      fontWeight: FontWeight.w500,
                    ),
                  ),

                  const SizedBox(height: AppDimensions.spacingL),

                  // 发送按钮：V3 Primary 填充，跟随宿主主题色，底部留安全区
                  SafeArea(
                    top: false,
                    left: false,
                    right: false,
                    minimum: const EdgeInsets.only(
                      bottom: AppDimensions.spacingS,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.spacing,
                      ),
                      child: N42Button(
                        text:
                            S.of(context)?.commonPutMoneyInRedPacket ??
                            'Put money in',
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

                  const SizedBox(height: AppDimensions.spacingM),

                  // 底部提示
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.spacingXXL,
                    ),
                    child: Text(
                      S.of(context)?.commonRedPacketRefundNotice ?? 'Unclaimed red packets will be refunded after 24 hours',
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.textSupporting,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ),

                  const SizedBox(height: AppDimensions.spacing),
                ],
              );
              return widget.isGroup ? form : IntrinsicHeight(child: form);
            },
          ),
        ),
      ),
    );
  }

  /// 红包图标（红色方形背景，金色¥符号）
  Widget _buildRedPacketIcon(double size, Color symbolColor) {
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
    String? label,
    Widget? trailing,
    Widget? child,
    VoidCallback? onTap,
  }) {
    final textColor = context.textPrimary;

    // V3 elevCard：亮色无描边 + 阴影，暗色 1px 边框；透明 Material
    // 让 InkWell 水波纹绘制在卡片之上。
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
              constraints: const BoxConstraints(
                minHeight: AppDimensions.buttonHeight,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.spacing,
                  vertical: 14,
                ),
                child:
                    child ??
                    Row(
                      children: [
                        if (label != null)
                          Flexible(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: textColor,
                                fontSize: 16,
                                height: 1.3,
                              ),
                            ),
                          ),
                        const SizedBox(width: AppDimensions.spacingS),
                        ?trailing,
                      ],
                    ),
              ),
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
                style: TextStyle(
                  color: textColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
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
                        style: TextStyle(
                          color: textColor,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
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
                          final selection = _greetingController.selection;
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
                style: TextStyle(
                  color: textColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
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
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.1,
                                          ),
                                          blurRadius: 8,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Stack(
                                      children: [
                                        // 红包图标
                                        Center(
                                          child: _buildRedPacketIcon(
                                            36,
                                            Colors.white70,
                                          ),
                                        ),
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
                                    fontSize: 12,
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
