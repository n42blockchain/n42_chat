// ignore_for_file: depend_on_referenced_packages
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/domain/entities/mini_app_entity.dart';
import 'package:n42_chat/src/integration/wallet_bridge.dart';
import 'package:n42_chat/src/presentation/pages/game/block_drop/block_drop_board.dart';
import 'package:n42_chat/src/presentation/pages/game/block_drop/block_drop_logic.dart';
import 'package:n42_chat/src/presentation/pages/game/block_drop/block_drop_page.dart';
import 'package:n42_chat/src/presentation/pages/game/match3/match3_board.dart';
import 'package:n42_chat/src/presentation/pages/game/match3/match3_logic.dart';
import 'package:n42_chat/src/presentation/pages/game/match3/match3_page.dart';
import 'package:n42_chat/src/presentation/pages/game/minesweeper/minesweeper_board.dart';
import 'package:n42_chat/src/presentation/pages/game/minesweeper/minesweeper_page.dart';
import 'package:n42_chat/src/presentation/pages/game/services/game_score_service.dart';
import 'package:n42_chat/src/presentation/pages/mini_app/mini_app_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

class _Wallet extends Mock implements IWalletBridge {}

class _WebView extends WebViewPlatform {
  late _Delegate delegate;
  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) => _Controller(params);
  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) => delegate = _Delegate(params);
  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) => _View(params);
}

class _View extends PlatformWebViewWidget {
  _View(super.params) : super.implementation();
  @override
  Widget build(BuildContext context) => const Text('web content');
}

class _Controller extends PlatformWebViewController {
  _Controller(super.params) : super.implementation();
  @override
  Future<void> setJavaScriptMode(JavaScriptMode mode) async {}
  @override
  Future<void> setBackgroundColor(Color color) async {}
  @override
  Future<void> setPlatformNavigationDelegate(
    PlatformNavigationDelegate handler,
  ) async {}
  @override
  Future<void> addJavaScriptChannel(JavaScriptChannelParams params) async {}
  @override
  Future<void> loadRequest(LoadRequestParams params) async {}
  @override
  Future<void> runJavaScript(String script) async {}
}

class _Delegate extends PlatformNavigationDelegate {
  _Delegate(super.params) : super.implementation();
  late WebResourceErrorCallback onError;
  late PageEventCallback onStarted;
  @override
  Future<void> setOnWebResourceError(WebResourceErrorCallback callback) async =>
      onError = callback;
  @override
  Future<void> setOnNavigationRequest(NavigationRequestCallback c) async {}
  @override
  Future<void> setOnPageStarted(PageEventCallback c) async => onStarted = c;
  @override
  Future<void> setOnPageFinished(PageEventCallback c) async {}
  @override
  Future<void> setOnProgress(ProgressCallback c) async {}
}

void main() {
  setUp(() async {
    await getIt.reset();
    SharedPreferences.setMockInitialValues({});
    getIt.registerSingleton(GameScoreService());
  });
  tearDown(getIt.reset);

  Future<void> pump(WidgetTester tester, Widget page) => tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: S.localizationsDelegates,
      supportedLocales: S.supportedLocales,
      home: page,
    ),
  );

  Future<void> background(WidgetTester tester) async {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    addTearDown(
      () => tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      ),
    );
  }

  Future<void> foreground(WidgetTester tester) async {
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
  }

  BlockDropLogic blocks(WidgetTester tester) =>
      tester.widget<BlockDropBoard>(find.byType(BlockDropBoard)).logic;
  Match3Logic gems(WidgetTester tester) =>
      tester.widget<Match3Board>(find.byType(Match3Board)).logic;

  testWidgets('blocks fall again after a pause', (tester) async {
    await pump(tester, const BlockDropPage());
    await tester.tap(find.byTooltip('Pause'));
    await tester.pump(const Duration(seconds: 2));
    final row = blocks(tester).currentPiece!.row;
    await tester.tap(find.byTooltip('Play'));
    await tester.pump(const Duration(seconds: 2));
    expect(blocks(tester).currentPiece!.row, greaterThan(row));
  });

  testWidgets('blocks wait while the app is in the background', (tester) async {
    await pump(tester, const BlockDropPage());
    await background(tester);
    final row = blocks(tester).currentPiece!.row;
    await tester.pump(const Duration(seconds: 3));
    expect(blocks(tester).currentPiece!.row, row);
    await foreground(tester);
    expect(find.text('Paused'), findsOneWidget);
  });

  testWidgets('blocks wait while the exit question is open', (tester) async {
    await pump(tester, const BlockDropPage());
    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    final row = blocks(tester).currentPiece!.row;
    await tester.pump(const Duration(seconds: 3));
    expect(blocks(tester).currentPiece!.row, row);
  });

  testWidgets('match 3 keeps its time in the background', (tester) async {
    await pump(tester, const Match3Page());
    await tester.pump(const Duration(seconds: 2));
    final left = gems(tester).timeLeft;
    await background(tester);
    await tester.pump(const Duration(seconds: 5));
    expect(gems(tester).timeLeft, left);
  });

  testWidgets('minesweeper does not count time in the background', (
    tester,
  ) async {
    await pump(tester, const MinesweeperPage());
    final logic = tester
        .widget<MinesweeperBoard>(find.byType(MinesweeperBoard))
        .logic;
    tester
        .widget<MinesweeperBoard>(find.byType(MinesweeperBoard))
        .onLongPress(0, 0);
    tester.widget<MinesweeperBoard>(find.byType(MinesweeperBoard)).onTap(4, 4);
    await tester.pump(const Duration(seconds: 2));
    expect(logic.elapsedSeconds, 2);
    await background(tester);
    await tester.pump(const Duration(seconds: 5));
    expect(logic.elapsedSeconds, 2);
  });

  testWidgets('match 3 ends when tapping leaves no possible move', (
    tester,
  ) async {
    await pump(tester, const Match3Page());
    final logic = gems(tester);
    for (var r = 0; r < Match3Logic.rows; r++) {
      for (var c = 0; c < Match3Logic.cols; c++) {
        logic.board[r][c] = (r * 2 + c) % 6;
      }
    }
    expect(logic.hasValidMoves, isFalse);
    tester.widget<Match3Board>(find.byType(Match3Board)).onTap(0, 0);
    await tester.pump();
    expect(logic.isGameOver, isTrue);
    await tester.pumpAndSettle();
  });

  testWidgets('a failed sub-resource does not replace the mini app', (
    tester,
  ) async {
    final web = _WebView();
    WebViewPlatform.instance = web;
    getIt.registerSingleton<IWalletBridge>(_Wallet());
    final app = BuiltInMiniApps.all.first;
    await pump(
      tester,
      MiniAppPage(
        roomId: '',
        app: MiniAppEntity(
          id: app.id,
          name: app.name,
          description: app.description,
          url: app.url,
          iconUrl: app.iconUrl,
          category: app.category,
        ),
      ),
    );
    await tester.pump();
    web.delegate.onStarted(app.url);
    await tester.pump();
    expect(find.text('web content'), findsOneWidget);
    web.delegate.onError(
      const WebResourceError(
        errorCode: 404,
        description: 'image not found',
        isForMainFrame: false,
      ),
    );
    await tester.pump();
    expect(find.text('web content'), findsOneWidget);
    web.delegate.onError(
      const WebResourceError(
        errorCode: -2,
        description: 'offline',
        isForMainFrame: true,
      ),
    );
    await tester.pump();
    expect(find.text('offline'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
