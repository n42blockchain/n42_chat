import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/core/theme/app_colors.dart';
import 'package:n42_chat/src/core/theme/app_dimensions.dart';
import 'package:n42_chat/src/core/theme/app_icons.dart';
import 'package:n42_chat/src/data/datasources/matrix/matrix_client_manager.dart';
import 'package:n42_chat/src/presentation/pages/profile/profile_page.dart';

class _ClientManager extends Mock implements MatrixClientManager {}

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
  required bool dark,
}) async {
  tester.view.physicalSize = const Size(400, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await getIt.reset();
  final clientManager = _ClientManager();
  when(() => clientManager.client).thenReturn(null);
  getIt.registerSingleton<MatrixClientManager>(clientManager);

  await tester.pumpWidget(
    MaterialApp(
      theme: _theme(accent, dark: dark),
      locale: const Locale('en'),
      localizationsDelegates: S.localizationsDelegates,
      supportedLocales: S.supportedLocales,
      home: const ProfilePage(),
    ),
  );
  await tester.pumpAndSettle();
}

List<BoxDecoration> _v3Cards(WidgetTester tester, {required bool dark}) =>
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() => getIt.reset());

  for (final dark in [false, true]) {
    testWidgets(
      'Me menu icons follow host primary in ${dark ? 'dark' : 'light'} mode',
      (tester) async {
        const accent = Color(0xFF7C3AED);
        await _pump(tester, accent: accent, dark: dark);

        final buildContext = tester.element(find.byType(ProfilePage));
        final primary = AppColors.primaryOf(buildContext);
        final menuIcons = tester
            .widgetList<Icon>(find.byType(Icon))
            .where((i) => i.size == 20 && i.icon != AppIcons.chevron)
            .toList();

        expect(menuIcons.length, greaterThanOrEqualTo(9));
        for (final icon in menuIcons) {
          expect(
            icon.color,
            primary,
            reason: '${icon.icon} must use host primary',
          );
        }
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Me cards use V3 elevation in ${dark ? 'dark' : 'light'} mode',
      (tester) async {
        await _pump(tester, accent: const Color(0xFF12B886), dark: dark);

        final cards = _v3Cards(tester, dark: dark);
        // Profile card + Services + main menu group + Settings
        expect(cards.length, greaterThanOrEqualTo(4));

        for (final card in cards) {
          if (dark) {
            expect(card.border, isNotNull);
            expect(card.boxShadow, isNull);
          } else {
            expect(card.border, isNull);
            expect(card.boxShadow, isNotNull);
            expect(card.boxShadow!.single.offset, const Offset(0, 2));
            expect(card.boxShadow!.single.blurRadius, 8);
          }
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}
