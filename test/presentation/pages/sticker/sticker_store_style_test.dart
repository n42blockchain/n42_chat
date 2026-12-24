import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/services/ai_service.dart';
import 'package:n42_chat/src/core/services/ai_sticker_service.dart';
import 'package:n42_chat/src/core/extensions/context_extension.dart';
import 'package:n42_chat/src/core/theme/app_colors.dart';
import 'package:n42_chat/src/core/theme/app_dimensions.dart';
import 'package:n42_chat/src/domain/entities/sticker_pack_entity.dart';
import 'package:n42_chat/src/domain/repositories/sticker_repository.dart';
import 'package:n42_chat/src/presentation/pages/sticker/sticker_store_page.dart';
import 'package:n42_chat/src/presentation/widgets/common/chat_filter_chip.dart';
import 'package:n42_chat/src/presentation/widgets/common/n42_button.dart';
import 'package:n42_chat/src/presentation/widgets/common/n42_empty_state.dart';

class _Repository extends Mock implements IStickerRepository {}

class _AiService extends Mock implements AiService {}

StickerPack _pack({
  required String id,
  required String name,
  required String emoji,
  bool isOfficial = false,
  int count = 4,
}) => StickerPack(
  id: id,
  name: name,
  author: 'N42 Studio',
  source: StickerPackSource.store,
  isOfficial: isOfficial,
  downloadCount: 120,
  stickers: List.generate(
    count,
    (index) =>
        Sticker(id: '$id-$index', url: 'mxc://test/$id-$index', emoji: emoji),
  ),
);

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
  List<StickerPack> store = const [],
  List<StickerPack> installed = const [],
}) async {
  final repository = _Repository();
  when(() => repository.getCategories()).thenAnswer(
    (_) async => const [
      StickerCategory(id: 'popular', name: 'Popular', icon: '🔥'),
      StickerCategory(id: 'new', name: 'New', icon: '✨'),
      StickerCategory(id: 'animals', name: 'Animals', icon: '🐾'),
      StickerCategory(id: 'emotions', name: 'Emotions', icon: '😀'),
    ],
  );
  when(() => repository.getInstalledPacks()).thenAnswer((_) async => installed);
  when(() => repository.getStorePacks()).thenAnswer((_) async => store);
  final ai = _AiService();
  when(() => ai.supportsImageGeneration).thenReturn(false);

  GetIt.instance
    ..registerSingleton<IStickerRepository>(repository)
    ..registerSingleton<AiStickerService>(AiStickerService(ai, repository));

  await tester.pumpWidget(
    MaterialApp(
      theme: _theme(accent, dark: dark),
      localizationsDelegates: S.localizationsDelegates,
      supportedLocales: S.supportedLocales,
      locale: const Locale('en'),
      home: const StickerStorePage(),
    ),
  );
  await tester.pumpAndSettle();
}

List<BoxDecoration> _v3CardDecorations(WidgetTester tester) => tester
    .widgetList<Ink>(find.byType(Ink))
    .map((ink) => ink.decoration)
    .whereType<BoxDecoration>()
    .where(
      (d) => d.borderRadius == BorderRadius.circular(AppDimensions.cardRadius),
    )
    .toList();

void main() {
  const accent = Color(0xFF5B6CFF);
  final storePack = _pack(
    id: 'animals',
    name: 'Cute Animals',
    emoji: '🐱',
    isOfficial: true,
  );
  final installedPack = _pack(
    id: 'faces',
    name: 'Faces',
    emoji: '😀',
    count: 19,
  );

  tearDown(() => GetIt.instance.reset());

  testWidgets('V3 tabs, chips and pack cards follow host accent', (
    tester,
  ) async {
    await _pump(
      tester,
      accent: accent,
      store: [storePack],
      installed: [installedPack],
    );

    final tabBar = tester.widget<TabBar>(find.byType(TabBar));
    final hostAccent = AppColors.primaryOf(tester.element(find.byType(TabBar)));
    expect(hostAccent, isNot(AppColors.primary));
    expect(tabBar.dividerHeight, 0);
    expect(tabBar.indicatorColor, hostAccent);
    expect(tabBar.indicatorWeight, 2);

    final chips = tester.widgetList<ChatFilterChip>(
      find.byType(ChatFilterChip),
    );
    expect(chips.length, 5);
    expect(chips.first.selected, isTrue);
    expect(chips.first.emoji, '🌟');
    expect(ChatFilterChip.minChipWidth, 72);

    final cards = _v3CardDecorations(tester);
    expect(cards, isNotEmpty);
    for (final decoration in cards) {
      expect(decoration.border, isNull);
      expect(decoration.boxShadow, hasLength(1));
      expect(decoration.boxShadow!.single.offset, const Offset(0, 2));
      expect(decoration.boxShadow!.single.blurRadius, 8);
    }

    final addButton = tester.widget<N42Button>(
      find.byWidgetPredicate((w) => w is N42Button && w.text == 'Add'),
    );
    expect(addButton.type, N42ButtonType.primary);
  });

  testWidgets('My Stickers uses neutral secondary Remove and V3 cards', (
    tester,
  ) async {
    await _pump(tester, accent: accent, installed: [installedPack]);

    await tester.tap(find.text('My Stickers'));
    await tester.pumpAndSettle();

    final remove = tester.widget<OutlinedButton>(
      find.byWidgetPredicate(
        (w) =>
            w is OutlinedButton &&
            w.child is Text &&
            (w.child! as Text).data == 'Remove',
      ),
    );
    final context = tester.element(find.byType(StickerStorePage));
    expect(
      remove.style!.side!.resolve(<WidgetState>{})!.color,
      context.dividerColor,
    );

    final cards = _v3CardDecorations(tester);
    expect(cards, hasLength(1));
    expect(cards.single.border, isNull);
    expect(cards.single.boxShadow, hasLength(1));
  });

  testWidgets('empty states use N42EmptyState with Browse Store CTA', (
    tester,
  ) async {
    await _pump(tester, accent: accent);

    expect(find.byType(N42EmptyState), findsOneWidget);
    expect(find.text('No stickers found'), findsOneWidget);

    await tester.tap(find.text('My Stickers'));
    await tester.pumpAndSettle();

    expect(find.byType(N42EmptyState), findsOneWidget);
    expect(find.text('No stickers installed'), findsOneWidget);
    expect(find.text('Browse Store'), findsOneWidget);
  });

  testWidgets('dark mode pack cards use 1px divider border without shadow', (
    tester,
  ) async {
    await _pump(tester, accent: accent, dark: true, store: [storePack]);

    final cards = _v3CardDecorations(tester);
    expect(cards, hasLength(1));
    expect(cards.single.boxShadow, isNull);
    expect(cards.single.border, isA<Border>());
    expect((cards.single.border! as Border).bottom.width, 1);
    expect(
      (cards.single.border! as Border).bottom.color,
      AppColors.dividerOf(true),
    );
  });
}
