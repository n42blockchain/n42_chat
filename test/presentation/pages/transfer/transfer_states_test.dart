import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/integration/wallet_bridge.dart';
import 'package:n42_chat/src/presentation/blocs/transfer/transfer_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/transfer/transfer_event.dart';
import 'package:n42_chat/src/presentation/blocs/transfer/transfer_state.dart';
import 'package:n42_chat/src/presentation/pages/transfer/merchant_qr_page.dart';
import 'package:n42_chat/src/presentation/pages/transfer/receive_page.dart';
import 'package:n42_chat/src/presentation/pages/transfer/transfer_page.dart';
import 'package:qr_flutter/qr_flutter.dart';

class _Bloc extends MockBloc<TransferEvent, TransferState>
    implements TransferBloc {}

class _Wallet extends Mock implements IWalletBridge {}

const _loaded = TransferState(
  status: TransferBlocStatus.walletLoaded,
  isWalletConnected: true,
  walletAddress: '0xabc',
  tokens: [TokenInfo(symbol: 'N', name: 'N42', decimals: 18)],
);

Future<S> _pump(WidgetTester tester, Widget page, TransferState state) async {
  final bloc = _Bloc();
  whenListen(bloc, const Stream<TransferState>.empty(), initialState: state);
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: S.localizationsDelegates,
      supportedLocales: S.supportedLocales,
      locale: const Locale('en'),
      home: BlocProvider<TransferBloc>.value(value: bloc, child: page),
    ),
  );
  await tester.pump(const Duration(milliseconds: 100));
  return S.of(tester.element(find.byType(Scaffold).first))!;
}

void main() {
  testWidgets('a failed request does not look like a missing wallet', (
    tester,
  ) async {
    final l10n = await _pump(
      tester,
      const ReceivePage(roomId: 'r'),
      _loaded.copyWith(status: TransferBlocStatus.failure),
    );
    expect(find.text(l10n.transferWalletNotConnected), findsNothing);
    expect(find.byType(QrImageView), findsOneWidget);
  });

  testWidgets('an unknown balance is not shown as zero', (tester) async {
    final l10n = await _pump(tester, const TransferPage(roomId: 'r'), _loaded);
    expect(find.text('0'), findsNothing);
    expect(find.text(l10n.transferAvailableBalance('--', 'N')), findsOneWidget);
  });

  testWidgets('merchant QR load failure can be retried', (tester) async {
    final wallet = _Wallet();
    when(() => wallet.walletAddress).thenReturn('0xabc');
    when(wallet.getSupportedTokens).thenThrow(Exception('offline'));
    getIt.registerSingleton<IWalletBridge>(wallet);
    addTearDown(() => getIt.unregister<IWalletBridge>());
    final l10n = await _pump(tester, const MerchantQrPage(), _loaded);
    when(wallet.getSupportedTokens).thenAnswer((_) async => _loaded.tokens);
    await tester.tap(find.text(l10n.commonRetry));
    await tester.pumpAndSettle();
    expect(find.byType(QrImageView), findsOneWidget);
  });
}
