import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/src/domain/entities/points/points_transaction.dart';
import 'package:n42_chat/src/domain/entities/points/redemption_item.dart';
import 'package:n42_chat/src/presentation/blocs/points/points_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/points/points_event.dart';
import 'package:n42_chat/src/presentation/blocs/points/points_state.dart';
import 'package:n42_chat/src/presentation/pages/points/points_dashboard_page.dart';
import 'package:n42_chat/src/presentation/pages/points/redemption_page.dart';

class _Bloc extends Mock implements PointsBloc {
  _Bloc(this.state);

  @override
  final PointsState state;

  @override
  Stream<PointsState> get stream => const Stream.empty();

  @override
  void add(PointsEvent event) {}
}

Widget _app(PointsState state, Widget page) => MaterialApp(
  home: BlocProvider<PointsBloc>.value(value: _Bloc(state), child: page),
);

void main() {
  testWidgets('received points add up, spent points do not', (tester) async {
    PointsTransaction entry(PointsTransactionType type, int amount) =>
        PointsTransaction(
          id: '$type$amount',
          userId: '@me:x',
          roomId: '!r:x',
          type: type,
          amount: amount,
          description: '${type.name} $amount',
          createdAt: DateTime(2026),
        );
    await tester.pumpWidget(
      _app(
        PointsState(
          balanceStatus: PointsLoadStatus.loaded,
          transactionsStatus: PointsLoadStatus.loaded,
          transactions: [
            entry(PointsTransactionType.received, 30),
            entry(PointsTransactionType.adjustment, -5),
            entry(PointsTransactionType.sent, 7),
          ],
        ),
        const PointsDashboardPage(userId: '@me:x', roomId: '!r:x'),
      ),
    );
    await tester.scrollUntilVisible(find.text('sent 7'), 200);
    expect(find.text('+30'), findsOneWidget);
    expect(find.text('-5'), findsOneWidget);
    expect(find.text('-7'), findsOneWidget);
  });

  testWidgets('an unknown balance is a dash, not zero or "not enough"', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const PointsState(
          balanceStatus: PointsLoadStatus.error,
          redemptionItemsStatus: PointsLoadStatus.loaded,
          redemptionItems: [
            RedemptionItem(id: '1', name: 'Badge', description: '', cost: 5),
          ],
        ),
        const RedemptionPage(userId: '@me:x', roomId: '!r:x'),
      ),
    );
    expect(find.text('0'), findsNothing);
    expect(find.text('—'), findsOneWidget);
    expect(find.text('Not enough pts'), findsNothing);
    // Still not redeemable without a known balance.
    expect(find.text('Redeem'), findsNothing);
  });

  testWidgets('an empty store shows the balance and says it is empty', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const PointsState(
          balanceStatus: PointsLoadStatus.loaded,
          redemptionItemsStatus: PointsLoadStatus.loaded,
        ),
        const RedemptionPage(userId: '@me:x', roomId: '!r:x'),
      ),
    );
    expect(find.text('No items available'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
