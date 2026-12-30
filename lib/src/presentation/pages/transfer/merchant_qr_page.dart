import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/utils/debug_log.dart';
import '../../../core/utils/payment_request_uri.dart';
import '../../../core/utils/payment_asset_match.dart';
import '../../../integration/wallet_bridge.dart';
import '../../widgets/common/common_widgets.dart';

/// 商户收款二维码页
///
/// 收款方填写金额/代币/备注，生成带金额的收款二维码（[PaymentRequestUri]）。
/// 付款方扫码后即可预填转账，省去手输地址与金额（商户固定金额收款场景）。
class MerchantQrPage extends StatefulWidget {
  const MerchantQrPage({super.key});

  @override
  State<MerchantQrPage> createState() => _MerchantQrPageState();
}

class _MerchantQrPageState extends State<MerchantQrPage> {
  final GlobalKey _qrKey = GlobalKey();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _memoController = TextEditingController();

  String? _walletAddress;
  List<TokenInfo> _tokens = const [];
  TokenInfo? _selectedToken;
  bool _loading = true;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _amountController.addListener(_onChanged);
    _memoController.addListener(_onChanged);
    _load();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _memoController.dispose();
    super.dispose();
  }

  void _onChanged() => setState(() {});

  Future<void> _load() async {
    try {
      final bridge = getIt<IWalletBridge>();
      final tokens = selectableReceiveAssets(await bridge.getSupportedTokens());
      if (!mounted) return;
      setState(() {
        _walletAddress = bridge.walletAddress;
        _tokens = tokens;
        _selectedToken =
            tokens.isNotEmpty &&
                tokens
                        .where(
                          (token) =>
                              token.symbol.toLowerCase() ==
                              tokens.first.symbol.toLowerCase(),
                        )
                        .length ==
                    1
            ? tokens.first
            : null;
        _loading = false;
      });
    } catch (e) {
      debugLog('MerchantQrPage: load failed: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
    }
  }

  void _retry() {
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    _load();
  }

  /// The amount text is the reason no code can be made.
  bool get _amountInvalid {
    final amount = _amountController.text.trim();
    final asset = _selectedToken;
    return asset != null &&
        amount.isNotEmpty &&
        !isValidPaymentAmountForDecimals(amount, asset.decimals);
  }

  String? get _qrData {
    final asset = _selectedToken;
    if (asset == null) return null;
    final amount = _amountController.text.trim();
    if (_hasIdentity(asset)) {
      final request = createExactPaymentRequestForAsset(asset, amount: amount);
      return request == null ? null : PaymentRequestUri.encode(request);
    }
    final address = asset.receiverAddress ?? _walletAddress;
    if (address == null ||
        address.isEmpty ||
        amount.isNotEmpty &&
            !isValidPaymentAmountForDecimals(amount, asset.decimals)) {
      return null;
    }
    return PaymentRequestUri.encode(
      PaymentRequestData(
        receiverAddress: address,
        amount: amount,
        token: asset.symbol,
        memo: _memoController.text.trim(),
      ),
    );
  }

  bool _hasIdentity(TokenInfo asset) =>
      asset.chain != null ||
      asset.network != null ||
      asset.assetType != null ||
      asset.assetId != null;

  String? get _receiveAddress {
    final asset = _selectedToken;
    if (asset == null) return null;
    return _hasIdentity(asset)
        ? createExactPaymentRequestForAsset(asset)?.receiverAddress
        : asset.receiverAddress ?? _walletAddress;
  }

  Future<void> _shareQr() async {
    if (_qrData == null) return;
    try {
      final boundary =
          _qrKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              byteData.buffer.asUint8List(),
              mimeType: 'image/png',
              name: 'payment_qr.png',
            ),
          ],
        ),
      );
    } catch (e) {
      debugLog('MerchantQrPage: share failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: l10n?.ui3TransferMerchantQrTitle ?? 'Merchant QR',
        showBackButton: true,
        onBackPressed: () => Navigator.pop(context),
      ),
      body: _loading
          ? Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(
                  AppColors.primaryOf(context),
                ),
              ),
            )
          : _loadFailed
          ? N42EmptyState.error(
              title: l10n?.commonLoadFailed ?? 'Failed to load',
              description: l10n?.ui3CheckNetworkRetry,
              buttonText: l10n?.commonRetry ?? 'Retry',
              onButtonPressed: _retry,
            )
          : _walletAddress == null && _selectedToken?.receiverAddress == null
          ? Center(
              child: N42EmptyState(
                icon: Icons.account_balance_wallet_outlined,
                title:
                    l10n?.transferWalletNotConnected ?? 'Wallet Not Connected',
                description:
                    l10n?.transferPleaseConnectWallet ??
                    'Please connect your wallet first',
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppDimensions.spacing),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildQrCard(l10n),
                        const SizedBox(height: AppDimensions.spacingM),
                        _buildForm(l10n),
                      ],
                    ),
                  ),
                ),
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
                    child: N42Button(
                      text: l10n?.commonShare ?? 'Share',
                      size: N42ButtonSize.large,
                      onPressed: _qrData == null ? null : _shareQr,
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildQrCard(S? l10n) {
    final data = _qrData;
    final amount = _amountController.text.trim();
    final symbol = _selectedToken?.symbol ?? '';
    return RepaintBoundary(
      key: _qrKey,
      child: Container(
        padding: const EdgeInsets.all(AppDimensions.spacingL),
        decoration: chatCardDecoration(context),
        child: Column(
          children: [
            // 二维码本身保持白底黑码以确保可扫描，卡片与说明文字跟随主题
            Container(
              padding: const EdgeInsets.all(AppDimensions.spacing),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppDimensions.radiusL),
              ),
              child: data != null
                  ? QrImageView(
                      key: ValueKey<String>(data),
                      data: data,
                      version: QrVersions.auto,
                      size: 220,
                      backgroundColor: Colors.white,
                      errorStateBuilder: (ctx, error) => SizedBox(
                        height: 220,
                        child: Center(
                          child: Text(
                            l10n?.transferQrCodeGenerateFailed ??
                                'QR code generation failed',
                            style: const TextStyle(color: _qrCardText),
                          ),
                        ),
                      ),
                    )
                  : SizedBox(
                      height: 220,
                      child: Center(
                        child: Text(
                          _amountInvalid
                              ? l10n?.transferPleaseEnterValidAmount ??
                                    'Please enter a valid amount'
                              : l10n?.transferAssetUnavailable ??
                                    'Payment asset is unavailable',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: _qrCardText),
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: AppDimensions.spacingM),
            Text(
              amount.isNotEmpty
                  ? '$amount $symbol'
                  : (l10n?.transferScanQrToPayMe ?? 'Scan QR code to pay me'),
              textAlign: TextAlign.center,
              style: amount.isNotEmpty
                  ? AppTextStyles.headlineLarge.copyWith(
                      color: context.textPrimary,
                    )
                  : AppTextStyles.bodyMedium.copyWith(
                      color: context.textSecondary,
                    ),
            ),
            const SizedBox(height: AppDimensions.spacingXS),
            Text(
              _shortAddress(_receiveAddress ?? ''),
              style: TextStyle(
                fontSize: AppFontSize.footnote,
                fontFamily: 'monospace',
                color: context.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Text on the always-white QR area (theme text would be white in dark
  /// mode; AppColors.textSecondary is 3.4:1 on white).
  static const Color _qrCardText = Colors.black87;

  Widget _buildForm(S? l10n) {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacing),
      decoration: chatCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<TokenInfo>(
            isExpanded: true,
            itemHeight: 86,
            initialValue: _selectedToken,
            icon: Icon(
              Icons.arrow_drop_down,
              color: AppColors.primaryOf(context),
            ),
            dropdownColor: context.surfaceColor,
            decoration: InputDecoration(
              labelText: l10n?.transferSelectToken ?? 'Select Token',
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                vertical: AppDimensions.spacingS,
              ),
            ),
            items: _tokens
                .map(
                  (token) => DropdownMenuItem(
                    value: token,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${token.symbol} - ${token.name}'),
                        if (_hasIdentity(token))
                          Text(
                            '${token.chain} / ${token.network} · ${token.assetType}',
                          ),
                        if (token.assetId != null)
                          Text(
                            token.assetId!,
                            softWrap: true,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: context.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                )
                .toList(),
            selectedItemBuilder: (_) => _tokens
                .map(
                  (token) => Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${token.symbol} - ${token.name}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (value) => setState(() => _selectedToken = value),
          ),
          if (_selectedToken != null && _hasIdentity(_selectedToken!)) ...[
            const SizedBox(height: AppDimensions.spacingXS),
            Text(
              '${_selectedToken!.chain} / ${_selectedToken!.network} · ${_selectedToken!.assetType}',
              style: AppTextStyles.bodySmall.copyWith(
                color: context.textSecondary,
              ),
            ),
            if (_selectedToken!.assetId != null)
              Text(
                _selectedToken!.assetId!,
                softWrap: true,
                style: AppTextStyles.bodySmall.copyWith(
                  color: context.textSecondary,
                ),
              ),
          ],
          Divider(
            height: AppDimensions.spacingL,
            color: context.dividerThin,
          ),
          TextField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l10n?.commonTransferAmount ?? 'Amount',
              hintText:
                  l10n?.ui3TransferOpenAmountHint ??
                  'Leave empty for open amount',
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              suffixText: _selectedToken?.symbol,
              contentPadding: const EdgeInsets.symmetric(
                vertical: AppDimensions.spacingS,
              ),
            ),
          ),
          if (_selectedToken != null && !_hasIdentity(_selectedToken!)) ...[
            Divider(
            height: AppDimensions.spacingL,
            color: context.dividerThin,
          ),
            TextField(
              controller: _memoController,
              decoration: InputDecoration(
                labelText: l10n?.transferMemoOptional ?? 'Memo (optional)',
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: AppDimensions.spacingS,
                ),
              ),
            ),
          ],
          Divider(
            height: AppDimensions.spacingL,
            color: context.dividerThin,
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  _receiveAddress ?? '',
                  style: TextStyle(
                    fontSize: AppFontSize.subheadline,
                    height: 1.4,
                    fontFamily: 'monospace',
                    color: context.textPrimary,
                  ),
                ),
              ),
              N42IconButton(
                icon: Icons.copy,
                size: AppDimensions.iconSizeSmall,
                color: AppColors.primaryOf(context),
                tooltip: l10n?.chatCopy ?? 'Copy',
                onPressed: () {
                  final address = _receiveAddress;
                  if (address == null) return;
                  Clipboard.setData(ClipboardData(text: address));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        l10n?.commonAddressCopied ?? 'Address copied',
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _shortAddress(String addr) {
    if (addr.length <= 14) return addr;
    return '${addr.substring(0, 8)}...${addr.substring(addr.length - 6)}';
  }
}
