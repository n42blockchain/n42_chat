// ignore_for_file: depend_on_referenced_packages
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/domain/repositories/auth_repository.dart';
import 'package:n42_chat/src/presentation/blocs/auth/auth_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/auth/auth_event.dart';
import 'package:n42_chat/src/presentation/blocs/auth/auth_state.dart';
import 'package:n42_chat/src/presentation/pages/auth/login_page.dart';
import 'package:n42_chat/src/presentation/pages/auth/oauth_webview_page.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _Delegate extends PlatformNavigationDelegate {
  _Delegate(super.params) : super.implementation();

  late WebResourceErrorCallback onError;

  @override
  Future<void> setOnNavigationRequest(NavigationRequestCallback _) async {}
  @override
  Future<void> setOnUrlChange(UrlChangeCallback _) async {}
  @override
  Future<void> setOnPageStarted(PageEventCallback _) async {}
  @override
  Future<void> setOnPageFinished(PageEventCallback _) async {}
  @override
  Future<void> setOnWebResourceError(WebResourceErrorCallback cb) async =>
      onError = cb;
}

class _Controller extends PlatformWebViewController {
  _Controller(super.params) : super.implementation();

  int loads = 0;

  @override
  Future<void> setJavaScriptMode(JavaScriptMode _) async {}
  @override
  Future<void> setPlatformNavigationDelegate(
    PlatformNavigationDelegate _,
  ) async {}
  @override
  Future<void> loadRequest(LoadRequestParams _) async => loads++;
}

class _WebView extends PlatformWebViewWidget {
  _WebView(super.params) : super.implementation();

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

class _Platform extends WebViewPlatform {
  late _Delegate delegate;
  late _Controller controller;

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) => delegate = _Delegate(params);
  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) => controller = _Controller(params);
  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) => _WebView(params);
}

Widget _app(Widget page) => MaterialApp(
  localizationsDelegates: S.localizationsDelegates,
  supportedLocales: S.supportedLocales,
  home: page,
);

void main() {
  testWidgets('an edited server address no longer shows as verified', (
    tester,
  ) async {
    final bloc = _MockAuthBloc();
    whenListen(
      bloc,
      const Stream<AuthState>.empty(),
      initialState: const AuthState(
        status: AuthStatus.unauthenticated,
        homeserverStatus: HomeserverStatus.valid,
        homeserverInfo: HomeserverInfo(
          serverName: 'hs.test',
          serverVersion: '1.0',
          supportedLoginTypes: ['m.login.password'],
        ),
        lastCheckedHomeserver: 'https://hs.test',
      ),
    );
    await tester.pumpWidget(
      _app(
        BlocProvider<AuthBloc>.value(
          value: bloc,
          child: const LoginPage(
            allowBiometricLogin: false,
            initialHomeserver: 'https://hs.test',
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byIcon(Icons.check_circle), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey<String>('chat_login_server')),
      'https://other.test',
    );
    await tester.pump();
    expect(find.byIcon(Icons.check_circle), findsNothing);
    expect(find.byIcon(Icons.refresh), findsOneWidget);
  });

  testWidgets('a failed authorization page can be retried', (tester) async {
    final platform = _Platform();
    WebViewPlatform.instance = platform;
    await tester.pumpWidget(
      _app(
        const OAuthWebViewPage(
          authorizeUrl: 'https://login.example.org/authorize',
          redirectPrefix: 'https://app.example.org/callback',
          title: 'Example',
        ),
      ),
    );
    const cancelled = WebResourceError(
      errorCode: -999,
      description: 'cancelled',
      isForMainFrame: true,
    );
    platform.delegate.onError(cancelled);
    await tester.pump();
    expect(find.text('Retry'), findsNothing);

    platform.delegate.onError(
      const WebResourceError(
        errorCode: -1009,
        description: 'offline',
        isForMainFrame: true,
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(platform.controller.loads, 2);
    expect(find.text('Retry'), findsNothing);
  });
}
