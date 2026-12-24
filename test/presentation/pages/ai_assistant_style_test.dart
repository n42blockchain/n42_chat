import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/core/extensions/context_extension.dart';
import 'package:n42_chat/src/core/services/ai_service.dart';
import 'package:n42_chat/src/core/theme/app_colors.dart';
import 'package:n42_chat/src/core/theme/app_dimensions.dart';
import 'package:n42_chat/src/domain/entities/ai_assistant_entity.dart';
import 'package:n42_chat/src/domain/repositories/ai_repository.dart';
import 'package:n42_chat/src/presentation/pages/ai/ai_assistant_page.dart';

class MockAiRepository extends Mock implements IAiRepository {}

class MockAiService extends Mock implements AiService {}

ThemeData _theme(Color accent, {required bool dark}) => ThemeData(
  brightness: dark ? Brightness.dark : Brightness.light,
  scaffoldBackgroundColor: dark
      ? const Color(0xFF121318)
      : const Color(0xFFF5F6FA),
  colorScheme: ColorScheme.fromSeed(
    seedColor: accent,
    brightness: dark ? Brightness.dark : Brightness.light,
  ),
  appBarTheme: AppBarTheme(
    backgroundColor: dark ? const Color(0xFF121318) : const Color(0xFFF5F6FA),
  ),
);

Future<void> _pump(
  WidgetTester tester, {
  required Color accent,
  bool dark = false,
  bool settings = false,
}) async {
  final repo = MockAiRepository();
  when(() => repo.aiService).thenReturn(MockAiService());
  when(() => repo.isAvailable).thenReturn(true);
  when(() => repo.getDefaultAssistant()).thenAnswer(
    (_) async => AiAssistantEntity(
      id: 'default',
      name: 'N42 AI',
      systemPrompt: 'You are helpful.',
      model: 'gpt-4o-mini',
      contextWindow: 20,
      temperature: 0.7,
      maxTokens: 2048,
      isSystem: true,
      createdAt: DateTime(2025, 1, 1),
    ),
  );
  when(() => repo.getChatHistory('default')).thenAnswer((_) async => const []);

  await getIt.reset();
  getIt.registerSingleton<IAiRepository>(repo);

  await tester.pumpWidget(
    MaterialApp(
      theme: _theme(accent, dark: dark),
      localizationsDelegates: S.localizationsDelegates,
      supportedLocales: S.supportedLocales,
      locale: const Locale('en'),
      home: AiAssistantPage(showSettings: settings),
    ),
  );
  await tester.pumpAndSettle();
}

List<BoxDecoration> _v3CardDecorations(WidgetTester tester) =>
    [
          ...tester.widgetList<Ink>(find.byType(Ink)).map((w) => w.decoration),
          ...tester
              .widgetList<Container>(find.byType(Container))
              .map((w) => w.decoration),
        ]
        .whereType<BoxDecoration>()
        .where(
          (d) =>
              d.borderRadius == BorderRadius.circular(AppDimensions.cardRadius),
        )
        .toList();

void main() {
  const accent = Color(0xFF5B6CFF);

  tearDown(() => getIt.reset());

  testWidgets('AI chat uses V3 accent nav, borderless chips and 44pt send CTA', (
    tester,
  ) async {
    await _pump(tester, accent: accent);

    final appBar = tester.widget<AppBar>(find.byType(AppBar));
    final context = tester.element(find.byType(Scaffold));
    expect(appBar.backgroundColor, context.pageBackground);
    expect(appBar.elevation, 0);
    expect(appBar.scrolledUnderElevation, 0);

    final settingsIcon = tester.widget<Icon>(
      find.descendant(
        of: find.byTooltip('AI Settings'),
        matching: find.byType(Icon),
      ),
    );
    expect(settingsIcon.color, AppColors.primaryOf(context));
    expect(settingsIcon.color, isNot(AppColors.primary));

    final deleteIcon = tester.widget<Icon>(
      find.descendant(
        of: find.byTooltip('Clear chat history'),
        matching: find.byType(Icon),
      ),
    );
    expect(deleteIcon.color, AppColors.errorTextOf(context));

    // Suggestion chips: 44pt tall, no outline, compact inside Wrap.
    final chips = tester
        .widgetList<Ink>(find.byType(Ink))
        .map((ink) => ink.decoration)
        .whereType<BoxDecoration>()
        .where(
          (d) =>
              d.borderRadius == BorderRadius.circular(AppDimensions.radiusFull),
        )
        .toList();
    expect(chips, hasLength(4));
    for (final chip in chips) {
      expect(chip.border, isNull);
    }

    // Input bar shares the page background; send button is 44x44 Primary tint.
    final sendButton = tester.widget<IconButton>(
      find.ancestor(
        of: find.byIcon(Icons.arrow_upward),
        matching: find.byType(IconButton),
      ),
    );
    expect(sendButton.constraints?.minHeight, AppDimensions.buttonHeight);
    final sendIcon = tester.widget<Container>(
      find
          .descendant(
            of: find.byWidget(sendButton),
            matching: find.byType(Container),
          )
          .first,
    );
    expect(sendIcon.constraints?.maxHeight, AppDimensions.buttonHeight);
  });

  testWidgets('AI settings uses V3 cards with dividers and light shadow', (
    tester,
  ) async {
    await _pump(tester, accent: accent, settings: true);

    final cards = _v3CardDecorations(tester);
    expect(cards, hasLength(3));
    for (final decoration in cards) {
      expect(decoration.border, isNull);
      expect(decoration.boxShadow, hasLength(1));
      expect(decoration.boxShadow!.single.offset, const Offset(0, 2));
      expect(decoration.boxShadow!.single.blurRadius, 8);
    }
    expect(find.byType(Divider), findsNWidgets(3));
  });

  testWidgets('AI settings dark mode keeps 1px borders without shadow', (
    tester,
  ) async {
    await _pump(tester, accent: accent, dark: true, settings: true);

    final cards = _v3CardDecorations(tester);
    expect(cards, hasLength(3));
    for (final decoration in cards) {
      expect(decoration.border, isNotNull);
      expect(decoration.boxShadow, isNull);
    }
  });
}
