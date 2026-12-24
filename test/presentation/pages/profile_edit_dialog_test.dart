import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/src/domain/entities/user_entity.dart';
import 'package:n42_chat/src/domain/repositories/auth_repository.dart';
import 'package:n42_chat/src/presentation/blocs/auth/auth_bloc.dart';
import 'package:n42_chat/src/presentation/pages/profile/profile_edit_page.dart';

class _MockAuthRepository extends Mock implements IAuthRepository {}

void main() {
  late _MockAuthRepository repo;
  late StreamController<bool> loginState;
  late AuthBloc bloc;
  const user = UserEntity(userId: '@u:server', displayName: 'jyw123');

  void stubProfileUpdate() {
    when(
      () => repo.updateUserProfileData(
        gender: any(named: 'gender'),
        region: any(named: 'region'),
        signature: any(named: 'signature'),
        pokeText: any(named: 'pokeText'),
        ringtone: any(named: 'ringtone'),
        avatarDecorationPreset: any(named: 'avatarDecorationPreset'),
        nftContractAddress: any(named: 'nftContractAddress'),
        nftTokenId: any(named: 'nftTokenId'),
        nftChainId: any(named: 'nftChainId'),
        nftImageUrl: any(named: 'nftImageUrl'),
        clearNftAvatar: any(named: 'clearNftAvatar'),
      ),
    ).thenAnswer((_) async => true);
  }

  Future<void> pumpProfile(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<AuthBloc>.value(
          value: bloc,
          child: const ProfileEditPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() {
    repo = _MockAuthRepository();
    loginState = StreamController<bool>.broadcast();
    when(() => repo.loginStateStream).thenAnswer((_) => loginState.stream);
    when(() => repo.isLoggedIn).thenReturn(true);
    when(() => repo.currentUser).thenReturn(user);
    when(() => repo.getCurrentUserProfile()).thenAnswer((_) async => user);
    when(() => repo.getUserProfileData()).thenAnswer((_) async => {});
    stubProfileUpdate();
    bloc = AuthBloc(authRepository: repo);
  });

  tearDown(() async {
    await loginState.close();
    await bloc.close();
  });

  testWidgets('Poke dialog cancel does not crash', (tester) async {
    await pumpProfile(tester);

    await tester.tap(find.text('Poke'));
    await tester.pumpAndSettle();
    expect(find.text('Set Poke'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Set Poke'), findsNothing);
    verifyNever(
      () => repo.updateUserProfileData(
        gender: any(named: 'gender'),
        region: any(named: 'region'),
        signature: any(named: 'signature'),
        pokeText: any(named: 'pokeText'),
        ringtone: any(named: 'ringtone'),
        avatarDecorationPreset: any(named: 'avatarDecorationPreset'),
        nftContractAddress: any(named: 'nftContractAddress'),
        nftTokenId: any(named: 'nftTokenId'),
        nftChainId: any(named: 'nftChainId'),
        nftImageUrl: any(named: 'nftImageUrl'),
        clearNftAvatar: any(named: 'clearNftAvatar'),
      ),
    );
  });

  testWidgets('Poke dialog confirm updates pokeText and live preview', (
    tester,
  ) async {
    await pumpProfile(tester);

    await tester.tap(find.text('Poke'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Example: Friend poked me on the shoulder'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField), ' on the head');
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Example: Friend poked me on the head'),
      findsOneWidget,
    );

    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(find.text('Set Poke'), findsNothing);
    verify(
      () => repo.updateUserProfileData(
        gender: any(named: 'gender'),
        region: any(named: 'region'),
        signature: any(named: 'signature'),
        pokeText: ' on the head',
        ringtone: any(named: 'ringtone'),
        avatarDecorationPreset: any(named: 'avatarDecorationPreset'),
        nftContractAddress: any(named: 'nftContractAddress'),
        nftTokenId: any(named: 'nftTokenId'),
        nftChainId: any(named: 'nftChainId'),
        nftImageUrl: any(named: 'nftImageUrl'),
        clearNftAvatar: any(named: 'clearNftAvatar'),
      ),
    ).called(1);
  });

  testWidgets('Name and Signature dialogs cancel without crashing', (
    tester,
  ) async {
    await pumpProfile(tester);

    await tester.tap(find.text('Name'));
    await tester.pumpAndSettle();
    expect(find.text('Change Name'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Change Name'), findsNothing);

    await tester.tap(find.text('Signature'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Signature'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'hello');
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Signature'), findsNothing);
  });
}
