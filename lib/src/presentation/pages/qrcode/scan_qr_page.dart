import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import 'dart:async';
import 'dart:math' as math;

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/social_scan_payload_parser.dart';
import '../../../core/utils/payment_request_uri.dart';
import '../../../core/utils/payment_asset_match.dart';
import '../../../integration/wallet_bridge.dart';
import '../../blocs/contact/contact_bloc.dart';
import '../../blocs/contact/contact_event.dart';
import '../../helpers/mini_app_launcher_helper.dart';
import '../contact/contact_detail_page.dart';
import 'my_qrcode_page.dart';
import '../../../core/utils/debug_log.dart';
import '../../widgets/common/common_widgets.dart';

/// Scan QR page
class ScanQRPage extends StatefulWidget {
  final bool returnRawValue;
  const ScanQRPage({super.key, this.returnRawValue = false});

  @override
  State<ScanQRPage> createState() => _ScanQRPageState();
}

class _ScanQRPageState extends State<ScanQRPage> with WidgetsBindingObserver {
  MobileScannerController? _scannerController;
  final TextEditingController _inputController = TextEditingController();
  bool _isProcessing = false;
  bool _isPickingImage = false;
  bool _showManualInput = false;
  bool _hasPermission = false;
  bool _isCheckingPermission = true;
  final _torchOn = ValueNotifier<bool>(false);
  bool _permanentlyDenied = false;
  String? _permissionError;
  String? _scanError;
  bool _permissionCheckInFlight = false;
  Timer? _resumeTimer;
  Future<void> _cameraLifecycle = Future<void>.value();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkCameraPermission();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumeTimer?.cancel();
    if (state == AppLifecycleState.resumed) {
      // A permission dialog also resumes the app. Never request permission
      // again in response to that event, or replace the screen with a spinner.
      _resumeTimer = Timer(const Duration(milliseconds: 300), () {
        if (mounted) _checkCameraPermission(requestIfDenied: false);
      });
    } else {
      unawaited(_setCameraRunning(false));
    }
  }

  Future<void> _setCameraRunning(bool running) {
    _cameraLifecycle = _cameraLifecycle.then((_) async {
      final controller = _scannerController;
      if (!mounted || controller == null || !controller.value.isInitialized) {
        return;
      }
      try {
        if (running) {
          if (!_hasPermission ||
              _isProcessing ||
              _isPickingImage ||
              WidgetsBinding.instance.lifecycleState !=
                  AppLifecycleState.resumed ||
              ModalRoute.of(context)?.isCurrent == false) {
            return;
          }
          await controller.start();
        } else {
          await controller.stop();
        }
      } catch (e) {
        debugLog('Camera lifecycle update failed: $e');
      }
    });
    return _cameraLifecycle;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _resumeTimer?.cancel();
    _scannerController?.removeListener(_syncTorch);
    _scannerController?.dispose();
    _torchOn.dispose();
    _inputController.dispose();
    super.dispose();
  }

  /// The camera owns the torch: it goes off whenever the preview stops, so
  /// the icon follows the controller instead of counting taps.
  void _syncTorch() =>
      _torchOn.value = _scannerController?.value.torchState == TorchState.on;

  Future<void> _checkCameraPermission({bool requestIfDenied = true}) async {
    if (!mounted || _permissionCheckInFlight) return;
    _permissionCheckInFlight = true;
    if (requestIfDenied) {
      setState(() {
        _isCheckingPermission = true;
        _permissionError = null;
      });
    }

    try {
      var status = await Permission.camera.status;
      if (!mounted) return;
      if (status.isDenied && requestIfDenied) {
        status = await Permission.camera.request();
        if (!mounted) return;
      }

      final granted = status.isGranted || status.isLimited;
      if (granted) {
        // MobileScanner retains its original controller for its entire life.
        // Replacing it on resume leaves the preview attached to a disposed one.
        _scannerController ??= MobileScannerController(
          detectionSpeed: DetectionSpeed.normal,
          facing: CameraFacing.back,
          torchEnabled: false,
        )..addListener(_syncTorch);
      } else {
        await _setCameraRunning(false);
        if (!mounted) return;
      }
      setState(() {
        _hasPermission = granted;
        _permanentlyDenied = status.isPermanentlyDenied;
        _isCheckingPermission = false;
        _permissionError = granted
            ? null
            : status.isPermanentlyDenied
            ? (S.of(context)?.qrcodeCameraPermissionDenied ??
                  'Camera permission was permanently denied. Please enable it in system settings.')
            : status.isRestricted
            ? (S.of(context)?.qrcodeCameraPermissionRestricted ??
                  'Camera access is restricted on this device.')
            : (S.of(context)?.qrcodeCameraPermissionRequired ??
                  'Camera permission is required to scan QR code');
      });
      if (granted) await _setCameraRunning(true);
    } catch (e) {
      if (!mounted) return;
      debugLog('Camera permission check error: $e');
      setState(() {
        _isCheckingPermission = false;
        _permissionError =
            S.of(context)?.qrcodePermissionCheckError(e.toString()) ??
            'Error checking permission: $e';
      });
    } finally {
      _permissionCheckInFlight = false;
    }
  }

  void _onDetect(BarcodeCapture capture) {
    if (_isProcessing ||
        _isPickingImage ||
        ModalRoute.of(context)?.isCurrent == false) {
      return;
    }

    final List<Barcode> barcodes = capture.barcodes;
    for (final barcode in barcodes) {
      final String? rawValue = barcode.rawValue;
      if (rawValue != null && rawValue.isNotEmpty) {
        _processQRCode(rawValue);
        break;
      }
    }
  }

  Future<void> _pickQrImage() async {
    if (_isProcessing || _isPickingImage) return;
    setState(() => _isPickingImage = true);
    await _setCameraRunning(false);
    try {
      if (!mounted) return;
      final image = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (!mounted || image == null) return;
      // Image analysis does not require camera permission or a running preview.
      final capture = await MobileScannerPlatform.instance.analyzeImage(
        image.path,
        formats: const [BarcodeFormat.qrCode],
      );
      if (!mounted) return;
      final values = capture?.barcodes
          .map((barcode) => barcode.rawValue)
          .whereType<String>()
          .where((value) => value.trim().isNotEmpty);
      if (values == null || values.isEmpty) {
        _showError(S.of(context)?.qrcodeInvalidQrCode ?? 'Invalid QR code');
        return;
      }
      await _processQRCode(values.first, fromGallery: true);
    } catch (e) {
      if (!mounted) return;
      _showError(
        S.of(context)?.commonSelectImageFailed(e.toString()) ??
            'Failed to select image: $e',
      );
    } finally {
      if (mounted) {
        setState(() => _isPickingImage = false);
        await _setCameraRunning(true);
      }
    }
  }

  Future<void> _processQRCode(String data, {bool fromGallery = false}) async {
    if (_isProcessing || (_isPickingImage && !fromGallery)) return;
    var completedWithExit = false;
    setState(() {
      _isProcessing = true;
      _scanError = null;
    });

    await _setCameraRunning(false);

    try {
      if (!mounted) return;
      if (widget.returnRawValue) {
        completedWithExit = true;
        Navigator.of(context).pop(data.trim());
        return;
      }
      // 收款二维码（商户收款码）：识别后展示金额确认并发起付款
      final payment =
          PaymentRequestUri.tryParseExact(data) ??
          PaymentRequestUri.tryParse(data);
      if (payment != null) {
        completedWithExit = await _handlePaymentUri(payment);
        return;
      }

      final payload = parseSocialScanPayload(data);
      if (payload == null) {
        _showError(S.of(context)?.qrcodeInvalidQrCode ?? 'Invalid QR code');
        return;
      }

      switch (payload.type) {
        case SocialScanPayloadType.matrixUser:
          completedWithExit = _openContactPreview(payload.userId!);
          break;
        case SocialScanPayloadType.miniApp:
          await MiniAppLauncherHelper.openApp<void>(
            context,
            app: payload.miniApp!,
            roomId: '',
            initialUrl: payload.miniAppLaunchUrl ?? payload.miniApp!.url,
          );
          break;
      }
    } catch (e) {
      if (!mounted) return;
      _showError(
        S.of(context)?.qrcodeProcessFailed(e.toString()) ??
            'Failed to process QR code: $e',
      );
    } finally {
      if (mounted && !completedWithExit) {
        setState(() => _isProcessing = false);
        await _setCameraRunning(true);
      }
    }
  }

  /// 处理扫到的收款二维码：确认金额后通过钱包桥发起付款。
  /// 返回 true 表示已离开扫码页（无需重启扫描）。
  Future<bool> _handlePaymentUri(PaymentRequestData payment) async {
    final bridge = getIt<IWalletBridge>();
    final assets = await bridge.getSupportedTokens();
    if (!mounted) return false;
    final resolution = resolvePaymentAsset(payment, assets);
    final exact = payment.hasExactIdentity;
    if (exact && resolution.status != PaymentAssetResolutionStatus.matched ||
        !exact &&
            (resolution.status == PaymentAssetResolutionStatus.invalid ||
                resolution.status ==
                    PaymentAssetResolutionStatus.unavailable)) {
      _showError(
        S.of(context)?.transferAssetUnavailable ??
            'Payment asset is unavailable',
      );
      return false;
    }
    final candidates = exact
        ? <TokenInfo>[resolution.asset!]
        : resolution.candidates;
    if (exact &&
            createExactPaymentRequestForAsset(
                  candidates.single,
                  amount: payment.amount,
                ) ==
                null ||
        _hasDuplicateCandidates(candidates)) {
      _showError(
        S.of(context)?.transferAssetUnavailable ??
            'Payment asset is unavailable',
      );
      return false;
    }
    TokenInfo? selected = exact ? resolution.asset : null;
    final amountController = TextEditingController(
      text: payment.hasAmount ? payment.amount.trim() : '',
    );
    String? amountToPay;

    amountToPay = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: context.surfaceColor,
      builder: (ctx) {
        String? amountError;
        return DialogControllerScope(
          controllers: [amountController],
          child: StatefulBuilder(
            builder: (ctx, setSheetState) {
              final amountLine = payment.hasAmount
                  ? '${payment.amount} ${selected?.symbol ?? payment.token}'
                        .trim()
                  : (S.of(ctx)?.transferReceive ?? 'Payment request');
              return SafeArea(
                child: Padding(
                  padding: EdgeInsets.only(
                    left: 20,
                    top: 20,
                    right: 20,
                    bottom: 20 + MediaQuery.viewInsetsOf(ctx).bottom,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          amountLine,
                          style: AppTextStyles.headlineLarge.copyWith(
                            color: ctx.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          payment.receiverAddress,
                          style: AppTextStyles.bodySmall.copyWith(
                            fontFamily: 'monospace',
                            color: ctx.textSupporting,
                          ),
                        ),
                        if (payment.memo != null &&
                            payment.memo!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(payment.memo!),
                        ],
                        if (exact)
                          Text(
                            _assetLabel(selected!),
                            key: const ValueKey('scan_selected_asset'),
                          )
                        else ...[
                          const SizedBox(height: 12),
                          DropdownButtonFormField<TokenInfo>(
                            key: const ValueKey('scan_asset_selector'),
                            isExpanded: true,
                            initialValue: selected,
                            hint: Text(
                              S.of(ctx)?.transferPleaseSelectToken ??
                                  'Please select a token',
                            ),
                            items: candidates
                                .map(
                                  (asset) => DropdownMenuItem(
                                    value: asset,
                                    child: _assetChoice(asset),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) =>
                                setSheetState(() => selected = value),
                          ),
                          if (selected != null)
                            Text(_assetLabel(selected!), softWrap: true),
                        ],
                        if (!payment.hasAmount) ...[
                          const SizedBox(height: 16),
                          TextField(
                            controller: amountController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: S.of(ctx)?.transferAmount ?? 'Amount',
                              suffixText: selected?.symbol,
                              errorText: amountError,
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => Navigator.pop(ctx),
                                child: Text(
                                  S.of(ctx)?.commonCancel ?? 'Cancel',
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primaryFillOf(ctx),
                                ),
                                onPressed: () {
                                  final amount = payment.hasAmount
                                      ? payment.amount.trim()
                                      : amountController.text.trim();
                                  if (selected == null ||
                                      !isValidPaymentAmountForDecimals(
                                        amount,
                                        selected!.decimals,
                                      )) {
                                    setSheetState(() {
                                      amountError = selected == null
                                          ? (S
                                                    .of(ctx)
                                                    ?.transferPleaseSelectToken ??
                                                'Please select a token')
                                          : (S
                                                    .of(ctx)
                                                    ?.transferPleaseEnterValidAmount ??
                                                'Please enter a valid amount');
                                    });
                                    return;
                                  }
                                  Navigator.pop(ctx, amount);
                                },
                                child: Text(S.of(ctx)?.commonConfirm ?? 'Pay'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );

    if (!mounted || amountToPay == null || selected == null) return false;

    try {
      final original = selected!;
      final refreshed = await bridge.getSupportedTokens();
      if (!mounted) return false;
      final hasExactAsset =
          createExactPaymentRequestForAsset(original, amount: amountToPay) !=
          null;
      TokenInfo? asset;
      if (hasExactAsset) {
        final lookup = exact
            ? PaymentRequestData(
                receiverAddress: payment.receiverAddress,
                amount: amountToPay,
                chain: payment.chain,
                network: payment.network,
                assetType: payment.assetType,
                assetId: payment.assetId,
              )
            : PaymentRequestData(
                receiverAddress: payment.receiverAddress,
                amount: amountToPay,
                chain: original.chain,
                network: original.network,
                assetType: original.assetType,
                assetId: original.assetId,
              );
        final current = resolvePaymentAsset(lookup, refreshed);
        final match = current.asset;
        if (current.status == PaymentAssetResolutionStatus.matched &&
            match != null &&
            match.symbol == original.symbol &&
            match.receiverAddress == original.receiverAddress &&
            match.decimals == original.decimals &&
            createExactPaymentRequestForAsset(match, amount: amountToPay) !=
                null) {
          asset = match;
        }
      } else if (!exact && payment.chain == null && !_hasIdentity(original)) {
        final matches = refreshed
            .where(
              (item) =>
                  item.symbol.toLowerCase() == original.symbol.toLowerCase(),
            )
            .toList();
        if (matches.length == 1 &&
            !_hasIdentity(matches.single) &&
            matches.single.name == original.name &&
            matches.single.decimals == original.decimals &&
            matches.single.receiverAddress == original.receiverAddress &&
            isValidPaymentAmountForDecimals(
              amountToPay,
              matches.single.decimals,
            )) {
          asset = matches.single;
        }
      }
      if (asset == null) {
        _showError(
          S.of(context)?.transferAssetUnavailable ??
              'Payment asset is unavailable',
        );
        return false;
      }
      final result = hasExactAsset
          ? await requestWalletTransferExact(
              bridge,
              toAddress: payment.receiverAddress,
              amount: amountToPay,
              token: asset.symbol,
              memo: payment.memo,
              chain: asset.chain!,
              network: asset.network!,
              assetType: asset.assetType!,
              assetId: asset.assetId,
            )
          : await bridge.requestTransfer(
              toAddress: payment.receiverAddress,
              amount: amountToPay,
              token: asset.symbol,
              memo: payment.memo,
            );
      if (!mounted) return true;
      if (result.success) {
        Navigator.of(context).pop();
        return true;
      }
      _showError(
        result.errorMessage ??
            S.of(context)?.blocPaymentFailed ??
            'Payment failed',
      );
    } catch (e) {
      if (!mounted) return false;
      _showError('${S.of(context)?.blocPaymentFailed ?? 'Payment failed'}: $e');
    }
    return false;
  }

  static String _assetLabel(TokenInfo asset) {
    final identity = [
      asset.chain,
      asset.network,
      asset.assetType,
    ].whereType<String>().join(' / ');
    final id = asset.assetId;
    final suffix = id == null ? '' : ' · $id';
    return identity.isEmpty
        ? '${asset.symbol} · ${asset.name}'
        : '${asset.symbol} · ${asset.name} · $identity$suffix';
  }

  static Widget _assetChoice(TokenInfo asset) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Text(_assetLabel(asset), maxLines: 1),
  );

  static bool _hasIdentity(TokenInfo asset) =>
      asset.chain != null ||
      asset.network != null ||
      asset.assetType != null ||
      asset.assetId != null;

  static bool _hasDuplicateCandidates(List<TokenInfo> candidates) {
    for (var i = 0; i < candidates.length; i++) {
      for (var j = i + 1; j < candidates.length; j++) {
        final left = candidates[i];
        final right = candidates[j];
        if (left.symbol.toLowerCase() != right.symbol.toLowerCase() ||
            left.chain != right.chain ||
            left.network != right.network ||
            left.assetType != right.assetType) {
          continue;
        }
        if (left.assetId == null && right.assetId == null ||
            samePaymentAssetId(left.assetId, right.assetId)) {
          return true;
        }
      }
    }
    return false;
  }

  /// Opens the same identity/relationship preview as the search flow, so the
  /// user explicitly decides whether to send a friend request. Scanning a
  /// code must never send the request on its own.
  bool _openContactPreview(String userId) {
    if (!mounted) return false;
    final bloc = context.read<ContactBloc?>();
    // Replace the scanner so callers receive no result and take no action.
    unawaited(
      Navigator.of(context).pushReplacement<void, Object?>(
        MaterialPageRoute<void>(
          builder: (_) {
            final page = ContactDetailPage(userId: userId, displayName: userId);
            if (bloc != null) {
              return BlocProvider.value(value: bloc, child: page);
            }
            if (getIt.isRegistered<ContactBloc>()) {
              return BlocProvider(
                create: (_) => getIt<ContactBloc>()..add(const LoadContacts()),
                child: page,
              );
            }
            return page;
          },
        ),
      ),
    );
    return true;
  }

  void _showError(String message) {
    if (mounted) {
      setState(() => _scanError = message);
    }
  }

  Future<void> _showMyQRCode() async {
    // The scanner stays mounted under the next page: without this it would
    // keep the camera on and react to codes the user cannot see.
    unawaited(_setCameraRunning(false));
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const MyQRCodePage()));
    if (mounted) await _setCameraRunning(true);
  }

  void _toggleManualInput() {
    setState(() {
      _showManualInput = !_showManualInput;
    });
  }

  void _submitManualInput() {
    final input = _inputController.text.trim();
    if (input.isNotEmpty) {
      _processQRCode(input);
    }
  }

  Future<void> _openSettings() async {
    await openAppSettings();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _scannerController;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        scrolledUnderElevation: 0,
        backgroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          S.of(context)?.qrcodeScanQrCode ?? 'Scan QR Code',
          style: AppTextStyles.headlineSmall.copyWith(color: Colors.white),
        ),
        centerTitle: true,
        actions: [
          TextButton(
            key: const ValueKey('scan_gallery_button'),
            onPressed: _isCheckingPermission || _isProcessing || _isPickingImage
                ? null
                : _pickQrImage,
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              disabledForegroundColor: Colors.white38,
            ),
            child: Text(S.of(context)?.qrcodeAlbum ?? 'Album'),
          ),
          if (_hasPermission && controller != null)
            ValueListenableBuilder<bool>(
              valueListenable: _torchOn,
              builder: (context, torchOn, _) {
                return IconButton(
                  icon: Icon(
                    torchOn ? Icons.flash_on : Icons.flash_off,
                    color: Colors.white,
                  ),
                  isSelected: torchOn,
                  tooltip: torchOn
                      ? S.of(context)?.a11yFlashlightOff ??
                            'Turn off flashlight'
                      : S.of(context)?.a11yFlashlightOn ?? 'Turn on flashlight',
                  onPressed: _isProcessing || _isPickingImage
                      ? null
                      : controller.toggleTorch,
                );
              },
            ),
        ],
      ),
      body: Column(
        children: [
          if (_scanError != null)
            Semantics(
              liveRegion: true,
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.spacing,
                  vertical: AppDimensions.spacingS,
                ),
                padding: const EdgeInsets.all(AppDimensions.spacingM),
                decoration: _panelDecoration,
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: Colors.white),
                    const SizedBox(width: AppDimensions.spacingM),
                    Expanded(
                      child: Text(
                        _scanError!,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  /// Translucent panel for controls on the always black camera screen.
  static final _panelDecoration = BoxDecoration(
    color: Colors.white.withValues(alpha: 0.12),
    borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
  );

  Widget _buildBody() {
    if (_isCheckingPermission) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: Colors.white),
            const SizedBox(height: AppDimensions.spacing),
            Text(
              S.of(context)?.qrcodeCheckingCameraPermission ??
                  'Checking camera permission...',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(color: Colors.white70),
            ),
          ],
        ),
      );
    }

    if (!_hasPermission) return _buildPermissionDenied();

    return LayoutBuilder(
      builder: (context, constraints) {
        // Same frame rule as the wallet scanner.
        final side = math.min(
          constraints.maxWidth * 0.8,
          constraints.maxHeight * 0.55,
        );
        final scanRect = Rect.fromLTWH(
          (constraints.maxWidth - side) / 2,
          constraints.maxHeight * 0.08,
          side,
          side,
        );
        return Stack(
          fit: StackFit.expand,
          children: [
            MobileScanner(
              controller: _scannerController,
              onDetect: _onDetect,
              errorBuilder: _buildCameraError,
            ),
            IgnorePointer(
              child: CustomPaint(
                painter: _ScanOverlayPainter(
                  scanRect: scanRect,
                  accent: AppColors.primaryOf(context),
                ),
              ),
            ),
            Positioned(
              top: scanRect.bottom + AppDimensions.spacing,
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.spacing,
                  ),
                  child: Column(
                    children: [
                      Text(
                        S.of(context)?.qrcodePlaceQrCodeInFrame ??
                            'Place QR code within the frame to scan',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppDimensions.spacingXL),
                      _buildControls(),
                    ],
                  ),
                ),
              ),
            ),
            if (_isProcessing || _isPickingImage)
              const ColoredBox(
                color: AppColors.overlay,
                child: Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildCameraError(BuildContext context, MobileScannerException error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.spacingXL),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.white, size: 48),
            const SizedBox(height: AppDimensions.spacing),
            Text(
              S.of(context)?.qrcodeCameraStartFailed ??
                  'Camera failed to start',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(color: Colors.white),
            ),
            const SizedBox(height: AppDimensions.spacingS),
            Text(
              error.errorDetails?.message ??
                  (S.of(context)?.qrcodeUnknownError ?? 'Unknown error'),
              style: AppTextStyles.bodySmall.copyWith(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPermissionDenied() {
    final s = S.of(context);
    final retry = s?.qrcodeRetryPermission ?? 'Retry';
    final settings = s?.qrcodeOpenSettings ?? 'Open Settings';
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.spacing),
        child: Column(
          children: [
            const Icon(
              Icons.camera_alt_outlined,
              color: Colors.white70,
              size: 64,
            ),
            const SizedBox(height: AppDimensions.spacingXL),
            Text(
              s?.qrcodeNeedCameraPermission ?? 'Camera Permission Required',
              textAlign: TextAlign.center,
              style: AppTextStyles.headlineMedium.copyWith(color: Colors.white),
            ),
            const SizedBox(height: AppDimensions.spacingS),
            Text(
              _permissionError ??
                  (s?.qrcodeCameraPermissionRequired ??
                      'Camera permission is required to scan QR code'),
              style: AppTextStyles.bodyMedium.copyWith(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppDimensions.spacingXL),
            // Asking again does nothing after a permanent denial, so the
            // settings become the main way out.
            N42Button.primary(
              text: _permanentlyDenied ? settings : retry,
              onPressed: _permanentlyDenied
                  ? _openSettings
                  : _checkCameraPermission,
            ),
            const SizedBox(height: AppDimensions.spacingS),
            TextButton(
              onPressed: _permanentlyDenied
                  ? _checkCameraPermission
                  : _openSettings,
              style: _quietButtonStyle,
              child: Text(_permanentlyDenied ? retry : settings),
            ),
            const SizedBox(height: AppDimensions.spacingXL),
            _buildControls(),
          ],
        ),
      ),
    );
  }

  static final _quietButtonStyle = TextButton.styleFrom(
    foregroundColor: Colors.white,
    minimumSize: const Size(44, 44),
  );

  /// Ways to go on without the camera: own code and typed ID.
  Widget _buildControls() {
    return Column(
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppDimensions.spacingS,
          children: [
            TextButton.icon(
              onPressed: _showMyQRCode,
              style: _quietButtonStyle,
              icon: const Icon(Icons.qr_code),
              label: Text(S.of(context)?.commonMyQrCode ?? 'My QR Code'),
            ),
            TextButton.icon(
              onPressed: _toggleManualInput,
              style: _quietButtonStyle,
              icon: const Icon(Icons.keyboard_outlined),
              label: Text(
                _showManualInput
                    ? (S.of(context)?.qrcodeCloseManualInput ??
                          'Close Manual Input')
                    : (S.of(context)?.qrcodeManualInputUserId ??
                          'Manual Input User ID'),
              ),
            ),
          ],
        ),
        if (_showManualInput) _buildManualInputSection(),
      ],
    );
  }

  Widget _buildManualInputSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppDimensions.spacing),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _inputController,
              style: AppTextStyles.bodyMedium.copyWith(color: Colors.white),
              cursorColor: Colors.white,
              decoration: InputDecoration(
                hintText:
                    S.of(context)?.commonMatrixIdHint ?? '@username:server.com',
                hintStyle: AppTextStyles.bodyMedium.copyWith(
                  color: Colors.white70,
                ),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(
                    AppDimensions.buttonRadius,
                  ),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.spacing,
                  vertical: AppDimensions.spacingM,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppDimensions.spacingM),
          TextButton(
            onPressed: _isProcessing || _isPickingImage
                ? null
                : _submitManualInput,
            style: _quietButtonStyle,
            child: Text(S.of(context)?.commonAdd ?? 'Add'),
          ),
        ],
      ),
    );
  }
}

/// Dims everything outside the frame and marks its corners.
class _ScanOverlayPainter extends CustomPainter {
  _ScanOverlayPainter({required this.scanRect, required this.accent});

  final Rect scanRect;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = RRect.fromRectAndRadius(
      scanRect,
      const Radius.circular(AppDimensions.cardRadius),
    );
    canvas.drawPath(
      Path()
        ..addRect(Offset.zero & size)
        ..addRRect(frame)
        ..fillType = PathFillType.evenOdd,
      Paint()..color = AppColors.overlay,
    );

    // The rounded frame, visible only near its corners.
    const reach = AppDimensions.spacingXL;
    canvas
      ..save()
      ..clipPath(
        Path()
          ..addRect(scanRect.inflate(2))
          ..addRect(
            Rect.fromLTRB(
              scanRect.left + reach,
              scanRect.top - 2,
              scanRect.right - reach,
              scanRect.bottom + 2,
            ),
          )
          ..addRect(
            Rect.fromLTRB(
              scanRect.left - 2,
              scanRect.top + reach,
              scanRect.left + reach,
              scanRect.bottom - reach,
            ),
          )
          ..addRect(
            Rect.fromLTRB(
              scanRect.right - reach,
              scanRect.top + reach,
              scanRect.right + 2,
              scanRect.bottom - reach,
            ),
          )
          ..fillType = PathFillType.evenOdd,
      )
      ..drawRRect(
        frame,
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_ScanOverlayPainter oldDelegate) =>
      oldDelegate.scanRect != scanRect || oldDelegate.accent != accent;
}
