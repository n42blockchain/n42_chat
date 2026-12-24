import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/data/datasources/local/preferences_datasource.dart';
import 'package:n42_chat/src/presentation/pages/settings/quick_replies_page.dart';

class _Preferences extends Mock implements PreferencesDataSource {}

Map<String, dynamic> _reply(String id, String content, int order) => {
  'id': id,
  'content': content,
  'order': order,
  'isSystem': false,
};

void main() {
  late _Preferences prefs;

  setUpAll(() => registerFallbackValue(<Map<String, dynamic>>[]));
  setUp(() {
    prefs = _Preferences();
    when(() => prefs.saveQuickReplies(any())).thenAnswer((_) async {});
  });

  Future<S> open(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: S.localizationsDelegates,
        supportedLocales: S.supportedLocales,
        home: QuickRepliesPage(storageDataSource: prefs),
      ),
    );
    await tester.pumpAndSettle();
    return S.of(tester.element(find.byType(QuickRepliesPage)))!;
  }

  Future<void> add(WidgetTester tester, S l10n, String text) async {
    await tester.tap(find.byIcon(Icons.add), warnIfMissed: false);
    await tester.pumpAndSettle();
    if (find.byType(TextField).evaluate().isEmpty) return;
    await tester.enterText(find.byType(TextField), text);
    await tester.tap(find.widgetWithText(TextButton, l10n.commonSave));
    await tester.pumpAndSettle();
  }

  testWidgets('a failed load cannot overwrite the saved replies', (
    tester,
  ) async {
    when(() => prefs.getQuickReplies()).thenThrow(StateError('read failed'));
    final l10n = await open(tester);
    await add(tester, l10n, 'New one');
    verifyNever(() => prefs.saveQuickReplies(any()));
    expect(find.text(l10n.commonLoadFailed), findsOneWidget);

    when(
      () => prefs.getQuickReplies(),
    ).thenAnswer((_) async => [_reply('a', 'My own reply', 0)]);
    await tester.tap(find.text(l10n.commonRetry));
    await tester.pumpAndSettle();
    expect(find.text('My own reply'), findsOneWidget);
  });

  testWidgets('a new reply sorts after the existing ones', (tester) async {
    // Orders 0 and 2: the reply in between was deleted.
    when(() => prefs.getQuickReplies()).thenAnswer(
      (_) async => [_reply('a', 'First', 0), _reply('c', 'Third', 2)],
    );
    final l10n = await open(tester);
    await add(tester, l10n, 'Newest');
    final saved =
        verify(() => prefs.saveQuickReplies(captureAny())).captured.single
            as List<Map<String, dynamic>>;
    expect(saved.last['content'], 'Newest');
    expect(saved.last['order'], greaterThan(2));
  });
}
