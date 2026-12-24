import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/core/services/red_packet_service.dart';
import 'package:n42_chat/src/core/theme/app_colors.dart';
import 'package:n42_chat/src/core/theme/app_dimensions.dart';
import 'package:n42_chat/src/domain/entities/red_packet_entity.dart';
import 'package:n42_chat/src/presentation/pages/profile/orders_and_cards_page.dart';
import 'package:n42_chat/src/presentation/pages/red_packet/red_packet_history_page.dart';
import 'package:n42_chat/src/presentation/widgets/common/n42_button.dart';
import 'package:n42_chat/src/presentation/widgets/common/n42_empty_state.dart';

class _FakeRedPacketService implements IRedPacketService {
  _FakeRedPacketService(this.history);

  final List<RedPacketEntity> history;

  @override
  bool get isDemo => false;

  @override
  bool hasUserClaimed(RedPacketEntity redPacket, String userId) =>
      redPacket.claims.any((c) => c.userId == userId);

  @override
  Future<RedPacketEntity> createRedPacket({
    required String roomId,
    required double totalAmount,
    required int totalCount,
    required String token,
    required RedPacketType type,
    required String greeting,
    required String senderId,
    required String senderName,
    String? senderAvatar,
  }) async => throw UnimplementedError();

  @override
  Future<RedPacketClaim?> claimRedPacket({
    required String redPacketId,
    required String userId,
    required String userName,
    String? avatarUrl,
  }) async => null;

  @override
  Future<RedPacketEntity?> getRedPacketStatus(String redPacketId) async => null;

  @override
  Future<List<RedPacketEntity>> getRedPacketHistory({
    String? roomId,
    String? userId,
    int limit = 50,
  }) async => history;
}

RedPacketEntity _packet({required bool completed}) => RedPacketEntity(
  id: 'rp-1',
  roomId: '!room:test',
  senderId: '@alice:test',
  senderName: 'Alice',
  greeting: 'Happy New Year',
  type: RedPacketType.normal,
  totalAmount: 88.8,
  totalCount: completed ? 1 : 4,
  token: 'N',
  claims: [
    RedPacketClaim(
      userId: '@alice:test',
      userName: 'Alice',
      amount: completed ? 88.8 : 22.2,
      claimedAt: DateTime(2026, 12, 23, 10, 15),
    ),
  ],
  createdAt: DateTime(2026, 12, 23, 10, 12),
  expiresAt: DateTime(2026, 12, 24, 10, 12),
);

ThemeData _theme(Color accent, {required bool dark}) => ThemeData(
  brightness: dark ? Brightness.dark : Brightness.light,
  scaffoldBackgroundColor: dark
      ? const Color(0xFF121318)
      : const Color(0xFFF5F6FA),
  colorScheme: ColorScheme.fromSeed(
    seedColor: accent,
    brightness: dark ? Brightness.dark : Brightness.light,
  ),
  appBarTheme: AppBarTheme(
    backgroundColor: dark ? const Color(0xFF121318) : const Color(0xFFF5F6FA),
  ),
);

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  required Color accent,
  bool dark = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: _theme(accent, dark: dark),
      localizationsDelegates: S.localizationsDelegates,
      supportedLocales: S.supportedLocales,
      locale: const Locale('en'),
      home: child,
    ),
  );
  await tester.pumpAndSettle();
}

List<BoxDecoration> _v3CardDecorations(WidgetTester tester) => tester
    .widgetList<Ink>(find.byType(Ink))
    .map((ink) => ink.decoration)
    .whereType<BoxDecoration>()
    .where(
      (d) => d.borderRadius == BorderRadius.circular(AppDimensions.cardRadius),
    )
    .toList();

void main() {
  const accent = Color(0xFF5B6CFF);

  setUp(() => getIt.reset());

  testWidgets('Orders & Cards uses V3 tabs, cards and unifies nav accent', (
    tester,
  ) async {
    getIt.registerSingleton<IRedPacketService>(
      _FakeRedPacketService([_packet(completed: false)]),
    );
    await _pump(
      tester,
      const OrdersAndCardsPage(userId: '@alice:test'),
      accent: accent,
    );

    final tabBar = tester.widget<TabBar>(find.byType(TabBar));
    final hostAccent = AppColors.primaryOf(tester.element(find.byType(TabBar)));
    expect(hostAccent, isNot(AppColors.primary));
    expect(tabBar.dividerHeight, 0);
    expect(tabBar.indicatorColor, hostAccent);
    expect(tabBar.indicatorWeight, 2);

    final historyIcon = tester.widget<Icon>(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byIcon(Icons.history),
      ),
    );
    expect(historyIcon.color, hostAccent);
    expect(
      find.byKey(const ValueKey<String>('red_packet_history_entry')),
      findsOneWidget,
    );

    final cards = _v3CardDecorations(tester);
    expect(cards.length, greaterThanOrEqualTo(2));
    for (final decoration in cards) {
      expect(decoration.border, isNull);
      expect(decoration.boxShadow, hasLength(1));
      expect(decoration.boxShadow!.single.offset, const Offset(0, 2));
      expect(decoration.boxShadow!.single.blurRadius, 8);
    }
  });

  testWidgets('Red Packet History drops dark tab divider and uses V3 cards', (
    tester,
  ) async {
    getIt.registerSingleton<IRedPacketService>(
      _FakeRedPacketService([_packet(completed: true)]),
    );
    await _pump(
      tester,
      const RedPacketHistoryPage(userId: '@alice:test'),
      accent: accent,
    );

    final tabBar = tester.widget<TabBar>(find.byType(TabBar));
    final hostAccent = AppColors.primaryOf(tester.element(find.byType(TabBar)));
    expect(tabBar.dividerHeight, 0);
    expect(tabBar.indicatorColor, hostAccent);
    expect(tabBar.indicatorWeight, 2);

    final cards = _v3CardDecorations(tester);
    expect(cards, hasLength(1));
    expect(cards.single.border, isNull);
    expect(cards.single.boxShadow, hasLength(1));
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).color == Colors.red.shade50,
      ),
      findsNothing,
    );
  });

  testWidgets('Red Packet History empty state uses N42EmptyState', (
    tester,
  ) async {
    getIt.registerSingleton<IRedPacketService>(_FakeRedPacketService([]));
    await _pump(
      tester,
      const RedPacketHistoryPage(userId: '@alice:test'),
      accent: accent,
    );

    expect(find.byType(N42EmptyState), findsOneWidget);
    expect(find.text('No red packets yet'), findsOneWidget);
  });

  testWidgets('Card Pack CTA uses host-accent primary button', (tester) async {
    getIt.registerSingleton<IRedPacketService>(_FakeRedPacketService([]));
    await _pump(
      tester,
      const OrdersAndCardsPage(userId: '@alice:test'),
      accent: accent,
    );

    await tester.tap(find.text('Card Pack'));
    await tester.pumpAndSettle();

    final button = tester.widget<N42Button>(
      find.byWidgetPredicate(
        (w) => w is N42Button && w.text == 'Open Card Pack',
      ),
    );
    expect(button.type, N42ButtonType.primary);
  });

  testWidgets('dark mode V3 cards use 1px divider border without shadow', (
    tester,
  ) async {
    getIt.registerSingleton<IRedPacketService>(
      _FakeRedPacketService([_packet(completed: false)]),
    );
    await _pump(
      tester,
      const RedPacketHistoryPage(userId: '@alice:test'),
      accent: accent,
      dark: true,
    );

    final cards = _v3CardDecorations(tester);
    expect(cards, hasLength(1));
    expect(cards.single.boxShadow, isNull);
    expect(cards.single.border, isA<Border>());
    expect((cards.single.border! as Border).bottom.width, 1);
    expect(
      (cards.single.border! as Border).bottom.color,
      AppColors.dividerOf(true),
    );
  });
}
