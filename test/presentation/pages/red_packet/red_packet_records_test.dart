import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/core/services/red_packet_service.dart';
import 'package:n42_chat/src/domain/entities/red_packet_entity.dart';
import 'package:n42_chat/src/presentation/pages/red_packet/red_packet_history_page.dart';
import 'package:n42_chat/src/presentation/pages/red_packet/send_red_packet_page.dart';

class _Service extends Mock implements IRedPacketService {}

RedPacketClaim _claim(String id, double amount) => RedPacketClaim(
  userId: id,
  userName: id,
  amount: amount,
  claimedAt: DateTime(2026),
);

RedPacketEntity _packet({
  List<RedPacketClaim> claims = const [],
  String token = 'CNY',
  double amount = 50,
}) => RedPacketEntity(
  id: 'p',
  roomId: 'r',
  senderId: 'me',
  senderName: 'Me',
  greeting: 'Hello',
  type: RedPacketType.lucky,
  totalAmount: amount,
  totalCount: 5,
  token: token,
  claims: claims,
  createdAt: DateTime(2026),
  expiresAt: DateTime(2099),
);

void main() {
  late _Service service;

  When<Future<List<RedPacketEntity>>> history() => when(
    () => service.getRedPacketHistory(
      roomId: any(named: 'roomId'),
      userId: any(named: 'userId'),
      limit: any(named: 'limit'),
    ),
  );

  setUp(() {
    service = _Service();
    getIt.registerSingleton<IRedPacketService>(service);
  });
  tearDown(() => getIt.unregister<IRedPacketService>());

  Future<void> pump(WidgetTester tester, Widget page) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: S.localizationsDelegates,
        supportedLocales: S.supportedLocales,
        locale: const Locale('en'),
        home: page,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('detail shows the own claim, not the sum of all claims', (
    tester,
  ) async {
    history().thenAnswer(
      (_) async => [
        _packet(claims: [_claim('me', 7.5), _claim('Bob', 20)]),
      ],
    );
    await pump(tester, const RedPacketHistoryPage(userId: 'me'));
    await tester.tap(find.text('Hello'));
    await tester.pumpAndSettle();
    expect(find.textContaining('27.50', findRichText: true), findsNothing);
    expect(find.textContaining('7.50', findRichText: true), findsWidgets);
  });

  testWidgets('an open packet is not reported as expired', (tester) async {
    history().thenAnswer((_) async => [_packet()]);
    await pump(tester, const RedPacketHistoryPage(userId: 'me'));
    await tester.tap(find.text('Hello'));
    await tester.pumpAndSettle();
    final l10n = S.of(tester.element(find.byType(CustomScrollView)))!;
    expect(find.text(l10n.commonRedPacketExpiredOrEmpty), findsNothing);
    expect(find.text(l10n.ui3RedPacketActive), findsOneWidget);
  });

  testWidgets('small crypto packets are not listed as 0.00', (tester) async {
    history().thenAnswer((_) async => [_packet(token: 'ETH', amount: 0.004)]);
    await pump(tester, const RedPacketHistoryPage(userId: 'me'));
    expect(find.textContaining('0.004 ETH'), findsOneWidget);
  });

  testWidgets('a failed load offers a retry instead of an empty list', (
    tester,
  ) async {
    history().thenThrow(Exception('offline'));
    await pump(tester, const RedPacketHistoryPage(userId: 'me'));
    final l10n = S.of(tester.element(find.byType(RedPacketHistoryPage)))!;
    expect(find.text(l10n.ui3RedPacketHistoryEmpty), findsNothing);
    history().thenAnswer((_) async => [_packet()]);
    await tester.tap(find.text(l10n.commonRetry));
    await tester.pumpAndSettle();
    expect(find.text('Hello'), findsOneWidget);
  });

  testWidgets('emoji can be added before the greeting was focused', (
    tester,
  ) async {
    await pump(
      tester,
      SendRedPacketPage(
        receiverName: 'Alice',
        onSend: (_, _, _, _, _) async => true,
      ),
    );
    await tester.tap(find.byIcon(Icons.emoji_emotions_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('🎉'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text,
      endsWith('🎉'),
    );
  });
}
