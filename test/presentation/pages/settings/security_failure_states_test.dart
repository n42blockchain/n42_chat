import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/encryption/e2ee_manager.dart';
import 'package:n42_chat/src/core/encryption/key_backup_service.dart';
import 'package:n42_chat/src/data/datasources/matrix/matrix_auth_datasource.dart';
import 'package:n42_chat/src/domain/entities/conversation_entity.dart';
import 'package:n42_chat/src/presentation/blocs/conversation/conversation_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/conversation/conversation_event.dart';
import 'package:n42_chat/src/presentation/blocs/conversation/conversation_state.dart';
import 'package:n42_chat/src/presentation/pages/settings/hidden_chats_page.dart';
import 'package:n42_chat/src/presentation/pages/settings/security_settings_page.dart';
import 'package:n42_chat/src/presentation/pages/settings/totp_2fa_setup_page.dart';

class _Manager extends Mock implements E2EEManager {}

class _Backup extends Mock implements KeyBackupService {}

class _AuthDataSource extends Mock implements MatrixAuthDataSource {}

class _Client extends Mock implements Client {}

class _ConversationBloc extends MockBloc<ConversationEvent, ConversationState>
    implements ConversationBloc {}

Widget _app(Widget home) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: S.localizationsDelegates,
  supportedLocales: S.supportedLocales,
  home: home,
);

/// Not pumpAndSettle: an endless spinner is one of the defects covered here.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  // First: setMockInitialValues below replaces the platform channel for good.
  testWidgets('a failed 2FA state read offers a retry, not endless loading', (
    tester,
  ) async {
    const channel = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    var fail = true;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      if (fail) throw PlatformException(code: 'keychain');
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    await tester.pumpWidget(_app(const Totp2faSetupPage()));
    await _settle(tester);
    final l10n = S.of(tester.element(find.byType(Totp2faSetupPage)))!;
    tester.takeException();
    expect(find.text(l10n.commonLoadFailed), findsOneWidget);
    fail = false;
    await tester.tap(find.text(l10n.commonRetry));
    await _settle(tester);
    expect(find.text(l10n.ui3Enable), findsOneWidget);
  });

  testWidgets('a failed device list is not reported as "no other devices"', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    FlutterSecureStorage.setMockInitialValues({});
    final manager = _Manager();
    final backup = _Backup();
    final auth = _AuthDataSource();
    final client = _Client();
    when(() => manager.client).thenReturn(client);
    when(() => client.userID).thenReturn('@alice:example.org');
    when(() => manager.currentDeviceId).thenReturn('CURRENT');
    when(() => manager.status).thenReturn(E2EEStatus.ready);
    when(() => manager.isCrossSigningEnabled).thenReturn(true);
    when(() => manager.isDeviceVerified(any(), any())).thenReturn(true);
    when(() => backup.getBackupInfo()).thenAnswer((_) async => null);
    when(() => auth.isLoggedIn).thenReturn(true);
    when(() => auth.getDevices()).thenThrow(StateError('offline'));

    await tester.pumpWidget(
      _app(
        SecuritySettingsPage(
          e2eeManager: manager,
          keyBackupService: backup,
          authDataSource: auth,
        ),
      ),
    );
    await _settle(tester);
    final l10n = S.of(tester.element(find.byType(SecuritySettingsPage)))!;
    expect(find.text(l10n.settingsNoOtherDevices), findsNothing);
    expect(find.text(l10n.commonLoadFailed), findsOneWidget);

    when(() => auth.getDevices()).thenAnswer(
      (_) async => [Device(deviceId: 'CURRENT', displayName: 'My phone')],
    );
    await tester.tap(find.text(l10n.commonRetry));
    await _settle(tester);
    expect(find.text('My phone'), findsOneWidget);
    expect(find.text(l10n.commonLoadFailed), findsNothing);
  });

  testWidgets('a failed hidden chat load offers a retry', (tester) async {
    final bloc = _ConversationBloc();
    whenListen(
      bloc,
      Stream.fromIterable(const [
        ConversationState(isLoadingHidden: true),
        ConversationState(error: 'read failed'),
      ]),
      initialState: const ConversationState(),
    );
    await tester.pumpWidget(
      _app(
        BlocProvider<ConversationBloc>.value(
          value: bloc,
          child: const HiddenChatsPage(),
        ),
      ),
    );
    await _settle(tester);
    final l10n = S.of(tester.element(find.byType(HiddenChatsPage)))!;
    expect(find.text(l10n.settingsNoHiddenChats), findsNothing);
    expect(find.text(l10n.commonLoadFailed), findsOneWidget);
    clearInteractions(bloc);
    await tester.tap(find.text(l10n.commonRetry));
    verify(() => bloc.add(const LoadHiddenConversations())).called(1);
  });

  testWidgets('an unrelated conversation error keeps the empty hidden list', (
    tester,
  ) async {
    final bloc = _ConversationBloc();
    whenListen(
      bloc,
      Stream.fromIterable([
        const ConversationState(isLoadingHidden: true, error: 'send failed'),
        ConversationState(
          hiddenConversations: <ConversationEntity>[],
          error: 'send failed',
        ),
      ]),
      initialState: const ConversationState(error: 'send failed'),
    );
    await tester.pumpWidget(
      _app(
        BlocProvider<ConversationBloc>.value(
          value: bloc,
          child: const HiddenChatsPage(),
        ),
      ),
    );
    await _settle(tester);
    final l10n = S.of(tester.element(find.byType(HiddenChatsPage)))!;
    expect(find.text(l10n.settingsNoHiddenChats), findsOneWidget);
  });
}
