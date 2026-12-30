import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/core/services/ai_service.dart';
import 'package:n42_chat/src/core/services/local_llm_service.dart';
import 'package:n42_chat/src/data/datasources/local/preferences_datasource.dart';
import 'package:n42_chat/src/domain/entities/ai_assistant_entity.dart';
import 'package:n42_chat/src/domain/repositories/ai_repository.dart';
import 'package:n42_chat/src/presentation/pages/ai/ai_assistant_page.dart';
import 'package:n42_chat/src/presentation/pages/settings/local_llm_settings_page.dart';
import 'package:n42_chat/src/presentation/pages/settings/translation_settings_page.dart';

class _Repo extends Mock implements IAiRepository {}

class _Service extends Mock implements AiService {}

class _Backend extends Mock implements LocalLlmBackend {}

class _Preferences extends Mock implements PreferencesDataSource {}

AiChatMessage _message(int i) => AiChatMessage(
  id: '$i',
  role: i.isEven ? 'user' : 'assistant',
  content: 'message $i ${'word ' * 60}',
  timestamp: DateTime(2026),
);

void main() {
  late _Repo repo;
  late _Service service;

  setUpAll(() => registerFallbackValue(_message(0)));
  setUp(() async {
    await getIt.reset();
    repo = _Repo();
    service = _Service();
    when(() => repo.aiService).thenReturn(service);
    when(() => repo.isAvailable).thenReturn(true);
    when(repo.getDefaultAssistant)
        .thenAnswer((_) async => AiAssistantEntity.defaultAssistant);
    when(() => repo.getChatHistory(any()))
        .thenAnswer((_) async => [for (var i = 0; i < 6; i++) _message(i)]);
    when(() => repo.saveChatMessage(any(), any())).thenAnswer((_) async {});
    getIt.registerSingleton<IAiRepository>(repo);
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

  int rebuilt = 0;
  void count(Element element, bool builtOnce) {
    if (element.widget is MarkdownBody || element.widget is Scaffold) {
      rebuilt++;
    }
  }

  testWidgets('streaming and typing leave finished messages alone', (
    tester,
  ) async {
    final chunks = StreamController<String>();
    addTearDown(chunks.close);
    when(
      () => service.streamCompletion(
        any(),
        systemPrompt: any(named: 'systemPrompt'),
        model: any(named: 'model'),
        temperature: any(named: 'temperature'),
        maxTokens: any(named: 'maxTokens'),
      ),
    ).thenAnswer((_) => chunks.stream);
    await open(tester, const AiAssistantPage());
    addTearDown(() => debugOnRebuildDirtyWidget = null);

    debugOnRebuildDirtyWidget = count;
    await tester.enterText(find.byType(TextField), 'Hello');
    await tester.pump();
    debugOnRebuildDirtyWidget = null;
    debugPrint('rebuilds while typing: $rebuilt');
    final typing = rebuilt;

    await tester.tap(find.byTooltip('Send'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    rebuilt = 0;
    debugOnRebuildDirtyWidget = count;
    for (var i = 0; i < 20; i++) {
      chunks.add('chunk $i ${'text ' * 20}');
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump();
    }
    debugOnRebuildDirtyWidget = null;
    debugPrint('rebuilds in 20 chunks: $rebuilt');

    expect(find.textContaining('chunk 19'), findsOneWidget);
    final list = tester.state<ScrollableState>(
      find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(list.position.extentAfter, lessThan(1), reason: 'follows answer');
    expect(typing, 0);
    expect(rebuilt, 0);
  });

  testWidgets('a failed start offers a retry', (tester) async {
    when(repo.getDefaultAssistant).thenThrow(StateError('offline'));
    await open(tester, const AiAssistantPage());
    when(repo.getDefaultAssistant)
        .thenAnswer((_) async => AiAssistantEntity.defaultAssistant);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.textContaining('message 5'), findsOneWidget);
  });

  testWidgets('a failed model download is reported', (tester) async {
    final backend = _Backend();
    when(backend.isDeviceCapable).thenAnswer((_) async => true);
    when(backend.isModelDownloaded).thenAnswer((_) async => false);
    when(() => backend.downloadModel(onProgress: any(named: 'onProgress')))
        .thenAnswer((_) async => false);
    getIt.registerSingleton<LocalLlmService>(LocalLlmService(backend));
    await open(tester, const LocalLlmSettingsPage());
    await tester.tap(find.text('Download model'));
    await tester.pumpAndSettle();
    expect(find.text('Download failed'), findsOneWidget);
  });

  testWidgets('unread translation settings cannot be overwritten', (
    tester,
  ) async {
    final preferences = _Preferences();
    when(preferences.getTranslationSettings).thenThrow(StateError('locked'));
    getIt.registerSingleton<PreferencesDataSource>(preferences);
    await open(tester, const TranslationSettingsPage());
    expect(find.byType(Switch), findsNothing);
    when(preferences.getTranslationSettings)
        .thenAnswer((_) async => {'autoTranslate': true});
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(find.byType(Switch).first).value, isTrue);
  });
}
