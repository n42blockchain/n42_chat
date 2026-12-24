import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/domain/entities/message_entity.dart';
import 'package:n42_chat/src/domain/entities/search_result_entity.dart';
import 'package:n42_chat/src/presentation/blocs/search/search_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/search/search_event.dart';
import 'package:n42_chat/src/presentation/blocs/search/search_state.dart';
import 'package:n42_chat/src/presentation/pages/search/chat_search_page.dart';
import 'package:n42_chat/src/presentation/pages/search/global_search_page.dart';
import 'package:n42_chat/src/presentation/widgets/common/common_widgets.dart';

class _Search extends MockBloc<SearchEvent, SearchState>
    implements SearchBloc {}

final _l10n = lookupS(const Locale('en'));

SearchLoaded _loaded(List<SearchResultItem> messages) => SearchLoaded(
  results: SearchResults(query: 'x', messages: messages),
  selectedType: SearchResultType.all,
);

SearchResultItem _message(String content, String keyword) => SearchResultItem(
  type: SearchResultType.message,
  id: 'm',
  title: 'Room',
  matchedContent: content,
  matchedKeyword: keyword,
  roomId: '!r:hs',
);

void main() {
  late _Search bloc;

  setUpAll(() => registerFallbackValue(const ClearSearch()));
  setUp(() => bloc = _Search());

  Future<void> pump(
    WidgetTester tester,
    SearchState state, {
    Widget page = const GlobalSearchPage(),
    double scale = 1,
  }) async {
    whenListen(bloc, const Stream<SearchState>.empty(), initialState: state);
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: S.localizationsDelegates,
        supportedLocales: S.supportedLocales,
        locale: const Locale('en'),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: BlocProvider<SearchBloc>.value(value: bloc, child: page),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('highlighting copes with text that changes length in lowercase', (
    tester,
  ) async {
    // Lowercasing "İ" yields two code units.
    await pump(tester, _loaded([_message('İİİ abc', 'abc')]));

    expect(tester.takeException(), isNull);
    final spans = <String>[];
    tester
        .widget<RichText>(
          find.byWidgetPredicate(
            (w) => w is RichText && w.text.toPlainText() == 'İİİ abc',
          ),
        )
        .text
        .visitChildren((span) {
          final text = (span as TextSpan).text;
          if (text != null && text.isNotEmpty) spans.add(text);
          return true;
        });
    expect(spans, ['İİİ ', 'abc']);
  });

  testWidgets('a query with pattern characters is highlighted literally', (
    tester,
  ) async {
    const query = r'a.b*(c)[d]{e}\/|^$?+-';
    await pump(tester, _loaded([_message('see $query now', query)]));
    expect(tester.takeException(), isNull);
    expect(find.textContaining(query, findRichText: true), findsOneWidget);
  });

  testWidgets('matched text follows the system text size', (tester) async {
    await pump(tester, _loaded([_message('hello', 'hell')]), scale: 1.3);
    final text = tester.widget<RichText>(
      find.byWidgetPredicate(
        (w) => w is RichText && w.text.toPlainText() == 'hello',
      ),
    );
    expect(text.textScaler, const TextScaler.linear(1.3));
  });

  testWidgets('dismissing the filter sheet keeps the active filter', (
    tester,
  ) async {
    await pump(tester, const SearchInitial());
    await tester.enterText(find.byType(TextField), 'hi');
    await tester.tap(find.byIcon(Icons.tune));
    await tester.pumpAndSettle();
    await tester.tap(find.text(_l10n.ui3MediaOnly));
    await tester.tap(find.text(_l10n.ui3Apply));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.tune));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'hi there');

    final last = verify(() => bloc.add(captureAny())).captured
        .whereType<PerformSearch>()
        .last;
    expect(last.query, 'hi there');
    expect(last.filter?.hasMediaOnly, isTrue);
  });

  testWidgets('clearing the filter sheet removes the active filter', (
    tester,
  ) async {
    await pump(tester, const SearchInitial());
    await tester.enterText(find.byType(TextField), 'hi');
    for (final choice in [_l10n.ui3MediaOnly, _l10n.commonClear]) {
      await tester.tap(find.byIcon(Icons.tune));
      await tester.pumpAndSettle();
      await tester.tap(find.text(choice));
      await tester.tap(find.text(_l10n.ui3Apply));
      await tester.pumpAndSettle();
    }

    final last = verify(() => bloc.add(captureAny())).captured
        .whereType<PerformSearch>()
        .last;
    expect(last.filter, isNull);
  });

  testWidgets('reopening the filter shows the time range that was applied', (
    tester,
  ) async {
    await pump(tester, const SearchInitial());
    await tester.tap(find.byIcon(Icons.tune));
    await tester.pumpAndSettle();
    final day = find.widgetWithText(ChatFilterChip, '24h');
    await tester.tap(day);
    await tester.tap(find.text(_l10n.ui3Apply));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.tune));
    await tester.pumpAndSettle();

    expect(tester.widget<ChatFilterChip>(day).selected, isTrue);
  });

  testWidgets('a failed search can be retried', (tester) async {
    await pump(tester, const SearchError('offline'));
    await tester.enterText(find.byType(TextField), 'hi');
    await tester.tap(find.text(_l10n.commonRetry));
    verify(() => bloc.add(const PerformSearch('hi'))).called(2);
  });

  testWidgets('a failed search in a chat can be retried', (tester) async {
    await pump(
      tester,
      const SearchError('offline'),
      page: const ChatSearchPage(roomId: '!r:hs', initialQuery: 'hi'),
    );
    await tester.tap(find.text(_l10n.commonRetry));
    verify(() => bloc.add(const SearchInChat('!r:hs', 'hi'))).called(2);
  });

  testWidgets('a long recent search does not overflow', (tester) async {
    await pump(tester, SearchInitial(recentSearches: ['long query ' * 12]));
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byTooltip(_l10n.commonDelete)).shortestSide,
      greaterThanOrEqualTo(44),
    );
  });

  testWidgets('clearing the search in a chat resets the results', (
    tester,
  ) async {
    await pump(
      tester,
      ChatSearchState(
        results: ChatSearchResults(
          roomId: '!r:hs',
          query: 'hi',
          messages: [
            MessageEntity(
              id: 'm',
              roomId: '!r:hs',
              senderId: '@a:hs',
              senderName: 'Alice',
              content: 'hi',
              type: MessageType.text,
              timestamp: DateTime(2026),
            ),
          ],
        ),
      ),
      page: const ChatSearchPage(roomId: '!r:hs', initialQuery: 'hi'),
    );
    await tester.tap(find.byTooltip(_l10n.commonClear));
    await tester.pump();
    verify(() => bloc.add(const SearchInChat('!r:hs', ''))).called(1);
  });
}
