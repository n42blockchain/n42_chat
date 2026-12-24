import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/theme/app_icons.dart';
import '../../widgets/common/n42_app_bar.dart';
import '../../widgets/common/n42_avatar.dart';
import '../../widgets/common/n42_tap_area.dart';
import '../../widgets/common/slide_to_pay_button.dart';
import '../../../core/theme/app_dimensions.dart';

class SendTransferPage extends StatefulWidget {
  final String receiverName;
  final String? receiverAvatar;
  final Future<bool> Function(String amount, String token, String? memo) onSend;

  const SendTransferPage({
    super.key,
    required this.receiverName,
    this.receiverAvatar,
    required this.onSend,
  });

  @override
  State<SendTransferPage> createState() => _SendTransferPageState();
}

class _SendTransferPageState extends State<SendTransferPage> {
  final _amountController = TextEditingController();
  final _memoController = TextEditingController();

  String _selectedToken = 'CNY';
  var _isSending = false;
  var _submitAttempt = 0;
  RegExp? _cachedAmountRegex;
  String? _cachedAmountPattern;
  final List<String> _tokens = ['CNY', 'ETH', 'USDT', 'BTC'];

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
  void dispose() {
    _amountController.dispose();
    _memoController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_isSending) return;

    final amount = _amountController.text.trim();
    if (amount.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.commonEnterTransferAmount ??
                'Please enter transfer amount',
          ),
        ),
      );
      return;
    }

    setState(() => _isSending = true);

    final success = await widget.onSend(
      amount,
      _selectedToken,
      _memoController.text.trim().isNotEmpty
          ? _memoController.text.trim()
          : null,
    );

    if (!mounted) return;

    if (success) {
      Navigator.of(context).pop();
      return;
    }

    setState(() {
      _isSending = false;
      _submitAttempt += 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    final avatar = widget.receiverAvatar;
    final secondary = AppTextStyles.bodyMedium.copyWith(
      color: context.textSecondary,
    );

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: l10n?.commonTransfer ?? 'Transfer',
        leading: IconButton(
          icon: const Icon(AppIcons.close, size: 22),
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppDimensions.spacing),
              child: Column(
                children: [
                  // 接收者信息
                  N42Avatar(
                    imageUrl: avatar,
                    name: widget.receiverName,
                    size: 56,
                  ),
                  const SizedBox(height: AppDimensions.spacingM),
                  Text(
                    l10n?.commonTransferTo ?? 'Transfer to',
                    style: secondary,
                  ),
                  Text(
                    widget.receiverName,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.headlineMedium.copyWith(
                      color: context.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spacingXL),
                  _buildAmountCard(context, secondary),
                  const SizedBox(height: AppDimensions.spacingS),
                  // 转账说明
                  Container(
                    decoration: chatCardDecoration(context),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.spacing,
                      vertical: AppDimensions.spacingS,
                    ),
                    child: TextField(
                      controller: _memoController,
                      maxLength: 50,
                      style: AppTextStyles.bodyLarge.copyWith(
                        color: context.textPrimary,
                      ),
                      decoration: _plainDecoration(
                        l10n?.commonAddTransferNote ?? 'Add transfer note',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 滑动确认转账（微信支付风格 — 防止误触）
          SafeArea(
            top: false,
            minimum: const EdgeInsets.only(bottom: AppDimensions.spacing),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.spacing,
                AppDimensions.spacingS,
                AppDimensions.spacing,
                0,
              ),
              child: SlideToPayButton(
                key: ValueKey('send_transfer_submit_$_submitAttempt'),
                label: l10n?.slideToPayLabel ?? '→→→  Slide to confirm',
                confirmingLabel: l10n?.slideToPayConfirming ?? 'Confirming...',
                trackColor: AppColors.primaryOnTintOf(context),
                onConfirmed: () {
                  unawaited(_send());
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAmountCard(BuildContext context, TextStyle labelStyle) {
    final l10n = S.of(context);
    return Container(
      decoration: chatCardDecoration(context),
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spacing,
        vertical: AppDimensions.spacingM,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n?.commonTransferAmount ?? 'Transfer Amount',
                  style: labelStyle,
                ),
              ),
              // 44pt hit area around the token pill.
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
                        size: AppDimensions.iconSizeSmall,
                        color: context.textSecondary,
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
            style: TextStyle(
              fontSize: 40,
              height: 1.2,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: context.textPrimary,
            ),
            decoration: _plainDecoration(
              l10n?.transferAmountHintZero ?? '0.00',
            ),
          ),
        ],
      ),
    );
  }

  // The host inputDecorationTheme draws its own borders and fill, so each one
  // is overridden here.
  InputDecoration _plainDecoration(String hint) => InputDecoration(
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

  void _showTokenPicker() {
    final surfaceColor = context.surfaceColor;
    final textColor = context.textPrimary;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: surfaceColor,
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
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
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
}

/// 发转账弹窗（兼容性包装，自动跳转到全屏页面）
class SendTransferDialog extends StatefulWidget {
  final String receiverName;
  final String? receiverAvatar;
  final Future<bool> Function(String amount, String token, String? memo) onSend;

  const SendTransferDialog({
    super.key,
    required this.receiverName,
    this.receiverAvatar,
    required this.onSend,
  });

  @override
  State<SendTransferDialog> createState() => _SendTransferDialogState();
}

class _SendTransferDialogState extends State<SendTransferDialog> {
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_navigated || !mounted) return;
      _navigated = true;
      final navigator = Navigator.of(context);
      navigator.pop();
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => SendTransferPage(
            receiverName: widget.receiverName,
            receiverAvatar: widget.receiverAvatar,
            onSend: widget.onSend,
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}

/// 红包详情页面（仿微信）
