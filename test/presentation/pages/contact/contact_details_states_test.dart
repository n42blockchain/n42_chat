import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/core/services/friend_details_store.dart';
import 'package:n42_chat/src/domain/entities/contact_entity.dart';
import 'package:n42_chat/src/domain/repositories/contact_repository.dart';
import 'package:n42_chat/src/presentation/blocs/contact/contact_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/contact/contact_event.dart';
import 'package:n42_chat/src/presentation/blocs/contact/contact_state.dart';
import 'package:n42_chat/src/presentation/pages/contact/contact_detail_page.dart';
import 'package:n42_chat/src/presentation/pages/contact/contact_permissions_page.dart';
import 'package:n42_chat/src/presentation/pages/contact/friend_photos_page.dart';
import 'package:n42_chat/src/presentation/pages/contact/tags_management_page.dart';
import 'package:n42_chat/src/presentation/pages/profile/user_profile_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Bloc extends MockBloc<ContactEvent, ContactState>
    implements ContactBloc {}

class _Contacts extends Mock implements IContactRepository {}

class _Store extends FriendDetailsStore {
  _Store() : super('hs', 'me', 'friend');

  @override
  Future<File> photo(String name) async => File('missing-$name');
}

void main() {
  const peer = '@alice:hs.test';
  late _Contacts repository;

  setUp(() async {
    await getIt.reset();
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    repository = _Contacts();
    getIt.registerSingleton<IContactRepository>(repository);
    when(() => repository.isUserIgnored(any())).thenReturn(false);
  });
  tearDown(() => getIt.reset());

  Future<void> open(WidgetTester tester, Widget page, {ContactBloc? bloc}) =>
      tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: S.localizationsDelegates,
          supportedLocales: S.supportedLocales,
          home: bloc == null
              ? page
              : BlocProvider<ContactBloc>.value(value: bloc, child: page),
        ),
      );

  testWidgets('clearing a remark brings the original name back', (
    tester,
  ) async {
    final states = StreamController<ContactState>.broadcast();
    addTearDown(states.close);
    final bloc = _Bloc();
    whenListen(
      bloc,
      states.stream,
      initialState: const ContactState(
        status: ContactStatus.loaded,
        contacts: [
          ContactEntity(userId: peer, displayName: 'Alice', remark: 'Buddy'),
        ],
      ),
    );
    await open(tester, const UserProfilePage(userId: peer), bloc: bloc);
    await tester.pumpAndSettle();
    expect(find.text('Buddy'), findsOneWidget);

    states.add(
      const ContactState(
        status: ContactStatus.remarkUpdated,
        updatedRemarkUserId: peer,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Buddy'), findsNothing);
    expect(find.text('Alice'), findsOneWidget);
  });

  testWidgets("other contacts' updates do not look a stranger up again", (
    tester,
  ) async {
    when(() => repository.getContactById(peer)).thenAnswer((_) async => null);
    when(() => repository.getPendingFriendRequests())
        .thenAnswer((_) async => []);
    final states = StreamController<ContactState>.broadcast();
    addTearDown(states.close);
    final bloc = _Bloc();
    const loaded = ContactState(status: ContactStatus.loaded);
    whenListen(bloc, states.stream, initialState: loaded);
    await open(
      tester,
      const ContactDetailPage(userId: peer, displayName: 'Alice'),
      bloc: bloc,
    );
    await tester.pumpAndSettle();

    for (final presence in [PresenceStatus.online, PresenceStatus.offline]) {
      states.add(
        loaded.copyWith(
          contacts: [
            ContactEntity(
              userId: '@bob:hs.test',
              displayName: 'Bob',
              presence: presence,
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
    }
    verify(() => repository.getContactById(peer)).called(1);
  });

  testWidgets('friend info shows no invented source or group count', (
    tester,
  ) async {
    await open(
      tester,
      const FriendInfoPage(userId: peer, displayName: 'Alice'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Added via search'), findsNothing);
    expect(find.text('0 groups'), findsNothing);
    // No signed-in account in this test: the private details cannot load.
    expect(find.text('Failed to load'), findsOneWidget);
    expect(find.text('0 photos'), findsNothing);
  });

  testWidgets('permissions that failed to load are not shown as off', (
    tester,
  ) async {
    await open(
      tester,
      const ContactPermissionsPage(userId: peer, displayName: 'Alice'),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Switch), findsNothing);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('a failed tag load is not shown as an empty list', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({
      'n42_chat_session': jsonEncode({
        'homeserver': 'https://hs.test',
        'userId': '@me:hs',
        'accessToken': 'fixture',
        'deviceId': 'fixture',
      }),
    });
    when(() => repository.getContacts()).thenThrow(StateError('offline'));
    await open(tester, const TagsManagementPage());
    await tester.pumpAndSettle();
    expect(find.text('No tags yet'), findsNothing);
    expect(find.text('Failed to load'), findsOneWidget);

    when(() => repository.getContacts()).thenAnswer(
      (_) async => const [
        ContactEntity(userId: '@b:hs', displayName: 'B', tags: ['Family']),
      ],
    );
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Family'), findsOneWidget);
  });

  testWidgets('photo previews are decoded near their display size', (
    tester,
  ) async {
    await open(
      tester,
      FriendPhotosPage(
        store: _Store(),
        photos: const ['1.jpg'],
        onSave: (_) async => true,
      ),
    );
    await tester.pumpAndSettle();
    final image = tester.widget<Image>(find.byType(Image)).image;
    expect(image, isA<ResizeImage>());
    expect((image as ResizeImage).width, lessThan(2048));
  });
}
