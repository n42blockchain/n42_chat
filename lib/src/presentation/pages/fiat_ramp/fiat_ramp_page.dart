import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/services/fiat_ramp_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/me_style_widgets.dart';
import '../../widgets/common/n42_empty_state.dart';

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
    setState(() => _loading = true);
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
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
                  child: meGroupCard(
                    context,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(AppDimensions.spacingS),
                        child: Center(
                          child: SegmentedButton<bool>(
                            style: ButtonStyle(
                              backgroundColor: WidgetStateProperty.resolveWith(
                                (states) =>
                                    states.contains(WidgetState.selected)
                                    ? AppColors.primaryFillOf(context)
                                    : null,
                              ),
                            ),
                            segments: [
                              ButtonSegment(
                                value: true,
                                label: Text(s?.ui3FiatRampBuy ?? 'Buy'),
                              ),
                              ButtonSegment(
                                value: false,
                                label: Text(s?.ui3FiatRampSell ?? 'Sell'),
                              ),
                            ],
                            selected: {_isBuy},
                            onSelectionChanged: (selection) {
                              setState(() => _isBuy = selection.first);
                              _loadUrl();
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Stack(
                    children: [
                      if (_controller != null)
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
          description:
              'Host app needs to provide a MoonPay/Transak publishable key '
              'via N42ChatConfig.fiatRampApiKey.',
          buttonText: S.of(context)?.a11yBack ?? 'Back',
          onButtonPressed: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }
}
