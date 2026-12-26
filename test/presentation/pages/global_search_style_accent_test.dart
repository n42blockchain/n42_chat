import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/theme/app_colors.dart';
import 'package:n42_chat/src/domain/repositories/search_repository.dart';
import 'package:n42_chat/src/presentation/blocs/search/search_bloc.dart';
import 'package:n42_chat/src/presentation/pages/search/global_search_page.dart';
import 'package:n42_chat/src/presentation/widgets/common/common_widgets.dart';

class _SearchRepository extends Mock implements ISearchRepository {}

void main() {
  late _SearchRepository repository;
  late SearchBloc bloc;

  setUp(() {
    repository = _SearchRepository();
    when(() => repository.getRecentSearches())
        .thenAnswer((_) async => const []);
    bloc = SearchBloc(repository);
  });

  tearDown(() => bloc.close());

  Future<void> pumpPage(WidgetTester tester, Color accent) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: S.localizationsDelegates,
        supportedLocales: S.supportedLocales,
        locale: const Locale('en'),
        theme: ThemeData(
          colorScheme: ColorScheme.light(primary: accent),
          scaffoldBackgroundColor: const Color(0xFFF5F6F8),
        ),
        home: BlocProvider<SearchBloc>.value(
          value: bloc,
          child: const GlobalSearchPage(),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
  }

  testWidgets('search filter action follows host accent', (tester) async {
    for (final accent in [const Color(0xFF00B341), const Color(0xFF8B5CF6)]) {
      await pumpPage(tester, accent);
      expect(tester.widget<Icon>(find.byIcon(Icons.tune)).color, accent);
      final searchBar = tester.widget<N42SearchBar>(find.byType(N42SearchBar));
      expect(searchBar.showBorder, isFalse);
      expect(searchBar.textAlign, TextAlign.center);
      expect(
        find.ancestor(
          of: find.byType(N42SearchBar),
          matching: find.byType(AppBar),
        ),
        findsNothing,
      );
      expect(find.text('Search'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    }
  });

  testWidgets('message filter sheet is height-capped without drag handle', (
    tester,
  ) async {
    await pumpPage(tester, const Color(0xFF00B341));

    await tester.tap(find.byIcon(Icons.tune));
    await tester.pumpAndSettle();

    expect(find.text('Message Filters'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is BottomSheet && widget.showDragHandle == false,
      ),
      findsOneWidget,
    );

    final sheetRect = tester.getRect(find.byType(BottomSheet));
    expect(sheetRect.height, lessThanOrEqualTo(844 * 0.72 + 1));

    // V3 compact filter chips rather than full-width pills.
    final anyChip = find.widgetWithText(ChatFilterChip, 'Any');
    expect(anyChip, findsOneWidget);
    expect(tester.getRect(anyChip).width, lessThan(200));

    expect(find.widgetWithText(N42Button, 'Apply'), findsOneWidget);
    final clearButton = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Clear'),
    );
    expect(
      clearButton.style?.foregroundColor?.resolve(const <WidgetState>{}),
      AppColors.primaryOf(tester.element(find.byType(GlobalSearchPage))),
    );
  });
}
