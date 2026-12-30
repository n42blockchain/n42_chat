import '../../../core/services/chat_quality.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/services/mini_app_security_service.dart';
import '../../../core/utils/secure_uri.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/services/mini_app_bridge_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/di/injection.dart';
import '../../../core/utils/debug_log.dart';
import '../../../domain/entities/account_action_origin.dart';
import '../../../domain/repositories/auth_repository.dart';
import '../../../domain/entities/mini_app_entity.dart';
import '../../../integration/wallet_bridge.dart';
import '../../blocs/chat/chat_bloc.dart';
import '../../blocs/chat/chat_event.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../widgets/common/n42_empty_state.dart';

/// Mini App WebView 容器页面
///
/// 加载指定 [MiniAppEntity] 的 URL，注入 N42 JS Bridge，
/// 允许 Mini App 通过 `window.n42.*` API 与钱包/聊天交互。
class MiniAppPage extends StatefulWidget {
  final MiniAppEntity app;
  final AccountActionOrigin? origin;

  /// 当前聊天室 ID（用于聊天 bridge）
  final String roomId;

  /// 可选的初始深链接 URL。若为空则回退到 app manifest URL。
  final String? initialUrl;

  const MiniAppPage({
    super.key,
    required this.app,
    required this.roomId,
    this.initialUrl,
    this.origin,
  });

  @override
  State<MiniAppPage> createState() => _MiniAppPageState();
}

class _MiniAppPageState extends State<MiniAppPage> with WidgetsBindingObserver {
  WebViewController? _webController;
  MiniAppBridgeService? _bridge;
  late final MiniAppSecurityService _security;
  late final bool _ownsSecurity;
  Timer? _securityTimer;
  StreamSubscription<void>? _sessionChanges;
  bool _expired = false;
  bool get _sessionAllowed =>
      !_expired &&
      (widget.origin?.isCurrent ??
          (widget.app.permissions.isEmpty && widget.initialUrl == null));

  bool _checkSession() {
    if (!mounted) return false;
    if (_sessionAllowed) return true;
    if (!_expired) {
      _bridge?.invalidateDocument();
      _authorizedUri = null;
      _webController = null;
      setState(() {
        _expired = true;
        _isLoading = false;
      });
    }
    return false;
  }

  Uri? _authorizedUri;
  bool _initializing = false;
  bool _isLoading = true;
  void Function(ChatOutcome)? _finishLaunch;
  String? _errorMessage;
  // Only the bar listens: progress must not rebuild the web view.
  final ValueNotifier<int> _loadProgress = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ownsSecurity = !getIt.isRegistered<MiniAppSecurityService>();
    _security = _ownsSecurity
        ? MiniAppSecurityService()
        : getIt<MiniAppSecurityService>();
    if (widget.origin != null && getIt.isRegistered<IAuthRepository>()) {
      final auth = getIt<IAuthRepository>();
      if (auth is IAccountBoundSessionChanges) {
        _sessionChanges = (auth as IAccountBoundSessionChanges)
            .accountSessionChanges
            .listen((_) => _checkSession());
      }
    }
    _securityTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _checkSecurity(),
    );
    unawaited(_initWebView());
  }

  @override
  void dispose() {
    _finishLaunch?.call(ChatOutcome.cancelled);
    WidgetsBinding.instance.removeObserver(this);
    _securityTimer?.cancel();
    _loadProgress.dispose();
    unawaited(_sessionChanges?.cancel());
    _bridge?.invalidateDocument();
    if (_ownsSecurity) _security.dispose();
    // 通知 Mini App 即将销毁
    unawaited(
      _runJavaScriptSafely(
        'if(window.n42&&window.n42.lifecycle.onDestroy)window.n42.lifecycle.onDestroy();',
      ),
    );
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
        unawaited(
          _runJavaScriptSafely(
            'if(window.n42&&window.n42.lifecycle.onPause)window.n42.lifecycle.onPause();',
          ),
        );
      case AppLifecycleState.resumed:
        if (!_checkSession()) return;
        unawaited(_resumeAfterRefresh());
      default:
        break;
    }
  }

  Future<void> _resumeAfterRefresh() async {
    await _security.refresh();
    if (!_checkSession()) return;
    _checkSecurity();
    if (_errorMessage != null ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    unawaited(
      _runJavaScriptSafely(
        'if(window.n42&&window.n42.lifecycle.onResume)window.n42.lifecycle.onResume();',
      ),
    );
  }

  void _checkSecurity() {
    if (!mounted || (widget.origin != null && !_checkSession())) return;
    final reason = _security.blockedReason(widget.app);
    if (reason != null) {
      _bridge?.invalidateDocument();
      setState(() {
        _finishLaunch?.call(ChatOutcome.failed);
        _errorMessage = reason;
        _isLoading = false;
      });
    }
  }

  Future<void> _initWebView() async {
    _finishLaunch?.call(ChatOutcome.cancelled);
    final finish = _finishLaunch = ChatQuality.start(ChatMetric.miniApp);
    if (_initializing) return;
    _initializing = true;
    try {
      if (!widget.app.isAvailable) {
        setState(() {
          _isLoading = false;
          _finishLaunch?.call(ChatOutcome.failed);
          _errorMessage = 'This Mini App is coming soon.';
        });
        return;
      }
      var initialUri = _resolveInitialUri();
      if (initialUri == null) {
        setState(() {
          _isLoading = false;
          _finishLaunch?.call(ChatOutcome.failed);
          _errorMessage = 'Invalid mini app URL';
        });
        return;
      }

      // Do not consume a single-use launch on behalf of an expired session.
      if ((widget.origin != null ||
              initialUri.queryParameters.containsKey('n42_launch')) &&
          !_checkSession()) {
        return;
      }
      initialUri =
          _authorizedUri ??
          await _security.authorizeLaunch(widget.app, widget.initialUrl);
      await _security.refresh();
      final reason = _security.blockedReason(widget.app);
      if (reason != null) throw MiniAppSecurityException(reason);
      if (!mounted || !_checkSession()) return;
      _authorizedUri = initialUri;
      _bridge?.invalidateDocument();
      _bridge = MiniAppBridgeService(
        walletBridge: getIt<IWalletBridge>(),
        roomId: widget.roomId,
        app: widget.app,
        isSessionAllowed: () =>
            mounted &&
            _sessionAllowed &&
            _errorMessage == null &&
            _security.blockedReason(widget.app) == null,
        onSendMessage: _onBridgeSendMessage,
        onClose: () {
          if (mounted && Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
        },
      );

      final controller = WebViewController();
      controller
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(Colors.white)
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageStarted: (_) {
              _bridge?.invalidateDocument();
              if (!mounted) return;
              setState(() {
                _isLoading = true;
                _errorMessage = null;
              });
            },
            onPageFinished: (_) async {
              final currentUrl = await controller.currentUrl();
              if (!_checkSession() || !identical(controller, _webController)) {
                return;
              }
              if (_security.blockedReason(widget.app) != null ||
                  !isTrustedMiniAppNavigationUrl(
                    appUrl: widget.app.url,
                    candidateUrl: currentUrl,
                  )) {
                debugLog('MiniAppPage: blocked bridge injection');
                if (!mounted) return;
                setState(() {
                  _isLoading = false;
                  _finishLaunch?.call(ChatOutcome.failed);
                  _errorMessage = 'Blocked untrusted mini app origin';
                });
                return;
              }

              await _runJavaScriptSafely(_bridge!.initScript);
              if (mounted && _errorMessage == null) finish(ChatOutcome.success);
              if (mounted) {
                setState(() => _isLoading = false);
              }
            },
            onProgress: (progress) {
              if (!mounted) return;
              _loadProgress.value = progress;
            },
            onWebResourceError: (error) {
              // A missing image or script must not replace the whole app.
              if (error.isForMainFrame == false) return;
              if (mounted) {
                setState(() {
                  _isLoading = false;
                  _finishLaunch?.call(ChatOutcome.failed);
                  _errorMessage = error.description;
                });
              }
            },
            onNavigationRequest: (request) {
              if (_sessionAllowed &&
                  _security.blockedReason(widget.app) == null &&
                  isTrustedMiniAppNavigationUrl(
                    appUrl: widget.app.url,
                    candidateUrl: request.url,
                  )) {
                return NavigationDecision.navigate;
              }

              debugLog('MiniAppPage: blocked untrusted navigation');
              return NavigationDecision.prevent;
            },
          ),
        );
      _webController = controller;

      // 注册 JS Channel（必须在 loadRequest 之前）
      _bridge!.registerChannels(controller, context);

      // 加载 Mini App URL
      await _loadInitialUrl(initialUri);
    } catch (error) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _finishLaunch?.call(ChatOutcome.failed);
          _errorMessage = error is MiniAppSecurityException
              ? error.message
              : 'Unable to verify Mini App security. Please try again.';
        });
      }
    } finally {
      _initializing = false;
    }
  }

  Uri? _resolveInitialUri() {
    final launchUrl = widget.initialUrl ?? widget.app.url;
    final initialUri = normalizeTrustedMiniAppUri(launchUrl);
    if (initialUri == null) {
      return null;
    }
    if (!isTrustedMiniAppNavigationUrl(
      appUrl: widget.app.url,
      candidateUrl: initialUri.toString(),
    )) {
      return null;
    }
    return initialUri;
  }

  void _onBridgeSendMessage(String text) {
    // 通过 ChatBloc 发送消息到当前聊天室
    try {
      context.read<ChatBloc>().add(SendTextMessage(text));
    } catch (_) {
      // ChatBloc 可能不在 context 中（独立打开时）
    }
  }

  Future<void> _runJavaScriptSafely(String script) async {
    final controller = _webController;
    if (controller == null) return;
    try {
      await controller.runJavaScript(script);
    } catch (_) {
      // 页面销毁或 WebView 尚未就绪时，生命周期通知允许静默失败。
    }
  }

  Future<void> _loadInitialUrl(Uri initialUri) async {
    final controller = _webController;
    if (controller == null) return;

    try {
      await controller.loadRequest(initialUri);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _finishLaunch?.call(ChatOutcome.failed);
        _errorMessage = 'Failed to load mini app';
      });
    }
  }

  void _retryLoad() {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    _loadProgress.value = 0;

    unawaited(_initWebView());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: AppBar(
        backgroundColor: context.navBarColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          tooltip: l10n?.commonClose ?? 'Close',
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            // 应用图标
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: AppColors.primaryOf(context).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(
                Icons.apps,
                size: 16,
                color: AppColors.primaryOf(context),
              ),
            ),
            const SizedBox(width: AppDimensions.spacingS),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.app.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.headlineSmall.copyWith(
                      color: context.textPrimary,
                    ),
                  ),
                  Text(
                    widget.app.developer ?? 'N42',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: context.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (!_expired)
            IconButton(
              tooltip: l10n?.a11yRefresh ?? 'Refresh',
              icon: Icon(
                Icons.refresh,
                size: 20,
                color: AppColors.primaryOf(context),
              ),
              onPressed: _retryLoad,
            ),
        ],
        bottom: _isLoading
            ? PreferredSize(
                preferredSize: const Size.fromHeight(2),
                child: ValueListenableBuilder(
                  valueListenable: _loadProgress,
                  builder: (context, progress, _) => LinearProgressIndicator(
                    value: progress / 100,
                    backgroundColor: Colors.transparent,
                    color: AppColors.primaryOf(context),
                  ),
                ),
              )
            : null,
      ),
      body: _buildBody(l10n),
    );
  }

  Widget _buildBody(S? l10n) {
    if (_expired) {
      return N42EmptyState(
        icon: Icons.lock_outline,
        iconSize: 56,
        title:
            l10n?.blocAuthSessionExpired ??
            'Session expired, please login again',
      );
    }
    if (_errorMessage != null) {
      return _buildError(l10n);
    }

    final controller = _webController;
    if (controller == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return Stack(
      children: [
        WebViewWidget(controller: controller),
        if (_isLoading) const Center(child: CircularProgressIndicator()),
      ],
    );
  }

  Widget _buildError(S? l10n) {
    return Column(
      children: [
        Expanded(
          child: N42EmptyState.error(
            title: l10n?.commonLoadFailed ?? 'Failed to load',
            description: _errorMessage,
            buttonText: l10n?.commonRetry ?? 'Retry',
            onButtonPressed: _retryLoad,
          ),
        ),
        if (parseSecureUri(_security.config.upgradeUrl) != null)
          SafeArea(
            child: TextButton(
              onPressed: () => launchUrl(
                Uri.parse(_security.config.upgradeUrl!),
                mode: LaunchMode.externalApplication,
              ),
              child: Text(l10n?.ui3MiniAppUpdateN42 ?? 'Update N42'),
            ),
          ),
      ],
    );
  }
}
