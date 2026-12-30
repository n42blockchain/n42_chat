import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/core/services/ai_sticker_service.dart';
import 'package:n42_chat/src/domain/entities/sticker_pack_entity.dart';
import 'package:n42_chat/src/domain/repositories/sticker_repository.dart';
import 'package:n42_chat/src/presentation/pages/sticker/custom_sticker_pack_page.dart';
import 'package:n42_chat/src/presentation/pages/sticker/sticker_store_page.dart';

class _Repository extends Mock implements IStickerRepository {}

class _Ai extends Mock implements AiStickerService {}

const _pack = StickerPack(
  id: 'faces',
  name: 'Faces',
  source: StickerPackSource.builtin,
  stickers: [Sticker(id: 'one', url: 'emoji:🙂', emoji: '🙂')],
);

void main() {
  late _Repository repo;

  setUp(() async {
    await getIt.reset();
    repo = _Repository();
    final ai = _Ai();
    when(() => ai.isAvailable).thenReturn(false);
    when(repo.getCategories).thenAnswer((_) async => const []);
    when(repo.getInstalledPacks).thenAnswer((_) async => const []);
    when(repo.getStorePacks).thenAnswer((_) async => const [_pack]);
    getIt
      ..registerSingleton<IStickerRepository>(repo)
      ..registerSingleton<AiStickerService>(ai);
  });
  tearDown(getIt.reset);

  Future<void> pump(WidgetTester tester, Widget page) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: S.localizationsDelegates,
        supportedLocales: S.supportedLocales,
        home: page,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('a store that fails to load offers a retry', (tester) async {
    when(repo.getStorePacks).thenThrow(Exception('offline'));
    await pump(tester, const StickerStorePage());
    expect(find.text('No stickers found'), findsNothing);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('a refused install is reported', (tester) async {
    when(() => repo.installPack(any())).thenAnswer((_) async => false);
    await pump(tester, const StickerStorePage());
    await tester.tap(find.text('Add'));
    await tester.pump();
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('installing works when the repository list is read-only', (
    tester,
  ) async {
    when(() => repo.installPack(any())).thenAnswer((_) async => true);
    await pump(tester, const StickerStorePage());
    await tester.tap(find.text('Add'));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('Remove'), findsOneWidget);
  });

  testWidgets('a pack that fails to load offers a retry', (tester) async {
    when(() => repo.getPackById(any()))
        .thenAnswer((_) => Future.error(Exception('offline')));
    await pump(tester, const CustomStickerPackPage(packId: 'faces'));
    // The old page leaks this error and keeps its spinner.
    tester.takeException();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('uploaded stickers are decoded at cell size', (tester) async {
    when(() => repo.getPackById(any())).thenAnswer(
      (_) async => const StickerPack(
        id: 'art',
        name: 'Art',
        stickers: [Sticker(id: 'a', url: 'mxc://x/a', httpUrl: 'https://x/a')],
      ),
    );
    await pump(tester, const CustomStickerPackPage(packId: 'art'));
    tester.takeException();
    final image = tester.widget<Image>(find.byType(Image)).image;
    expect(image, isA<ResizeImage>());
    expect((image as ResizeImage).width, 312);
  });
}
