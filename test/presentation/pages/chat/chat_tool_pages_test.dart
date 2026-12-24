import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/domain/entities/conversation_entity.dart';
import 'package:n42_chat/src/domain/entities/message_entity.dart';
import 'package:n42_chat/src/domain/repositories/chat_catch_up_repository.dart';
import 'package:n42_chat/src/domain/repositories/conversation_repository.dart';
import 'package:n42_chat/src/domain/repositories/message_repository.dart';
import 'package:n42_chat/src/presentation/pages/chat/chat_lock_page.dart';
import 'package:n42_chat/src/presentation/pages/chat/history_share_page.dart';
import 'package:n42_chat/src/presentation/pages/chat/thread_detail_page.dart';
import 'package:n42_chat/src/presentation/pages/chat/whiteboard_page.dart';
import 'package:n42_chat/src/presentation/widgets/chat/whiteboard/whiteboard_controller.dart';
import 'package:n42_chat/src/presentation/widgets/common/n42_tap_area.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Messages extends Mock implements IMessageRepository {}

class _CatchUp extends Mock implements IChatCatchUpRepository {}

class _Conversations extends Mock implements IConversationRepository {}

MessageEntity _message(String id, {String sender = 'Sender'}) => MessageEntity(
  id: id,
  roomId: 'room',
  senderId: '@sender:hs',
  senderName: sender,
  content: 'Text $id',
  type: MessageType.text,
  timestamp: DateTime(2026),
);

Widget _app(Widget home, {double scale = 1}) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: S.localizationsDelegates,
  supportedLocales: S.supportedLocales,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: child!,
  ),
  home: home,
);

void main() {
  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('thread: a long sender name does not overflow at 130% text', (
    tester,
  ) async {
    phone(tester);
    await getIt.reset();
    addTearDown(getIt.reset);
    final repo = _Messages();
    getIt.registerSingleton<IMessageRepository>(repo);
    when(() => repo.getThreadMessages(any(), any())).thenAnswer(
      (_) async => [
        _message('root'),
        _message('reply', sender: 'A very long display name that never ends'),
      ],
    );
    when(() => repo.watchThreadMessages(any(), any()))
        .thenAnswer((_) => const Stream.empty());
    await tester.pumpWidget(
      _app(
        const ThreadDetailPage(roomId: 'room', threadRootEventId: 'root'),
        scale: 1.3,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Text reply'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('chat lock: a failed biometric check without a PIN says so', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final messenger = tester.binding.defaultBinaryMessenger;
    const auth = MethodChannel('plugins.flutter.io/local_auth');
    const storage = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    messenger
      ..setMockMethodCallHandler(auth, (call) async {
        return switch (call.method) {
          'authenticate' => false,
          'getAvailableBiometrics' => <String>['fingerprint'],
          _ => true,
        };
      })
      ..setMockMethodCallHandler(storage, (_) async => null);
    addTearDown(() {
      messenger
        ..setMockMethodCallHandler(auth, null)
        ..setMockMethodCallHandler(storage, null);
    });
    await tester.pumpWidget(
      _app(const ChatLockPage(roomId: 'room', chatName: 'Room')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Use biometric'), findsOneWidget);
    expect(find.text('Verification failed'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('history share: builds only the rows on screen', (tester) async {
    phone(tester);
    final repo = _CatchUp(), conversations = _Conversations();
    when(() => repo.pendingHistory('room')).thenAnswer((_) async => []);
    when(() => conversations.getConversations())
        .thenAnswer((_) async => <ConversationEntity>[]);
    await tester.pumpWidget(
      _app(
        HistorySharePage(
          roomId: 'room',
          messages: [for (var i = 0; i < 500; i++) _message('$i')],
          repository: repo,
          conversations: conversations,
        ),
      ),
    );
    await tester.pumpAndSettle();
    // The primary action stays in view however long the list is.
    expect(find.text('Review selected messages').hitTestable(), findsOneWidget);
    expect(find.byType(CheckboxListTile).evaluate().length, lessThan(30));
    expect(tester.takeException(), isNull);
  });

  testWidgets('whiteboard: the first stroke is visible on the board', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(_app(const WhiteboardPage()));
    final board = find.byWidgetPredicate(
      (w) => w is GestureDetector && w.onPanStart != null,
    );
    await tester.drag(board, const Offset(80, 80));
    await tester.pump();
    final paint = find.descendant(
      of: board,
      matching: find.byType(CustomPaint),
    );
    expect(
      paint,
      isNot(paints..path(color: const Color(0xFF181818))),
      reason: 'the board itself is 0xFF181818',
    );
    expect(paint, paints..path());
  });

  testWidgets('whiteboard: drawing does not rebuild the toolbar', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(_app(const WhiteboardPage()));
    final gesture = await tester.startGesture(const Offset(100, 300));
    await gesture.moveBy(const Offset(30, 30));
    await tester.pump();
    await gesture.moveBy(const Offset(5, 5));
    await tester.pump();
    var swatches = 0;
    final before = tester.widgetList(find.byType(N42TapArea)).toList();
    for (var i = 0; i < 40; i++) {
      await gesture.moveBy(const Offset(2, 1));
      await tester.pump(const Duration(milliseconds: 16));
      final now = tester.widgetList(find.byType(N42TapArea)).toList();
      for (var j = 0; j < now.length; j++) {
        if (!identical(now[j], before[j])) swatches++;
        before[j] = now[j];
      }
    }
    await gesture.up();
    debugPrint('swatches rebuilt during a 40-point stroke: $swatches');
    expect(swatches, 0);
  });

  test('whiteboard: undo keeps the strokes of the other people', () {
    final controller = WhiteboardController()
      ..startStroke(Offset.zero)
      ..endLocalStroke();
    final remote = WhiteboardStroke(
      color: Colors.white,
      width: 4,
      points: [Offset.zero],
    );
    controller
      ..addRemoteStroke(remote)
      ..undo();
    expect(controller.strokes, [same(remote)]);
    controller.undo();
    expect(controller.strokes, [same(remote)]);
    controller.dispose();
  });
}
