import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/theme/app_colors.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/core/theme/app_dimensions.dart';
import 'package:n42_chat/src/domain/entities/contact_entity.dart';
import 'package:n42_chat/src/domain/repositories/contact_repository.dart';
import 'package:n42_chat/src/domain/entities/group_entity.dart';
import 'package:n42_chat/src/presentation/blocs/contact/contact_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/contact/contact_event.dart';
import 'package:n42_chat/src/presentation/blocs/contact/contact_state.dart';
import 'package:n42_chat/src/presentation/blocs/group/group_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/group/group_event.dart';
import 'package:n42_chat/src/presentation/blocs/group/group_state.dart';
import 'package:n42_chat/src/presentation/pages/contact/contact_detail_page.dart';
import 'package:n42_chat/src/presentation/pages/contact/contact_list_page.dart';
import 'package:n42_chat/src/presentation/pages/contact/tags_management_page.dart';
import 'package:n42_chat/src/presentation/pages/group/group_settings_page.dart';
import 'package:n42_chat/src/presentation/pages/group/token_gate_settings_page.dart';
import 'package:n42_chat/src/presentation/widgets/common/n42_app_bar.dart';

class _MockContactBloc extends MockBloc<ContactEvent, ContactState>
    implements ContactBloc {}

class _MockGroupBloc extends MockBloc<GroupEvent, GroupState>
    implements GroupBloc {}

class _MockContactRepository extends Mock implements IContactRepository {}

class _FakeContactEvent extends Fake implements ContactEvent {}

const _seeds = [Color(0xFF00B341), Color(0xFF8B5CF6)];

ThemeData _hostTheme(Color seed) => ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.light(primary: seed),
  scaffoldBackgroundColor: const Color(0xFFF5F6F8),
);

Widget _app(ThemeData theme, Widget child) => MaterialApp(
  theme: theme,
  locale: const Locale('en'),
  localizationsDelegates: S.localizationsDelegates,
  supportedLocales: S.supportedLocales,
  home: child,
);

Future<void> _pump(WidgetTester tester, Color seed, Widget child) async {
  tester.view.physicalSize = const Size(1080, 1920);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(_app(_hostTheme(seed), child));
  await tester.pumpAndSettle();
}

ContactState _loadedState() => const ContactState(
  status: ContactStatus.loaded,
  contacts: [
    ContactEntity(
      userId: '@alice:example.org',
      displayName: 'Alice',
      isFriend: true,
    ),
  ],
  groupedContacts: {
    'A': [
      ContactEntity(
        userId: '@alice:example.org',
        displayName: 'Alice',
        isFriend: true,
      ),
    ],
  },
  indexLetters: ['A'],
);

void main() {
  setUpAll(() => registerFallbackValue(_FakeContactEvent()));

  testWidgets(
    'Contacts list white backgrounds and dividers align to the index gutter',
    (tester) async {
      final contacts = _MockContactBloc();
      final groups = _MockGroupBloc();
      whenListen(
        contacts,
        const Stream<ContactState>.empty(),
        initialState: _loadedState(),
      );
      whenListen(
        groups,
        const Stream<GroupState>.empty(),
        initialState: const GroupState.initial(),
      );

      await _pump(
        tester,
        _seeds.first,
        MultiBlocProvider(
          providers: [
            BlocProvider<ContactBloc>.value(value: contacts),
            BlocProvider<GroupBloc>.value(value: groups),
          ],
          child: ContactListPage(groupBloc: groups),
        ),
      );

      final rightEdge = 1080.0 - AppDimensions.buttonHeight;
      final functionMaterial = find
          .ancestor(
            of: find.text('Group Chat'),
            matching: find.byType(Material),
          )
          .first;
      final contactMaterial = find
          .ancestor(of: find.text('Alice'), matching: find.byType(Material))
          .first;
      expect(
        tester.widget<Material>(functionMaterial).color,
        tester.widget<Material>(contactMaterial).color,
      );
      expect(tester.getRect(functionMaterial).right, rightEdge);
      expect(tester.getRect(contactMaterial).right, rightEdge);

      final dividers = find.byType(Divider);
      expect(dividers, findsWidgets);
      for (var i = 0; i < dividers.evaluate().length; i++) {
        expect(tester.getRect(dividers.at(i)).right, rightEdge);
      }
    },
  );

  for (final seed in _seeds) {
    testWidgets(
      'Contacts secondary pages follow host accent #${seed.value.toRadixString(16)}',
      (tester) async {
        final contacts = _MockContactBloc();
        final groups = _MockGroupBloc();
        whenListen(
          contacts,
          const Stream<ContactState>.empty(),
          initialState: _loadedState(),
        );
        whenListen(
          groups,
          const Stream<GroupState>.empty(),
          initialState: const GroupState.initial(),
        );

        await _pump(
          tester,
          seed,
          MultiBlocProvider(
            providers: [
              BlocProvider<ContactBloc>.value(value: contacts),
              BlocProvider<GroupBloc>.value(value: groups),
            ],
            child: ContactListPage(groupBloc: groups),
          ),
        );

        if (getIt.isRegistered<GroupBloc>()) {
          getIt.unregister<GroupBloc>();
        }
        getIt.registerSingleton<GroupBloc>(groups);
        addTearDown(() {
          if (getIt.isRegistered<GroupBloc>()) {
            getIt.unregister<GroupBloc>();
          }
        });

        expect(
          tester.widget<Icon>(find.byIcon(Icons.person_add_outlined)).color,
          seed,
        );

        await tester.tap(find.text('Group Chat'));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<Icon>(
                find.descendant(
                  of: find.byType(AppBar),
                  matching: find.byIcon(Icons.add),
                ),
              )
              .color,
          seed,
        );
      },
    );
  }

  for (final seed in _seeds) {
    testWidgets(
      'Group secondary pages follow host accent #${seed.value.toRadixString(16)}',
      (tester) async {
        final groups = _MockGroupBloc();
        whenListen(
          groups,
          const Stream<GroupState>.empty(),
          initialState: GroupState(
            status: GroupStatus.loaded,
            currentGroup: const GroupEntity(
              roomId: '!g:example.org',
              name: 'Group',
              myRole: GroupRole.admin,
            ),
          ),
        );
        await _pump(
          tester,
          seed,
          BlocProvider<GroupBloc>.value(
            value: groups,
            child: const GroupSettingsPage(roomId: '!g:example.org'),
          ),
        );
        expect(tester.widget<Icon>(find.byIcon(Icons.more_horiz)).color, seed);

        await _pump(
          tester,
          seed,
          BlocProvider<GroupBloc>.value(
            value: groups,
            child: const TokenGateSettingsPage(roomId: '!g:example.org'),
          ),
        );
        // Save is the filled primary button; its fill carries the accent.
        final save = find.ancestor(
          of: find.text('Save'),
          matching: find.byType(ElevatedButton),
        );
        expect(
          tester.widget<ElevatedButton>(save).style?.backgroundColor
              ?.resolve({}),
          AppColors.primaryFillOf(tester.element(save)),
        );
      },
    );
  }

  for (final seed in _seeds) {
    testWidgets(
      'Contact detail and tags pages follow host accent #${seed.value.toRadixString(16)}',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final repo = _MockContactRepository();
        const contact = ContactEntity(
          userId: '@alice:example.org',
          displayName: 'Alice',
          isFriend: true,
        );
        when(() => repo.getContactById(contact.userId))
            .thenAnswer((_) async => contact);
        when(() => repo.getPendingFriendRequests())
            .thenAnswer((_) async => const []);
        if (getIt.isRegistered<IContactRepository>()) {
          getIt.unregister<IContactRepository>();
        }
        getIt.registerSingleton<IContactRepository>(repo);
        addTearDown(() {
          if (getIt.isRegistered<IContactRepository>()) {
            getIt.unregister<IContactRepository>();
          }
        });

        await _pump(
          tester,
          seed,
          ContactDetailPage(userId: contact.userId, displayName: 'Alice'),
        );
        expect(tester.widget<Icon>(find.byIcon(Icons.more_horiz)).color, seed);

        tester.view.physicalSize = const Size(1080, 1920);
        tester.view.devicePixelRatio = 1.0;
        await tester.pumpWidget(
          _app(_hostTheme(seed), const TagsManagementPage()),
        );
        await tester.pump();
        expect(
          tester
              .widget<Icon>(
                find.descendant(
                  of: find.byType(N42AppBar),
                  matching: find.byIcon(Icons.add),
                ),
              )
              .color,
          seed,
        );
      },
    );
  }
}
