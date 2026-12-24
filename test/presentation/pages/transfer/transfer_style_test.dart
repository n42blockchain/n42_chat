import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/theme/app_colors.dart';
import 'package:n42_chat/src/core/theme/app_dimensions.dart';
import 'package:n42_chat/src/integration/wallet_bridge.dart';
import 'package:n42_chat/src/presentation/blocs/transfer/transfer_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/transfer/transfer_event.dart';
import 'package:n42_chat/src/presentation/blocs/transfer/transfer_state.dart';
import 'package:n42_chat/src/presentation/pages/transfer/transfer_page.dart';
import 'package:n42_chat/src/presentation/widgets/common/n42_button.dart';

class MockTransferBloc extends MockBloc<TransferEvent, TransferState>
    implements TransferBloc {}

class FakeTransferEvent extends Fake implements TransferEvent {}

const _token = TokenInfo(symbol: 'N', name: 'N42', decimals: 8);

Future<void> _pumpTransfer(
  WidgetTester tester, {
  List<TokenInfo> tokens = const [_token],
  ThemeData? theme,
}) async {
  await tester.binding.setSurfaceSize(const Size(1200, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final bloc = MockTransferBloc();
  final state = TransferState(
    status: TransferBlocStatus.initial,
    isWalletConnected: true,
    walletAddress: '0xsender',
    tokens: tokens,
    balances: const {'N': '12.5'},
  );
  when(() => bloc.state).thenReturn(state);
  whenListen(bloc, Stream<TransferState>.value(state), initialState: state);
  when(() => bloc.add(any())).thenReturn(null);

  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      localizationsDelegates: S.localizationsDelegates,
      supportedLocales: S.supportedLocales,
      locale: const Locale('en'),
      home: BlocProvider<TransferBloc>.value(
        value: bloc,
        child: const TransferPage(roomId: '!room:server.test'),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

BoxDecoration _cardDecoration(WidgetTester tester, Finder finder) {
  final element = tester.element(finder);
  final decorated = element.findAncestorWidgetOfExactType<DecoratedBox>();
  return decorated!.decoration as BoxDecoration;
}

void main() {
  setUpAll(() {
    registerFallbackValue(FakeTransferEvent());
  });

  testWidgets('V3 cards use 16pt radius, no border and soft shadow in light', (
    tester,
  ) async {
    await _pumpTransfer(tester);

    // 地址卡、代币卡、金额卡、备注卡均使用 chatCardDecoration
    final textFields = find.byType(TextField);
    expect(textFields, findsNWidgets(3));
    for (final finder in [
      find.byType(TextField).first,
      find.byType(TextField).at(1),
      find.byType(TextField).at(2),
    ]) {
      final decoration = _cardDecoration(tester, finder);
      expect(
        decoration.borderRadius,
        BorderRadius.circular(AppDimensions.cardRadius),
      );
      expect(decoration.border, isNull);
      expect(decoration.boxShadow, hasLength(1));
    }
  });

  testWidgets('amount and memo fields suppress theme input borders', (
    tester,
  ) async {
    await _pumpTransfer(tester);
    final textFields = find.byType(TextField);
    for (var i = 0; i < 3; i++) {
      final decoration = tester.widget<TextField>(textFields.at(i)).decoration!;
      expect(decoration.border, InputBorder.none);
      expect(decoration.enabledBorder, InputBorder.none);
      expect(decoration.focusedBorder, InputBorder.none);
      expect(decoration.disabledBorder, InputBorder.none);
    }
  });

  testWidgets('paste and scan icons follow host accent', (tester) async {
    const accent = Color(0xFF6C4CF6);
    await _pumpTransfer(
      tester,
      theme: ThemeData(colorScheme: const ColorScheme.light(primary: accent)),
    );
    final expected = AppColors.primaryOf(tester.element(find.byType(Scaffold)));
    expect(expected, accent);
    for (final icon in [
      find.byIcon(Icons.content_paste_rounded),
      find.byIcon(Icons.qr_code_scanner_rounded),
    ]) {
      final button = tester.widget<IconButton>(
        find.ancestor(of: icon, matching: find.byType(IconButton)),
      );
      expect(button.color, expected);
    }
  });

  testWidgets('empty token choices show an empty state', (tester) async {
    await _pumpTransfer(tester, tokens: const []);
    expect(find.text('Payment asset is unavailable'), findsOneWidget);
    expect(find.byIcon(Icons.account_balance_wallet_outlined), findsOneWidget);
  });

  testWidgets('submit button is primary filled', (tester) async {
    await _pumpTransfer(tester);
    final button = tester.widget<ElevatedButton>(
      find.descendant(
        of: find.byType(N42Button),
        matching: find.byType(ElevatedButton),
      ),
    );
    final expected = AppColors.primaryFillOf(
      tester.element(find.byType(Scaffold)),
    );
    expect(button.style?.backgroundColor?.resolve({}), expected);
  });
}
