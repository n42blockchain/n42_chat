import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/services/fiat_ramp_service.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../widgets/common/common_widgets.dart';

/// 法币出入金页（MoonPay/Transak WebView）
///
/// 顶部切换 买入/卖出，下方 WebView 加载对应通道 widget。未配置 key 时显示提示。
class FiatRampPage extends StatefulWidget {
  /// 收款钱包地址（买入时传入，省去用户手填；可空）
  final String? walletAddress;

  const FiatRampPage({super.key, this.walletAddress});

  @override
  State<FiatRampPage> createState() => _FiatRampPageState();
}

class _FiatRampPageState extends State<FiatRampPage> {
  late final FiatRampService? _service = getIt.isRegistered<FiatRampService>()
      ? getIt<FiatRampService>()
      : null;
  WebViewController? _controller;
  bool _isBuy = true;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _loadUrl();
  }

  void _loadUrl() {
    final svc = _service;
    if (svc == null || !svc.isAvailable) return;
    final url = _isBuy
        ? svc.buildBuyUrl(walletAddress: widget.walletAddress)
        : svc.buildSellUrl();
    if (url == null) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    // Late callbacks of the page left by a buy/sell switch are ignored.
    final controller = _controller = WebViewController();
    controller
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (mounted && controller == _controller) {
              setState(() => _loading = false);
            }
          },
          onWebResourceError: (error) {
            if (mounted &&
                controller == _controller &&
                (error.isForMainFrame ?? false)) {
              setState(() {
                _loading = false;
                _failed = true;
              });
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(url));
  }

  @override
  Widget build(BuildContext context) {
    final available = _service?.isAvailable ?? false;
    final s = S.of(context);
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(title: s?.ui3FiatRampTitle ?? 'Buy / Sell crypto'),
      body: !available
          ? _buildNotConfigured()
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimensions.spacing,
                    AppDimensions.spacingM,
                    AppDimensions.spacing,
                    AppDimensions.spacingS,
                  ),
                  child: Row(
                    children: [
                      for (final (isBuy, label) in [
                        (true, s?.ui3FiatRampBuy ?? 'Buy'),
                        (false, s?.ui3FiatRampSell ?? 'Sell'),
                      ])
                        Padding(
                          padding: const EdgeInsetsDirectional.only(
                            end: AppDimensions.spacingS,
                          ),
                          child: ChatFilterChip(
                            label: label,
                            selected: _isBuy == isBuy,
                            onSelected: (_) {
                              if (_isBuy == isBuy) return;
                              setState(() => _isBuy = isBuy);
                              _loadUrl();
                            },
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: Stack(
                    children: [
                      if (_failed)
                        N42EmptyState.error(
                          title: s?.commonLoadFailed ?? 'Failed to load',
                          description: s?.ui3CheckNetworkRetry,
                          buttonText: s?.commonRetry ?? 'Retry',
                          onButtonPressed: _loadUrl,
                        )
                      else if (_controller != null)
                        WebViewWidget(controller: _controller!),
                      if (_loading)
                        const Center(child: CircularProgressIndicator()),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildNotConfigured() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppDimensions.spacingXL,
          AppDimensions.spacingXL,
          AppDimensions.spacingXL,
          96,
        ),
        child: N42EmptyState(
          icon: Icons.account_balance_outlined,
          title:
              S.of(context)?.ui3FiatRampNotConfigured ??
              'Fiat on/off-ramp not configured',
          buttonText: S.of(context)?.a11yBack ?? 'Back',
          onButtonPressed: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }
}
