import 'dart:async';

import '../../../core/utils/payment_request_uri.dart';
import '../../../core/utils/payment_asset_match.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../../integration/wallet_bridge.dart';
import '../../blocs/transfer/transfer_bloc.dart';
import '../../blocs/transfer/transfer_event.dart';
import '../../blocs/transfer/transfer_state.dart';
import '../../helpers/bloc_message_helper.dart';
import '../../widgets/common/common_widgets.dart';
import '../qrcode/scan_qr_page.dart';

/// 转账页面
class TransferPage extends StatefulWidget {
  final String roomId;
  final String? recipientAddress;
  final String? recipientName;
  final PaymentRequest? paymentRequest;

  const TransferPage({
    super.key,
    required this.roomId,
    this.recipientAddress,
    this.recipientName,
    this.paymentRequest,
  });

  @override
  State<TransferPage> createState() => _TransferPageState();
}

class _TransferPageState extends State<TransferPage> {
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _memoController = TextEditingController();

  TokenInfo? _selectedToken;
  PaymentRequestData? _scannedPayment;
  bool _isAddressValid = false;
  String? _scanError;
  WalletUserInfo? _recipientInfo;

  /// Set when a transfer/payment event is dispatched; blocks double submit
  /// until the bloc reports a failure (success pops the page).
  bool _isSubmitting = false;
  Timer? _submitReleaseTimer;

  bool get _isPaymentRequestMode => widget.paymentRequest != null;
  bool get _hasExactRequest =>
      widget.paymentRequest?.chain != null ||
      widget.paymentRequest?.network != null ||
      widget.paymentRequest?.assetType != null ||
      widget.paymentRequest?.assetId != null;

  PaymentRequestData? get _paymentData {
    final request = widget.paymentRequest;
    if (request != null) {
      return PaymentRequestData(
        receiverAddress: request.receiverAddress,
        amount: request.amount,
        token: _hasExactRequest ? '' : request.token,
        chain: request.chain,
        network: request.network,
        assetType: request.assetType,
        assetId: request.assetId,
      );
    }
    return _scannedPayment;
  }

  List<TokenInfo> _choices(List<TokenInfo> tokens) {
    final payment = _paymentData;
    if (payment == null) return tokens;
    if (_hasExactRequest && !PaymentRequestUri.isValidExactData(payment)) {
      return [];
    }
    final result = resolvePaymentAsset(payment, tokens);
    if (payment.hasExactIdentity) {
      final asset = result.asset;
      return result.status == PaymentAssetResolutionStatus.matched &&
              asset != null &&
              (widget.paymentRequest == null ||
                  asset.symbol == widget.paymentRequest!.token)
          ? [asset]
          : [];
    }
    return result.candidates;
  }

  static bool _hasAssetIdentity(TokenInfo token) =>
      token.chain != null ||
      token.network != null ||
      token.assetType != null ||
      token.assetId != null;

  void _showAssetUnavailable() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          S.of(context)?.transferAssetUnavailable ??
              'Payment asset is unavailable',
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    context.read<TransferBloc>().add(const LoadWalletInfo());

    final initialAddress =
        widget.paymentRequest?.receiverAddress ?? widget.recipientAddress;
    if (initialAddress != null && initialAddress.isNotEmpty) {
      _addressController.text = initialAddress;
      _validateAddress(initialAddress);
    }

    if (_isPaymentRequestMode) {
      _amountController.text = widget.paymentRequest!.amount;
      _memoController.text = widget.paymentRequest!.memo ?? '';
    }
  }

  @override
  void dispose() {
    _submitReleaseTimer?.cancel();
    _addressController.dispose();
    _amountController.dispose();
    _memoController.dispose();
    super.dispose();
  }

  void _validateAddress(String address) {
    if (address.isNotEmpty) {
      context.read<TransferBloc>().add(ValidateAddress(address));
    } else {
      setState(() {
        _isAddressValid = false;
        _recipientInfo = null;
      });
    }
  }

  void _submitTransfer() {
    if (_isSubmitting) return;
    final address = _addressController.text.trim();
    final amount = _amountController.text.trim();
    final memo = _memoController.text.trim();

    if (_isPaymentRequestMode) {
      final expiresAt = widget.paymentRequest?.expiresAt;
      if (expiresAt != null && DateTime.now().isAfter(expiresAt)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(S.of(context)?.commonExpired ?? 'Expired')),
        );
        return;
      }
    }

    if (!_isAddressValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.transferEnterValidAddress ??
                'Please enter a valid address',
          ),
        ),
      );
      return;
    }

    if (_selectedToken != null &&
        !isValidPaymentAmountForDecimals(amount, _selectedToken!.decimals)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.transferEnterValidAmount ??
                'Please enter a valid amount',
          ),
        ),
      );
      return;
    }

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

    final selected = _selectedToken!;
    final tokens = context.read<TransferBloc>().state.tokens;
    if (!_choices(tokens).any((candidate) => identical(candidate, selected))) {
      _showAssetUnavailable();
      return;
    }
    final hasIdentity = _hasAssetIdentity(selected);
    final selectedData = PaymentRequestData(
      receiverAddress: address,
      amount: amount,
      chain: selected.chain,
      network: selected.network,
      assetType: selected.assetType,
      assetId: selected.assetId,
    );
    final exactMatch =
        hasIdentity &&
        identical(resolvePaymentAsset(selectedData, tokens).asset, selected) &&
        createExactPaymentRequestForAsset(selected) != null;
    if (hasIdentity && !exactMatch ||
        !hasIdentity &&
            tokens
                    .where(
                      (token) =>
                          token.symbol.toLowerCase() ==
                          selected.symbol.toLowerCase(),
                    )
                    .length !=
                1 ||
        _hasExactRequest && !exactMatch) {
      _showAssetUnavailable();
      return;
    }

    setState(() => _isSubmitting = true);
    if (_isPaymentRequestMode) {
      final request = widget.paymentRequest!;
      context.read<TransferBloc>().add(
        FulfillPaymentRequest(
          roomId: widget.roomId,
          requestId: request.requestId,
          receiverAddress: request.receiverAddress,
          amount: request.amount,
          token: request.token,
          chain: exactMatch ? selected.chain : null,
          network: exactMatch ? selected.network : null,
          assetType: exactMatch ? selected.assetType : null,
          assetId: exactMatch ? selected.assetId : null,
        ),
      );
      _releaseSubmitIfRejected();
      return;
    }

    context.read<TransferBloc>().add(
      InitiateTransfer(
        roomId: widget.roomId,
        receiverAddress: address,
        amount: amount,
        token: selected.symbol,
        memo: memo.isNotEmpty ? memo : null,
        chain: exactMatch ? selected.chain : null,
        network: exactMatch ? selected.network : null,
        assetType: exactMatch ? selected.assetType : null,
        assetId: exactMatch ? selected.assetId : null,
      ),
    );
    _releaseSubmitIfRejected();
  }

  /// A pre-validation failure equal to the current state is deduplicated by
  /// the bloc and never reaches the listener; release the guard when the
  /// dispatch did not start processing.
  void _releaseSubmitIfRejected() {
    final bloc = context.read<TransferBloc>();
    // Cancelled in dispose so no timer outlives the page.
    _submitReleaseTimer?.cancel();
    _submitReleaseTimer = Timer(Duration.zero, () {
      if (!mounted || !_isSubmitting) return;
      final status = bloc.state.status;
      if (status != TransferBlocStatus.processing &&
          status != TransferBlocStatus.success) {
        setState(() => _isSubmitting = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    return BlocConsumer<TransferBloc, TransferState>(
      listener: (context, state) {
        if (state.status == TransferBlocStatus.failure && _isSubmitting) {
          setState(() => _isSubmitting = false);
        }
        if (state.status == TransferBlocStatus.addressValidated &&
            state.validatedAddress == _addressController.text.trim()) {
          setState(() {
            _isAddressValid = state.isAddressValid!;
            _recipientInfo = state.userInfo;
          });
        } else if (state.status == TransferBlocStatus.success) {
          Navigator.pop(context, state.lastTransfer!);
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
        return Scaffold(
          backgroundColor: context.pageBackground,
          appBar: N42AppBar(
            title: _isPaymentRequestMode
                ? (S.of(context)?.commonPayment ?? 'Payment')
                : (S.of(context)?.transferTitle ?? 'Transfer'),
            leading: IconButton(
              icon: const Icon(AppIcons.close, size: 22),
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              onPressed: () => Navigator.pop(context),
            ),
          ),
          body: _buildBody(state, isDark),
        );
      },
    );
  }

  Widget _buildBody(TransferState state, bool isDark) {
    if (state.isProcessing) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(
                AppColors.primaryOf(context),
              ),
            ),
            const SizedBox(height: AppDimensions.spacing),
            Builder(
              builder: (ctx) => Text(
                state.processingMessage != null
                    ? resolveBlocMessage(ctx, state.processingMessage!)
                    : '...',
              ),
            ),
          ],
        ),
      );
    }

    final tokens = state.tokens;
    final balances = state.balances;
    final choices = _choices(tokens);
    if (_selectedToken == null ||
        !choices.any((token) => identical(token, _selectedToken))) {
      _selectedToken = _isPaymentRequestMode || _scannedPayment != null
          ? (choices.length == 1 ? choices.single : null)
          : (choices.isNotEmpty &&
                    choices
                            .where(
                              (token) =>
                                  token.symbol.toLowerCase() ==
                                  choices.first.symbol.toLowerCase(),
                            )
                            .length ==
                        1
                ? choices.first
                : null);
    }

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppDimensions.spacing),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 收款地址
                _buildSectionTitle(
                  S.of(context)?.transferReceiverAddressLabel ??
                      'Receiver Address',
                ),
                const SizedBox(height: AppDimensions.spacingS),
                _buildAddressInput(isDark),

                // 收款人信息
                if (_recipientInfo != null || widget.recipientName != null)
                  _buildRecipientInfo(isDark),

                const SizedBox(height: AppDimensions.spacingXL),

                // 代币选择
                _buildSectionTitle(
                  S.of(context)?.transferSelectTokenLabel ?? 'Select Token',
                ),
                const SizedBox(height: AppDimensions.spacingS),
                _buildTokenSelector(
                  choices,
                  balances,
                  isLoading:
                      state.status == TransferBlocStatus.initial &&
                      !state.isWalletLoaded,
                ),

                const SizedBox(height: AppDimensions.spacingXL),

                // 转账金额
                _buildSectionTitle(
                  S.of(context)?.transferAmountLabel ?? 'Transfer Amount',
                ),
                const SizedBox(height: AppDimensions.spacingS),
                _buildAmountInput(balances, isDark),

                const SizedBox(height: AppDimensions.spacingXL),

                // 备注
                _buildSectionTitle(
                  S.of(context)?.transferMemoLabel ?? 'Memo (Optional)',
                ),
                const SizedBox(height: AppDimensions.spacingS),
                _buildMemoInput(isDark),
              ],
            ),
          ),
        ),

        // 转账按钮固定在底部安全区上方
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
            child: _buildSubmitButton(isDark),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTextStyles.sectionHeader.copyWith(color: context.textSecondary),
    );
  }

  Widget _buildAddressInput(bool isDark) {
    return Container(
      decoration: chatCardDecoration(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _addressController,
                  readOnly: _isPaymentRequestMode,
                  // Wraps so the whole address can be checked before sending.
                  minLines: 1,
                  maxLines: 3,
                  keyboardType: TextInputType.text,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.singleLineFormatter,
                  ],
                  decoration: InputDecoration(
                    hintText:
                        S.of(context)?.transferEnterOrPasteAddress ??
                        'Enter or paste wallet address',
                    // 主题里的 inputDecorationTheme 指定了 enabledBorder，
                    // 只设置 border: none 时内层边框仍会画出来，需要逐项覆盖。
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.spacing,
                      vertical: 14,
                    ),
                    hintStyle: TextStyle(color: context.textSecondary),
                  ),
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: context.textPrimary,
                  ),
                  onChanged: (value) {
                    _scannedPayment = null;
                    _validateAddress(value.trim());
                  },
                ),
              ),
              if (!_isPaymentRequestMode) ...[
                N42IconButton(
                  icon: Icons.content_paste_rounded,
                  size: AppDimensions.iconSizeSmall,
                  color: AppColors.primaryOf(context),
                  tooltip: MaterialLocalizations.of(context).pasteButtonLabel,
                  onPressed: () async {
                    final data = await Clipboard.getData(Clipboard.kTextPlain);
                    if (!mounted) return;
                    if (data?.text != null) {
                      _addressController.text = data!.text!;
                      _validateAddress(data.text!.trim());
                    }
                  },
                ),
                N42IconButton(
                  icon: Icons.qr_code_scanner_rounded,
                  size: AppDimensions.iconSizeSmall,
                  color: AppColors.primaryOf(context),
                  tooltip: S.of(context)?.commonScan ?? 'Scan',
                  onPressed: () async {
                    final raw = await Navigator.of(context).push<String>(
                      MaterialPageRoute<String>(
                        builder: (_) => const ScanQRPage(returnRawValue: true),
                      ),
                    );
                    if (!mounted || raw == null || raw.isEmpty) return;
                    final payment =
                        PaymentRequestUri.tryParseExact(raw) ??
                        PaymentRequestUri.tryParse(raw);
                    final tokens = context.read<TransferBloc>().state.tokens;
                    final choices = payment == null
                        ? <TokenInfo>[]
                        : (payment.hasExactIdentity
                              ? (resolvePaymentAsset(payment, tokens).asset ==
                                        null
                                    ? <TokenInfo>[]
                                    : [
                                        resolvePaymentAsset(
                                          payment,
                                          tokens,
                                        ).asset!,
                                      ])
                              : resolvePaymentAsset(
                                  payment,
                                  tokens,
                                ).candidates);
                    if ((payment != null && choices.isEmpty) ||
                        (payment == null &&
                            Uri.tryParse(raw)?.hasScheme == true)) {
                      setState(() {
                        _scanError =
                            S.of(context)?.transferAssetUnavailable ??
                            'Payment asset is unavailable';
                      });
                      return;
                    }
                    final address = payment?.receiverAddress ?? raw.trim();
                    setState(() {
                      _scanError = null;
                      _isAddressValid = false;
                      _recipientInfo = null;
                      _scannedPayment = payment;
                      _selectedToken = choices.length == 1
                          ? choices.single
                          : null;
                    });
                    _addressController.text = address;
                    _validateAddress(address);
                    // Scanning only fills fields; payment still requires confirmation.
                    if (payment != null) {
                      _amountController.text = payment.amount;
                      _memoController.text = payment.memo ?? '';
                    }
                  },
                ),
              ],
            ],
          ),
          if (_scanError != null && _scanError!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.spacing,
                0,
                AppDimensions.spacing,
                AppDimensions.spacingS,
              ),
              child: Text(
                _scanError!,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.errorTextOf(context),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRecipientInfo(bool isDark) {
    final name = _recipientInfo?.displayName ?? widget.recipientName;
    final avatar = _recipientInfo?.avatarUrl;

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          N42Avatar(imageUrl: avatar, name: name ?? '', size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name ?? (S.of(context)?.commonUnknownUser ?? 'Unknown User'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.headlineSmall.copyWith(
                    color: context.textPrimary,
                  ),
                ),
                if (_isAddressValid)
                  Text(
                    S.of(context)?.transferAddressVerified ??
                        'Address verified',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    // Green text on the page needs a darker shade (2.2:1 raw).
                    style: AppTextStyles.bodySmall.copyWith(
                      color: ChatContrast.onTint(
                        AppColors.success,
                        [context.pageBackground],
                        dark: isDark,
                        alpha: 0,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTokenSelector(
    List<TokenInfo> visibleTokens,
    Map<String, String> balances, {
    required bool isLoading,
  }) {
    if (visibleTokens.isEmpty) {
      return Container(
        width: double.infinity,
        decoration: chatCardDecoration(context),
        padding: const EdgeInsets.all(AppDimensions.spacing),
        child: isLoading
            ? const N42Loading()
            : N42EmptyState(
                icon: Icons.account_balance_wallet_outlined,
                iconSize: 40,
                iconColor: context.textSecondary,
                title:
                    S.of(context)?.transferAssetUnavailable ??
                    'Payment asset is unavailable',
              ),
      );
    }

    return Container(
      decoration: chatCardDecoration(context),
      constraints: const BoxConstraints(maxHeight: 260),
      // Transparent Material above the card color so row ripples are visible.
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        clipBehavior: Clip.antiAlias,
        // Bounded by maxHeight, so only the rows in view are built.
        child: ListView.builder(
          shrinkWrap: true,
          primary: false,
          padding: EdgeInsets.zero,
          itemCount: visibleTokens.length,
          itemBuilder: (context, index) =>
              _buildTokenRow(visibleTokens[index], balances),
        ),
      ),
    );
  }

  Widget _buildTokenRow(TokenInfo token, Map<String, String> balances) {
    final isSelected = identical(_selectedToken, token);
    final accent = AppColors.primaryOf(context);
    final detailStyle = AppTextStyles.bodySmall.copyWith(
      color: context.textSecondary,
    );

    return Semantics(
      selected: isSelected,
      child: InkWell(
        onTap: _hasExactRequest
            ? null
            : () {
                setState(() {
                  _selectedToken = token;
                });
              },
        child: Ink(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spacing,
            vertical: AppDimensions.spacingM,
          ),
          color: isSelected ? accent.withValues(alpha: 0.1) : null,
          child: Row(
            children: [
              // 代币图标
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.disabledBgOf(context.isDarkMode),
                child: Text(
                  token.symbol.substring(0, token.symbol.length.clamp(0, 2)),
                  style: AppTextStyles.bodySmall.copyWith(
                    fontWeight: FontWeight.w600,
                    color: context.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: AppDimensions.spacingM),
              // 代币信息
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      token.symbol,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.headlineSmall.copyWith(
                        color: context.textPrimary,
                      ),
                    ),
                    Text(
                      token.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: detailStyle,
                    ),
                    if (_hasAssetIdentity(token))
                      Text(
                        '${token.chain ?? '?'} / ${token.network ?? '?'} · ${token.assetType ?? '?'}',
                        style: detailStyle,
                      ),
                    if (token.assetId != null)
                      Text(token.assetId!, softWrap: true, style: detailStyle),
                  ],
                ),
              ),
              const SizedBox(width: AppDimensions.spacingS),
              // 余额
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _balanceText(token, balances),
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                      color: context.textPrimary,
                    ),
                  ),
                  Text(
                    S.of(context)?.transferAvailable ?? 'Available',
                    style: detailStyle,
                  ),
                ],
              ),
              const SizedBox(width: AppDimensions.spacingS),
              // 选中标记
              SizedBox(
                width: AppDimensions.iconSizeSmall,
                child: isSelected
                    ? Icon(
                        Icons.check_circle,
                        color: accent,
                        size: AppDimensions.iconSizeSmall,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// '--' when the balance is not known, never a made-up zero.
  static String _balanceText(TokenInfo? token, Map<String, String> balances) =>
      token == null || _hasAssetIdentity(token)
      ? '--'
      : balances[token.symbol] ?? '--';

  Widget _buildAmountInput(Map<String, String> balances, bool isDark) {
    final balance = _balanceText(_selectedToken, balances);

    return Container(
      decoration: chatCardDecoration(context),
      padding: const EdgeInsets.all(AppDimensions.spacing),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _amountController,
                  readOnly:
                      _isPaymentRequestMode ||
                      (_scannedPayment?.hasExactIdentity == true &&
                          _scannedPayment!.hasAmount),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    hintText: S.of(context)?.transferAmountHintZero ?? '0.00',
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    hintStyle: TextStyle(color: context.textSecondary),
                    contentPadding: EdgeInsets.zero,
                  ),
                  style: TextStyle(
                    fontSize: 36,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: context.textPrimary,
                  ),
                ),
              ),
              Text(
                _selectedToken?.symbol ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.headlineSmall.copyWith(
                  color: context.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spacingS),
          Row(
            children: [
              Expanded(
                child: Text(
                  S
                      .of(context)!
                      .transferAvailableBalance(
                        balance,
                        _selectedToken?.symbol ?? '',
                      ),
                  style: AppTextStyles.bodySmall.copyWith(
                    color: context.textSecondary,
                  ),
                ),
              ),
              if (!_isPaymentRequestMode &&
                  (_selectedToken == null ||
                      !_hasAssetIdentity(_selectedToken!))) ...[
                TextButton(
                  onPressed: balance == '--'
                      ? null
                      : () {
                          _amountController.text = balance;
                        },
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primaryOf(context),
                    minimumSize: const Size(44, AppDimensions.buttonHeight),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.spacingS,
                    ),
                  ),
                  child: Text(S.of(context)?.commonAll ?? 'All'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMemoInput(bool isDark) {
    return Container(
      decoration: chatCardDecoration(context),
      child: TextField(
        controller: _memoController,
        readOnly: _isPaymentRequestMode,
        decoration: InputDecoration(
          hintText: S.of(context)?.transferAddMemoHint ?? 'Add memo',
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          contentPadding: const EdgeInsets.all(AppDimensions.spacing),
          hintStyle: TextStyle(color: context.textSecondary),
        ),
        style: AppTextStyles.bodyMedium.copyWith(color: context.textPrimary),
        maxLines: 2,
      ),
    );
  }

  Widget _buildSubmitButton(bool isDark) {
    return SizedBox(
      width: double.infinity,
      child: N42Button(
        size: N42ButtonSize.large,
        text: _isPaymentRequestMode
            ? (S.of(context)?.commonPayment ?? 'Payment')
            : (S.of(context)?.transferConfirmTransfer ?? 'Confirm Transfer'),
        isLoading: _isSubmitting,
        onPressed: _submitTransfer,
      ),
    );
  }
}
