import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart' as matrix;
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/data/datasources/matrix/matrix_client_manager.dart';
import 'package:n42_chat/src/domain/entities/contact_entity.dart';
import 'package:n42_chat/src/domain/entities/group_entity.dart';
import 'package:n42_chat/src/domain/repositories/contact_repository.dart';
import 'package:n42_chat/src/presentation/blocs/contact/contact_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/contact/contact_event.dart';
import 'package:n42_chat/src/presentation/blocs/contact/contact_state.dart';
import 'package:n42_chat/src/presentation/blocs/group/group_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/group/group_event.dart';
import 'package:n42_chat/src/presentation/blocs/group/group_state.dart';
import 'package:n42_chat/src/presentation/pages/contact/add_friend_page.dart';
import 'package:n42_chat/src/presentation/pages/contact/chat_only_friends_page.dart';
import 'package:n42_chat/src/presentation/pages/contact/contact_list_page.dart';

class _Contacts extends MockBloc<ContactEvent, ContactState>
    implements ContactBloc {}

class _Groups extends MockBloc<GroupEvent, GroupState> implements GroupBloc {}

class _Repository extends Mock implements IContactRepository {}

class _ClientManager extends Mock implements MatrixClientManager {}

class _Client extends Mock implements matrix.Client {}

class _ContactEvent extends Fake implements ContactEvent {}

final _l10n = lookupS(const Locale('en'));

const _alice = ContactEntity(
  userId: '@alice:hs',
  displayName: 'Alice',
  isFriend: true,
);

void main() {
  late _Contacts contacts;
  late _Groups groups;
  late _Repository repository;
  late _Client client;

  setUpAll(() => registerFallbackValue(_ContactEvent()));

  setUp(() async {
    await getIt.reset();
    contacts = _Contacts();
    groups = _Groups();
    repository = _Repository();
    client = _Client();
    final manager = _ClientManager();
    when(() => manager.client).thenReturn(client);
    when(() => client.homeserver).thenReturn(Uri.parse('https://hs'));
    whenListen(
      contacts,
      const Stream<ContactState>.empty(),
      initialState: const ContactState(
        status: ContactStatus.loaded,
        contacts: [_alice],
        groupedContacts: {
          'A': [_alice],
        },
        indexLetters: ['A'],
      ),
    );
    getIt
      ..registerSingleton<IContactRepository>(repository)
      ..registerSingleton<GroupBloc>(groups)
      ..registerSingleton<MatrixClientManager>(manager);
  });
  tearDown(() async => getIt.reset());

  void groupState(GroupState state) =>
      whenListen(groups, const Stream<GroupState>.empty(), initialState: state);

  Future<void> pump(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      BlocProvider<ContactBloc>.value(
        value: contacts,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: S.localizationsDelegates,
          supportedLocales: S.supportedLocales,
          home: page,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('fast typing searches contacts once more, not per keystroke', (
    tester,
  ) async {
    groupState(const GroupState.initial());
    await pump(tester, ContactListPage(groupBloc: groups));
    for (final text in ['a', 'al', 'ali', 'alic', 'alice']) {
      await tester.enterText(find.byType(TextField).first, text);
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(milliseconds: 400));

    final queries = verify(() => contacts.add(captureAny())).captured
        .whereType<SearchContacts>()
        .map((event) => event.query);
    expect(queries, ['a', 'alice']);
  });

  testWidgets('a pending contact search is dropped when the field is cleared', (
    tester,
  ) async {
    groupState(const GroupState.initial());
    await pump(tester, ContactListPage(groupBloc: groups));
    for (final text in ['a', 'al', '']) {
      await tester.enterText(find.byType(TextField).first, text);
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(milliseconds: 400));

    expect(
      verify(() => contacts.add(captureAny())).captured.last,
      const ClearSearch(),
    );
  });

  testWidgets('a failed group load is an error with retry, not "no groups"', (
    tester,
  ) async {
    groupState(
      const GroupState(status: GroupStatus.error, errorMessage: 'offline'),
    );
    await pump(tester, ContactListPage(groupBloc: groups));
    await tester.tap(find.text(_l10n.commonGroupChat));
    await tester.pumpAndSettle();

    expect(find.text(_l10n.commonNoGroups), findsNothing);
    clearInteractions(groups);
    await tester.tap(find.text(_l10n.commonRetry));
    verify(() => groups.add(const LoadGroups())).called(1);
  });

  testWidgets('groups stay listed after an action on one of them', (
    tester,
  ) async {
    groupState(
      const GroupState(
        status: GroupStatus.success,
        successMessage: 'done',
        groups: [GroupEntity(roomId: '!g:hs', name: 'Climbers')],
      ),
    );
    await pump(tester, ContactListPage(groupBloc: groups));
    await tester.tap(find.text(_l10n.commonGroupChat));
    await tester.pumpAndSettle();

    expect(find.text('Climbers'), findsOneWidget);
  });

  testWidgets('chat-only friends report a failed load and retry', (
    tester,
  ) async {
    when(() => repository.getContacts()).thenThrow(StateError('offline'));
    await pump(tester, const ChatOnlyFriendsPage());
    expect(find.text(_l10n.contactNoChatOnlyFriends), findsNothing);

    when(() => repository.getContacts()).thenAnswer((_) async => []);
    await tester.tap(find.text(_l10n.commonRetry));
    await tester.pumpAndSettle();
    expect(find.text(_l10n.contactNoChatOnlyFriends), findsOneWidget);
  });

  group('add friend', () {
    Future<void> submit(WidgetTester tester, String query) async {
      await tester.enterText(find.byType(TextField), query);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();
    }

    testWidgets('an older search does not replace the newer result', (
      tester,
    ) async {
      final slow = Completer<matrix.Profile>();
      when(() => client.getProfileFromUserId('@slow:hs'))
          .thenAnswer((_) => slow.future);
      when(() => client.getProfileFromUserId('@fast:hs')).thenAnswer(
        (_) async => matrix.Profile(userId: '@fast:hs', displayName: 'Fast'),
      );
      await pump(tester, const AddFriendPage());
      await submit(tester, '@slow:hs');
      await submit(tester, '@fast:hs');
      await tester.pumpAndSettle();
      slow.complete(matrix.Profile(userId: '@slow:hs', displayName: 'Slow'));
      await tester.pumpAndSettle();

      expect(find.text('Fast'), findsOneWidget);
      expect(find.text('Slow'), findsNothing);
    });

    testWidgets('no connection is not reported as an unknown user', (
      tester,
    ) async {
      when(() => client.getProfileFromUserId('@bob:hs'))
          .thenThrow(TimeoutException('offline'));
      await pump(tester, const AddFriendPage());
      await submit(tester, '@bob:hs');
      await tester.pumpAndSettle();

      expect(find.textContaining('not found'), findsNothing);
      expect(find.text(_l10n.commonRetry), findsOneWidget);
    });

    testWidgets('leaving during a search does not throw', (tester) async {
      final pending = Completer<matrix.Profile>();
      when(() => client.getProfileFromUserId('@slow:hs'))
          .thenAnswer((_) => pending.future);
      await pump(tester, const AddFriendPage());
      await submit(tester, '@slow:hs');
      await tester.pumpWidget(const SizedBox());
      pending.complete(matrix.Profile(userId: '@slow:hs'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });
}
