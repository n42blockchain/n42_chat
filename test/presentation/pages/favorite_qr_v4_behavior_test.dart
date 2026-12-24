import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/domain/entities/message_entity.dart';
import 'package:n42_chat/src/domain/entities/user_entity.dart';
import 'package:n42_chat/src/domain/repositories/auth_repository.dart';
import 'package:n42_chat/src/domain/repositories/message_action_repository.dart';
import 'package:n42_chat/src/presentation/pages/favorite/favorite_list_page.dart';
import 'package:n42_chat/src/presentation/pages/qrcode/my_qrcode_page.dart';

class _Repository extends Mock implements IMessageActionRepository {}

class _Auth extends Mock implements IAuthRepository {}

MessageEntity _favorite(String id, MessageType type, {DateTime? at}) =>
    MessageEntity(
      id: id,
      roomId: '!r',
      senderId: '@alice:hs.test',
      senderName: 'Alice',
      content: 'saved $id',
      type: type,
      timestamp: at ?? DateTime.now(),
    );

void main() {
  late _Repository repository;

  setUp(() async {
    await getIt.reset();
    repository = _Repository();
    getIt.registerSingleton<IMessageActionRepository>(repository);
  });
  tearDown(() => getIt.reset());

  Future<void> open(WidgetTester tester, Widget page) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: S.localizationsDelegates,
        supportedLocales: S.supportedLocales,
        home: page,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('pull to refresh keeps the filter and the list on failure', (
    tester,
  ) async {
    var fail = false;
    when(repository.getSavedMessages).thenAnswer((_) async {
      if (fail) throw StateError('offline');
      return [
        _favorite('text', MessageType.text),
        _favorite('image', MessageType.image),
      ];
    });
    await open(tester, const FavoriteListPage());
    await tester.tap(find.text('[Image]'));
    await tester.pumpAndSettle();
    await tester.fling(find.text('saved image'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(find.text('saved image'), findsOneWidget);
    expect(find.text('saved text'), findsNothing);

    fail = true;
    await tester.fling(find.text('saved image'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(find.text('saved image'), findsOneWidget);
    expect(find.text('Failed to load'), findsOneWidget);
  });

  testWidgets('a search can be cleared', (tester) async {
    when(repository.getSavedMessages)
        .thenAnswer((_) async => [_favorite('text', MessageType.text)]);
    await open(tester, const FavoriteListPage());
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'nothing');
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(find.text('saved text'), findsNothing);
    expect(find.text('nothing'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear'));
    await tester.pumpAndSettle();
    expect(find.text('saved text'), findsOneWidget);
  });

  testWidgets('dates follow the calendar, not 24 hour spans', (tester) async {
    final now = DateTime.now();
    final lateYesterday = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(const Duration(seconds: 1));
    when(repository.getSavedMessages).thenAnswer(
      (_) async => [_favorite('text', MessageType.text, at: lateYesterday)],
    );
    await open(tester, const FavoriteListPage());
    expect(find.text('Yesterday'), findsOneWidget);
  });

  testWidgets('a failed profile load can be retried on my QR code', (
    tester,
  ) async {
    final auth = _Auth();
    when(auth.getCurrentUserProfile).thenThrow(StateError('offline'));
    getIt.registerSingleton<IAuthRepository>(auth);
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: S.localizationsDelegates,
        supportedLocales: S.supportedLocales,
        home: MyQRCodePage(),
      ),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    when(auth.getCurrentUserProfile).thenAnswer(
      (_) async => const UserEntity(
        userId: '@alice:hs.test',
        displayName: 'Alice Example',
      ),
    );
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('@alice:hs.test'), findsOneWidget);
  });
}
