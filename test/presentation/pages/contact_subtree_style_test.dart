import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/core/extensions/context_extension.dart';
import 'package:n42_chat/src/core/theme/app_colors.dart';
import 'package:n42_chat/src/core/theme/app_dimensions.dart';
import 'package:n42_chat/src/core/theme/app_icons.dart';
import 'package:n42_chat/src/domain/entities/contact_entity.dart';
import 'package:n42_chat/src/domain/repositories/contact_repository.dart';
import 'package:n42_chat/src/presentation/blocs/contact/contact_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/contact/contact_event.dart';
import 'package:n42_chat/src/presentation/blocs/contact/contact_state.dart';
import 'package:n42_chat/src/presentation/blocs/group/group_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/group/group_event.dart';
import 'package:n42_chat/src/presentation/blocs/group/group_state.dart';
import 'package:n42_chat/src/presentation/pages/contact/contact_detail_page.dart';
import 'package:n42_chat/src/presentation/pages/contact/contact_list_page.dart';
import 'package:n42_chat/src/presentation/pages/contact/enterprise_contacts_page.dart';
import 'package:n42_chat/src/presentation/pages/contact/official_accounts_page.dart';
import 'package:n42_chat/src/presentation/pages/contact/service_accounts_page.dart';
import 'package:n42_chat/src/presentation/pages/contact/tags_management_page.dart';
import 'package:n42_chat/src/presentation/widgets/common/me_style_widgets.dart';
import 'package:n42_chat/src/presentation/widgets/common/n42_app_bar.dart';
import 'package:n42_chat/src/presentation/widgets/common/n42_button.dart';
import 'package:n42_chat/src/presentation/widgets/common/n42_empty_state.dart';

class _MockContactBloc extends MockBloc<ContactEvent, ContactState>
    implements ContactBloc {}

class _MockGroupBloc extends MockBloc<GroupEvent, GroupState>
    implements GroupBloc {}

class _MockContactRepository extends Mock implements IContactRepository {}

class _FakeContactEvent extends Fake implements ContactEvent {}

ThemeData _theme(Color accent, {required bool dark}) => ThemeData(
  brightness: dark ? Brightness.dark : Brightness.light,
  scaffoldBackgroundColor: dark
      ? const Color(0xFF121318)
      : const Color(0xFFF5F6FA),
  colorScheme: dark
      ? ColorScheme.dark(primary: accent)
      : ColorScheme.light(primary: accent),
  appBarTheme: AppBarTheme(
    backgroundColor: dark ? const Color(0xFF121318) : const Color(0xFFF5F6FA),
  ),
);

Widget _app(ThemeData theme, Widget child) => MaterialApp(
  theme: theme,
  locale: const Locale('en'),
  localizationsDelegates: S.localizationsDelegates,
  supportedLocales: S.supportedLocales,
  home: child,
);

Future<void> _pump(WidgetTester tester, ThemeData theme, Widget child) async {
  tester.view.physicalSize = const Size(1080, 1920);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(_app(theme, child));
  await tester.pumpAndSettle();
}

List<BoxDecoration> _v4Cards(WidgetTester tester, {required bool dark}) =>
    tester
        .widgetList<Container>(find.byType(Container))
        .map((c) => c.decoration)
        .whereType<BoxDecoration>()
        .where(
          (d) =>
              d.color == AppColors.surfaceOf(dark) &&
              d.borderRadius == BorderRadius.circular(AppDimensions.cardRadius),
        )
        .toList();

void _expectV4Cards(List<BoxDecoration> cards, {required bool dark}) {
  expect(cards, isNotEmpty);
  for (final card in cards) {
    expect(card.border, dark ? isNotNull : isNull);
    expect(card.boxShadow, isNull);
  }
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
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => registerFallbackValue(_FakeContactEvent()));

  for (final dark in [false, true]) {
    testWidgets(
      'ContactsPage follows the V4 list in ${dark ? 'dark' : 'light'} mode',
      (tester) async {
        const accent = Color(0xFF7C3AED);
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
          _theme(accent, dark: dark),
          MultiBlocProvider(
            providers: [
              BlocProvider<ContactBloc>.value(value: contacts),
              BlocProvider<GroupBloc>.value(value: groups),
            ],
            child: ContactListPage(groupBloc: groups),
          ),
        );

        final element = tester.element(find.byType(ContactListPage));
        expect(
          tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
          element.pageBackground,
        );
        // Function entries and each letter group are clipped to card corners.
        final clips = tester
            .widgetList<ClipRRect>(
              find.descendant(
                of: find.byType(CustomScrollView),
                matching: find.byType(ClipRRect),
              ),
            )
            .where(
              (c) =>
                  c.borderRadius ==
                  BorderRadius.circular(AppDimensions.radiusXL),
            );
        expect(clips, hasLength(2));

        final primary = AppColors.primaryOf(element);
        final icons = tester
            .widgetList<Icon>(find.byType(Icon))
            .where((i) => i.size == 20 && i.color == primary)
            .toList();
        expect(icons, hasLength(7));
        expect(find.byIcon(AppIcons.chevron), findsNWidgets(7));

        final rows = find.ancestor(
          of: find.byIcon(AppIcons.chevron),
          matching: find.byType(InkWell),
        );
        expect(rows, findsNWidgets(7));
        for (var i = 0; i < 7; i++) {
          expect(tester.getSize(rows.at(i)).height, greaterThanOrEqualTo(48));
        }
        expect(mePagePadding.top, AppDimensions.spacingM);
        expect(mePagePadding.bottom, AppDimensions.spacingXL);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('Contacts menu icons follow host primary accent', (tester) async {
    const accent = Color(0xFF12B886);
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
      _theme(accent, dark: false),
      MultiBlocProvider(
        providers: [
          BlocProvider<ContactBloc>.value(value: contacts),
          BlocProvider<GroupBloc>.value(value: groups),
        ],
        child: ContactListPage(groupBloc: groups),
      ),
    );

    final element = tester.element(find.byType(ContactListPage));
    final primary = AppColors.primaryOf(element);
    expect(primary, accent);
    final icons = tester
        .widgetList<Icon>(find.byType(Icon))
        .where((i) => i.size == 20 && i.color == primary)
        .toList();
    expect(icons, hasLength(7));
  });

  for (final page in [
    const OfficialAccountsPage(),
    const ServiceAccountsPage(),
    const EnterpriseContactsPage(),
  ]) {
    testWidgets('${page.runtimeType} uses V3 empty state', (tester) async {
      await _pump(tester, _theme(const Color(0xFF7C3AED), dark: false), page);
      expect(find.byType(N42EmptyState), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Contact detail uses V4 cards and primary action', (
    tester,
  ) async {
    const accent = Color(0xFF12B886);
    const contact = ContactEntity(
      userId: '@alice:example.org',
      displayName: 'Alice',
      isFriend: true,
    );
    final repo = _MockContactRepository();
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
      _theme(accent, dark: false),
      ContactDetailPage(userId: contact.userId, displayName: 'Alice'),
    );

    _expectV4Cards(_v4Cards(tester, dark: false), dark: false);
    final primaryButton = tester.widget<N42Button>(
      find.byType(N42Button).first,
    );
    expect(primaryButton.type, N42ButtonType.primary);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TagsManagementPage uses Me app bar', (tester) async {
    SharedPreferences.setMockInitialValues({});
    const accent = Color(0xFF12B886);
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      _app(_theme(accent, dark: false), const TagsManagementPage()),
    );
    await tester.pump();
    expect(find.byType(N42AppBar), findsOneWidget);
    expect(
      tester
          .widget<Icon>(
            find.descendant(
              of: find.byType(N42AppBar),
              matching: find.byIcon(Icons.add),
            ),
          )
          .color,
      accent,
    );
    expect(tester.takeException(), isNull);
  });
}
