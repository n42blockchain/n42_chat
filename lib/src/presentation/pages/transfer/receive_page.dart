import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/utils/payment_asset_match.dart';
import '../../../core/utils/payment_request_uri.dart';
import '../../../integration/wallet_bridge.dart';
import '../../blocs/transfer/transfer_bloc.dart';
import '../../blocs/transfer/transfer_event.dart';
import '../../blocs/transfer/transfer_state.dart';
import '../../helpers/bloc_message_helper.dart';
import '../../widgets/common/common_widgets.dart';
import 'merchant_qr_page.dart';

/// 收款页面
class ReceivePage extends StatefulWidget {
  final String? roomId;

  const ReceivePage({super.key, this.roomId});

  @override
  State<ReceivePage> createState() => _ReceivePageState();
}

class _ReceivePageState extends State<ReceivePage> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _memoController = TextEditingController();

  TokenInfo? _selectedToken;
  bool _showRequestForm = false;

  @override
  void initState() {
    super.initState();
    context.read<TransferBloc>().add(const LoadWalletInfo());
  }

  @override
  void dispose() {
    _amountController.dispose();
    _memoController.dispose();
    super.dispose();
  }

  void _createPaymentRequest() {
    final amount = _amountController.text.trim();
    final memo = _memoController.text.trim();

    if (_selectedToken == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.transferPleaseSelectToken ?? 'Please select a token',
          ),
        ),
      );
      return;
    }

    if (!isValidPaymentAmountForDecimals(amount, _selectedToken!.decimals)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.transferPleaseEnterValidAmount ??
                'Please enter a valid amount',
          ),
        ),
      );
      return;
    }

    final selected = _selectedToken!;
    final exact = _hasIdentity(selected);
    if (exact &&
        createExactPaymentRequestForAsset(selected, amount: amount) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.transferAssetUnavailable ??
                'Payment asset is unavailable',
          ),
        ),
      );
      return;
    }

    if (widget.roomId != null) {
      context.read<TransferBloc>().add(
        CreatePaymentRequest(
          roomId: widget.roomId!,
          amount: amount,
          token: _selectedToken!.symbol,
          memo: memo.isNotEmpty ? memo : null,
          chain: exact ? selected.chain : null,
          network: exact ? selected.network : null,
          assetType: exact ? selected.assetType : null,
          assetId: exact ? selected.assetId : null,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TransferBloc, TransferState>(
      listener: (context, state) {
        if (state.status == TransferBlocStatus.paymentCreated) {
          Navigator.pop(context, state.paymentRequest!);
        } else if (state.status == TransferBlocStatus.failure &&
            state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(resolveBlocMessage(context, state.errorMessage!)),
            ),
          );
        }
      },
      builder: (context, state) {
        String? walletAddress;
        List<TokenInfo> tokens = [];

        // A failed request keeps the loaded wallet; it is not a disconnect.
        if (state.isWalletLoaded) {
          walletAddress = state.walletAddress;
          tokens = selectableReceiveAssets(state.tokens);

          if (_selectedToken != null &&
              !tokens.any((token) => identical(token, _selectedToken))) {
            _selectedToken = null;
          }

          if (_selectedToken == null &&
              tokens.isNotEmpty &&
              tokens
                      .where(
                        (token) =>
                            token.symbol.toLowerCase() ==
                            tokens.first.symbol.toLowerCase(),
                      )
                      .length ==
                  1) {
            _selectedToken = tokens.first;
          }
        }

        return Scaffold(
          backgroundColor: context.pageBackground,
          appBar: N42AppBar(
            title: S.of(context)?.transferReceive ?? 'Receive',
            leading: IconButton(
              icon: const Icon(AppIcons.close),
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              onPressed: () => Navigator.pop(context),
            ),
          ),
          body: _buildBody(walletAddress, tokens, state),
        );
      },
    );
  }

  Widget _buildBody(
    String? walletAddress,
    List<TokenInfo> tokens,
    TransferState state,
  ) {
    if (state.isProcessing ||
        state.status == TransferBlocStatus.initial && !state.isWalletLoaded) {
      return Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(
            AppColors.primaryOf(context),
          ),
        ),
      );
    }

    if (walletAddress == null) {
      return Center(
        child: N42EmptyState(
          icon: Icons.account_balance_wallet_outlined,
          title:
              S.of(context)?.transferWalletNotConnected ??
              'Wallet Not Connected',
          description:
              S.of(context)?.transferPleaseConnectWallet ??
              'Please connect your wallet first',
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDimensions.spacing),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 代币选择
          _buildSectionTitle(
            S.of(context)?.transferSelectToken ?? 'Select Token',
          ),
          const SizedBox(height: AppDimensions.spacingS),
          _buildTokenSelector(tokens),
          if (_selectedToken != null && _hasIdentity(_selectedToken!)) ...[
            const SizedBox(height: AppDimensions.spacingXS),
            _buildSelectedAssetDetail(),
          ],

          const SizedBox(height: AppDimensions.spacingL),

          // 收款二维码
          _buildQRCode(walletAddress),

          const SizedBox(height: AppDimensions.spacingM),

          // 钱包地址
          if (_receiveAddress(walletAddress) != null)
            _buildAddressSection(_receiveAddress(walletAddress)!),

          const SizedBox(height: AppDimensions.spacingXL),

          // 发送收款请求按钮：聊天内收款的主操作
          if (widget.roomId != null) ...[
            if (_showRequestForm)
              _buildRequestForm(tokens)
            else
              N42Button(
                text:
                    S.of(context)?.transferSendPaymentRequest ??
                    'Send Payment Request',
                size: N42ButtonSize.large,
                onPressed: () {
                  setState(() {
                    _showRequestForm = true;
                  });
                },
              ),
            const SizedBox(height: AppDimensions.spacingS),
          ],

          // 商户收款码（带金额二维码）：独立收款页时为主操作
          N42Button(
            text:
                S.of(context)?.ui3TransferMerchantQrWithAmount ??
                'Merchant QR (with amount)',
            size: N42ButtonSize.large,
            type: widget.roomId == null
                ? N42ButtonType.primary
                : N42ButtonType.text,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const MerchantQrPage()),
              );
            },
          ),
          const SizedBox(height: AppDimensions.spacingS),
        ],
      ),
    );
  }

  Widget _buildQRCode(String walletAddress) {
    final asset = _selectedToken;
    final request = asset != null && _hasIdentity(asset)
        ? createExactPaymentRequestForAsset(asset)
        : null;
    final data = asset == null
        ? null
        : _hasIdentity(asset)
        ? (request == null ? null : PaymentRequestUri.encode(request))
        : asset.receiverAddress ?? walletAddress;
    return Container(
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
                    errorStateBuilder: (ctx, error) => Center(
                      child: Text(
                        S.of(context)?.transferQrCodeGenerateFailed ??
                            'QR code generation failed',
                        style: const TextStyle(color: _qrCardText),
                      ),
                    ),
                  )
                : SizedBox(
                    height: 220,
                    child: Center(
                      child: Text(
                        S.of(context)?.transferAssetUnavailable ??
                            'Payment asset is unavailable',
                        style: const TextStyle(color: _qrCardText),
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: AppDimensions.spacingM),
          Text(
            S.of(context)?.transferScanQrToPayMe ?? 'Scan QR code to pay me',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(
              color: context.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  /// Text on the always-white QR area (theme text would be white in dark
  /// mode; AppColors.textSecondary is 3.4:1 on white).
  static const Color _qrCardText = Colors.black87;

  bool _hasIdentity(TokenInfo asset) =>
      asset.chain != null ||
      asset.network != null ||
      asset.assetType != null ||
      asset.assetId != null;

  String? _receiveAddress(String walletAddress) {
    final asset = _selectedToken;
    if (asset == null) return null;
    return _hasIdentity(asset)
        ? createExactPaymentRequestForAsset(asset)?.receiverAddress
        : asset.receiverAddress ?? walletAddress;
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTextStyles.sectionHeader.copyWith(color: context.textSecondary),
    );
  }

  Widget _buildTokenSelector(List<TokenInfo> tokens) => Container(
    decoration: chatCardDecoration(context),
    child: DropdownButtonFormField<TokenInfo>(
      isExpanded: true,
      itemHeight: 86,
      initialValue: _selectedToken,
      icon: Icon(Icons.arrow_drop_down, color: AppColors.primaryOf(context)),
      dropdownColor: context.surfaceColor,
      style: AppTextStyles.headlineSmall.copyWith(color: context.textPrimary),
      decoration: const InputDecoration(
        filled: false,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
        errorBorder: InputBorder.none,
        focusedErrorBorder: InputBorder.none,
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppDimensions.spacing,
          vertical: AppDimensions.spacingM,
        ),
      ),
      items: tokens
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
      selectedItemBuilder: (_) => tokens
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
  );

  Widget _buildSelectedAssetDetail() {
    final token = _selectedToken!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${token.chain} / ${token.network} · ${token.assetType}',
          style: AppTextStyles.bodySmall.copyWith(color: context.textSecondary),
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
    );
  }

  Widget _buildAddressSection(String walletAddress) {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacing),
      decoration: chatCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            S.of(context)?.transferMyWalletAddress ?? 'My Wallet Address',
            style: AppTextStyles.bodySmall.copyWith(
              color: context.textSecondary,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingS),
          Row(
            children: [
              Expanded(
                child: Text(
                  walletAddress,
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
                tooltip: S.of(context)?.chatCopy ?? 'Copy',
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: walletAddress));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        S.of(context)?.commonAddressCopied ?? 'Address copied',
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

  Widget _buildRequestForm(List<TokenInfo> tokens) {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacing),
      decoration: chatCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            S.of(context)?.transferCreatePaymentRequest ??
                'Create Payment Request',
            style: AppTextStyles.headlineSmall.copyWith(
              color: context.textPrimary,
            ),
          ),

          const SizedBox(height: AppDimensions.spacingM),

          // 代币选择与资产详情
          _buildSectionTitle(
            _selectedToken?.name ??
                (S.of(context)?.transferPleaseSelectToken ??
                    'Please select a token'),
          ),
          if (_selectedToken != null && _hasIdentity(_selectedToken!)) ...[
            const SizedBox(height: AppDimensions.spacingXS),
            _buildSelectedAssetDetail(),
          ],

          const Divider(height: AppDimensions.spacingL),

          // 金额输入
          _buildSectionTitle(S.of(context)?.commonTransferAmount ?? 'Amount'),
          const SizedBox(height: AppDimensions.spacingXS),
          TextField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: AppTextStyles.bodyLarge.copyWith(color: context.textPrimary),
            decoration: InputDecoration(
              hintText: S.of(context)?.transferAmountHintZero ?? '0.00',
              hintStyle: TextStyle(color: context.textSecondary),
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              suffixText: _selectedToken?.symbol,
              suffixStyle: TextStyle(color: context.textSecondary),
              contentPadding: EdgeInsets.zero,
              isDense: true,
            ),
          ),

          const Divider(height: AppDimensions.spacingL),

          // 备注输入
          _buildSectionTitle(
            S.of(context)?.transferMemoOptional ?? 'Memo (optional)',
          ),
          const SizedBox(height: AppDimensions.spacingXS),
          TextField(
            controller: _memoController,
            style: AppTextStyles.bodyLarge.copyWith(color: context.textPrimary),
            decoration: InputDecoration(
              hintText: S.of(context)?.transferAddMemoHint ?? 'Add memo',
              hintStyle: TextStyle(color: context.textSecondary),
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              isDense: true,
            ),
          ),

          const Divider(height: AppDimensions.spacingL),

          // 按钮
          Row(
            children: [
              Expanded(
                child: N42Button(
                  text: S.of(context)?.commonCancel ?? 'Cancel',
                  type: N42ButtonType.secondary,
                  onPressed: () {
                    setState(() {
                      _showRequestForm = false;
                    });
                  },
                ),
              ),
              const SizedBox(width: AppDimensions.spacingM),
              Expanded(
                child: N42Button(
                  text: S.of(context)?.transferSendRequest ?? 'Send Request',
                  onPressed: _createPaymentRequest,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
