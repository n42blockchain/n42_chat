import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/core/theme/app_colors.dart';
import 'package:n42_chat/src/core/theme/app_dimensions.dart';
import 'package:n42_chat/src/integration/wallet_bridge.dart';
import 'package:n42_chat/src/presentation/blocs/transfer/transfer_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/transfer/transfer_event.dart';
import 'package:n42_chat/src/presentation/blocs/transfer/transfer_state.dart';
import 'package:n42_chat/src/presentation/pages/transfer/merchant_qr_page.dart';
import 'package:n42_chat/src/presentation/pages/transfer/receive_page.dart';
import 'package:n42_chat/src/presentation/widgets/common/n42_button.dart';

class _Bloc extends MockBloc<TransferEvent, TransferState>
    implements TransferBloc {}

class _Event extends Fake implements TransferEvent {}

class _Wallet extends Mock implements IWalletBridge {}

const _token = TokenInfo(
  symbol: 'N',
  name: 'N42',
  decimals: 18,
  chain: 'N42',
  network: 'mainnet',
  assetType: 'native',
  isNative: true,
  receiverAddress: '0x8157AC6F0C0eb1F465D14f62917e151637Ee47CC',
);

Future<void> _pumpReceive(
  WidgetTester tester, {
  ThemeData? theme,
  String? roomId,
}) async {
  await tester.binding.setSurfaceSize(const Size(390, 844));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  const state = TransferState(
    status: TransferBlocStatus.walletLoaded,
    isWalletConnected: true,
    walletAddress: '0x8157AC6F0C0eb1F465D14f62917e151637Ee47CC',
    tokens: [_token],
  );
  final bloc = _Bloc();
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
        child: ReceivePage(roomId: roomId),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

BoxDecoration _cardDecoration(WidgetTester tester, Finder finder) {
  final matches = find.ancestor(
    of: finder,
    matching: find.byWidgetPredicate(
      (widget) =>
          widget is DecoratedBox &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).borderRadius ==
              BorderRadius.circular(AppDimensions.cardRadius),
    ),
  );
  return tester.widget<DecoratedBox>(matches.first).decoration as BoxDecoration;
}

void main() {
  setUpAll(() => registerFallbackValue(_Event()));
  tearDown(() {
    if (getIt.isRegistered<IWalletBridge>()) getIt.unregister<IWalletBridge>();
  });

  testWidgets('token, QR and address cards use V3 elevCard decoration', (
    tester,
  ) async {
    await _pumpReceive(tester);
    for (final label in [
      'N - N42',
      'Scan QR code to pay me',
      'My Wallet Address',
    ]) {
      final decoration = _cardDecoration(tester, find.text(label));
      expect(decoration.border, isNull);
      expect(decoration.boxShadow, hasLength(1));
    }
  });

  testWidgets('cards use 1px border in dark mode', (tester) async {
    await _pumpReceive(
      tester,
      theme: ThemeData(
        colorScheme: const ColorScheme.dark(primary: Color(0xFF9B8CFF)),
      ),
    );
    final decoration = _cardDecoration(tester, find.text('My Wallet Address'));
    expect(decoration.border, isA<Border>());
    expect(decoration.boxShadow, isNull);
  });

  testWidgets('dropdown arrow and copy icon follow host theme', (tester) async {
    const accent = Color(0xFF6C4CF6);
    await _pumpReceive(
      tester,
      theme: ThemeData(colorScheme: const ColorScheme.light(primary: accent)),
    );
    final context = tester.element(find.byType(Scaffold));
    expect(AppColors.primaryOf(context), accent);

    final dropdownArrow = tester.widget<Icon>(
      find.descendant(
        of: find.byType(DropdownButtonFormField<TokenInfo>),
        matching: find.byIcon(Icons.arrow_drop_down),
      ),
    );
    expect(dropdownArrow.color, accent);

    final copyIconColor = IconTheme.of(tester.element(find.byIcon(Icons.copy)))
        .color;
    expect(copyIconColor, accent);
  });

  testWidgets('standalone receive primary action is filled', (tester) async {
    await _pumpReceive(tester);
    final button = tester.widget<ElevatedButton>(
      find.descendant(
        of: find.byType(N42Button),
        matching: find.byType(ElevatedButton),
      ),
    );
    final context = tester.element(find.byType(Scaffold));
    expect(
      button.style?.backgroundColor?.resolve({}),
      AppColors.primaryFillOf(context),
    );
  });

  testWidgets('request form fields suppress theme input borders', (
    tester,
  ) async {
    await _pumpReceive(tester, roomId: '!room');
    await tester.tap(find.text('Send Payment Request'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2));
    for (var i = 0; i < 2; i++) {
      final decoration = tester.widget<TextField>(fields.at(i)).decoration!;
      expect(decoration.border, InputBorder.none);
      expect(decoration.enabledBorder, InputBorder.none);
      expect(decoration.focusedBorder, InputBorder.none);
      expect(decoration.disabledBorder, InputBorder.none);
    }
  });

  testWidgets('merchant QR cards and accent icons follow V3', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const accent = Color(0xFF6C4CF6);
    final wallet = _Wallet();
    when(() => wallet.walletAddress)
        .thenReturn('0x8157AC6F0C0eb1F465D14f62917e151637Ee47CC');
    when(() => wallet.getSupportedTokens())
        .thenAnswer((_) async => const [_token]);
    getIt.registerSingleton<IWalletBridge>(wallet);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(colorScheme: const ColorScheme.light(primary: accent)),
        localizationsDelegates: S.localizationsDelegates,
        supportedLocales: S.supportedLocales,
        locale: const Locale('en'),
        home: const MerchantQrPage(),
      ),
    );
    await tester.pumpAndSettle();

    final qrCard = _cardDecoration(tester, find.text('Scan QR code to pay me'));
    expect(qrCard.border, isNull);
    expect(qrCard.boxShadow, hasLength(1));

    final formCard = _cardDecoration(tester, find.text('Select Token'));
    expect(formCard.border, isNull);
    expect(formCard.boxShadow, hasLength(1));

    final arrow = tester.widget<Icon>(
      find.descendant(
        of: find.byType(DropdownButtonFormField<TokenInfo>),
        matching: find.byIcon(Icons.arrow_drop_down),
      ),
    );
    expect(arrow.color, accent);

    final copyColor = IconTheme.of(tester.element(find.byIcon(Icons.copy)))
        .color;
    expect(copyColor, accent);
  });
}
