import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart' show Client, MatrixException;
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/core/services/red_packet_service.dart';
import 'package:n42_chat/src/core/services/username_service.dart';
import 'package:n42_chat/src/data/datasources/matrix/matrix_client_manager.dart';
import 'package:n42_chat/src/domain/entities/red_packet_entity.dart';
import 'package:n42_chat/src/domain/entities/user_entity.dart';
import 'package:n42_chat/src/domain/repositories/auth_repository.dart';
import 'package:n42_chat/src/domain/repositories/contact_repository.dart';
import 'package:n42_chat/src/integration/wallet_bridge.dart';
import 'package:n42_chat/src/presentation/pages/profile/nft_avatar_picker_page.dart';
import 'package:n42_chat/src/presentation/pages/profile/orders_and_cards_page.dart';
import 'package:n42_chat/src/presentation/pages/profile/profile_address_manage_page.dart';
import 'package:n42_chat/src/presentation/pages/profile/profile_invoice_manage_page.dart';
import 'package:n42_chat/src/presentation/pages/profile/profile_page.dart';
import 'package:n42_chat/src/presentation/pages/profile/set_username_page.dart';

class _Manager extends Mock implements MatrixClientManager {}

class _Client extends Mock implements Client {}

class _Auth extends Mock implements IAuthRepository {}

class _Contacts extends Mock implements IContactRepository {}

class _Packets extends Mock implements IRedPacketService {}

class _Wallet extends Mock implements IWalletBridge {}

class _Usernames extends Mock implements UsernameService {}

void main() {
  late _Client client;

  setUp(() async {
    await getIt.reset();
    client = _Client();
    final manager = _Manager();
    when(() => manager.client).thenReturn(client);
    when(client.isLogged).thenReturn(true);
    when(() => client.userID).thenReturn('@alice:hs.test');
    getIt.registerSingleton<MatrixClientManager>(manager);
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

  for (final (page, noun) in [
    (const AddressManagePage() as Widget, 'Address'),
    (const InvoiceManagePage() as Widget, 'Invoice'),
  ]) {
    testWidgets('a late $noun response cannot populate a different session', (
      tester,
    ) async {
      when(() => client.getAccountData(any(), any())).thenAnswer((_) async {
        when(() => getIt<MatrixClientManager>().client).thenReturn(_Client());
        return {};
      });
      await open(tester, page);
      expect(find.text('Add $noun'), findsNothing);
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('a failed $noun load blocks adding and offers a retry', (
      tester,
    ) async {
      when(() => client.getAccountData(any(), any()))
          .thenThrow(Exception('offline'));
      await open(tester, page);
      // Adding here would overwrite the stored entries with a single one.
      expect(find.text('Add $noun'), findsNothing);
      expect(find.text('Add New'), findsNothing);

      when(() => client.getAccountData(any(), any())).thenThrow(
        MatrixException.fromJson({'errcode': 'M_NOT_FOUND', 'error': ''}),
      );
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Add $noun'), findsOneWidget);
    });
  }

  testWidgets('a rejected delete restores the address and says so', (
    tester,
  ) async {
    when(() => client.getAccountData(any(), any())).thenAnswer(
      (_) async => {
        'addresses': [
          {'name': 'Alice', 'phone': '1', 'region': 'R', 'detail': 'D'},
        ],
      },
    );
    when(() => client.setAccountData(any(), any(), any()))
        .thenThrow(Exception('offline'));
    await open(tester, const AddressManagePage());
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(find.text('Alice'), findsOneWidget);
    expect(find.text('Address deleted'), findsNothing);
    expect(find.textContaining('Failed to save address'), findsOneWidget);
  });

  testWidgets('small red packet amounts are not rounded to zero', (
    tester,
  ) async {
    final packets = _Packets();
    when(packets.getRedPacketHistory).thenAnswer(
      (_) async => List.unmodifiable([
        RedPacketEntity(
          id: '1',
          roomId: '!r',
          senderId: '@a:b',
          senderName: 'A',
          totalAmount: 0.0035,
          totalCount: 1,
          token: 'ETH',
          greeting: 'Hi',
          type: RedPacketType.normal,
          claims: const [],
          createdAt: DateTime(2026),
          expiresAt: DateTime(2030),
        ),
      ]),
    );
    getIt.registerSingleton<IRedPacketService>(packets);
    await open(tester, const OrdersAndCardsPage());
    expect(find.text('0.0035 ETH'), findsOneWidget);
  });

  testWidgets('a failed history load is not shown as an empty history', (
    tester,
  ) async {
    final packets = _Packets();
    when(packets.getRedPacketHistory).thenThrow(Exception('offline'));
    getIt.registerSingleton<IRedPacketService>(packets);
    await open(tester, const OrdersAndCardsPage());
    expect(find.text('No orders'), findsNothing);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('the profile name survives a failed email request', (
    tester,
  ) async {
    final auth = _Auth();
    when(auth.getBoundEmail).thenAnswer((_) async => throw Exception('x'));
    when(auth.getBoundPhone).thenAnswer((_) async => null);
    when(auth.getCurrentUserProfile).thenAnswer(
      (_) async => const UserEntity(
        userId: '@alice:hs.test',
        displayName: 'Alice Example',
      ),
    );
    final contacts = _Contacts();
    when(contacts.getMyStatus).thenAnswer((_) async => 'Busy');
    getIt
      ..registerSingleton<IAuthRepository>(auth)
      ..registerSingleton<IContactRepository>(contacts);
    await open(tester, const ProfilePage());
    expect(find.text('Alice Example'), findsOneWidget);
    expect(find.text('Busy'), findsOneWidget);
  });

  testWidgets('a username cannot be saved before its own check ends', (
    tester,
  ) async {
    registerFallbackValue('');
    final names = _Usernames();
    when(names.getMyUsername).thenAnswer((_) async => null);
    when(() => names.isAvailable(any())).thenAnswer((_) async => true);
    when(() => names.claimUsername(any())).thenAnswer((_) async => false);
    getIt.registerSingleton<UsernameService>(names);
    await open(tester, const SetUsernamePage());
    await tester.enterText(find.byType(TextField), 'alice');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'alice2');
    await tester.pump();
    await tester.tap(find.text('Save'), warnIfMissed: false);
    await tester.pump();
    verifyNever(() => names.claimUsername(any()));

    when(() => names.isAvailable(any()))
        .thenAnswer((_) async => throw Exception('offline'));
    await tester.enterText(find.byType(TextField), 'alice3');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('editing the token after verification voids the result', (
    tester,
  ) async {
    final wallet = _Wallet();
    when(
      () => wallet.getErc721Balance(
        contractAddress: any(named: 'contractAddress'),
        chainId: any(named: 'chainId'),
      ),
    ).thenAnswer((_) async => 1);
    when(
      () => wallet.getErc721TokenUri(
        contractAddress: any(named: 'contractAddress'),
        tokenId: any(named: 'tokenId'),
        chainId: any(named: 'chainId'),
      ),
    ).thenAnswer((_) async => null);
    getIt.registerSingleton<IWalletBridge>(wallet);
    await open(
      tester,
      NftAvatarPickerPage(
        onConfirm: ({
          required imageUrl,
          required contractAddress,
          required tokenId,
          required chainId,
        }) {},
      ),
    );
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '0xabc');
    await tester.enterText(find.byType(TextField).last, '7');
    await tester.tap(find.byType(ElevatedButton));
    await tester.pumpAndSettle();
    expect(find.text('Use as Avatar'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, '8');
    await tester.pumpAndSettle();
    expect(find.text('Use as Avatar'), findsNothing);
  });
}
