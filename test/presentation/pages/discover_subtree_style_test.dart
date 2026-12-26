import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/extensions/context_extension.dart';
import 'package:n42_chat/src/core/theme/app_colors.dart';
import 'package:n42_chat/src/core/theme/app_dimensions.dart';
import 'package:n42_chat/src/core/theme/app_icons.dart';
import 'package:n42_chat/src/presentation/pages/discover/discover_page.dart';
import 'package:n42_chat/src/presentation/widgets/common/me_style_widgets.dart';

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

Future<void> _pumpDiscover(
  WidgetTester tester, {
  required Color accent,
  required bool dark,
}) async {
  tester.view.physicalSize = const Size(400, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      theme: _theme(accent, dark: dark),
      locale: const Locale('en'),
      localizationsDelegates: S.localizationsDelegates,
      supportedLocales: S.supportedLocales,
      home: const DiscoverPage(),
    ),
  );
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final dark in [false, true]) {
    testWidgets(
      'DiscoverPage follows the V4 cards in ${dark ? 'dark' : 'light'} mode',
      (tester) async {
        const accent = Color(0xFF7C3AED);
        await _pumpDiscover(tester, accent: accent, dark: dark);

        final context = tester.element(find.byType(DiscoverPage));
        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(scaffold.backgroundColor, context.pageBackground);

        // 5 menu groups, all V4 cards
        final cards = _v4Cards(tester, dark: dark);
        expect(cards, hasLength(5));
        for (final card in cards) {
          expect(card.border, dark ? isNotNull : isNull);
          expect(card.boxShadow, isNull);
        }

        // 14 menu items, each with a 24pt neutral icon and a chevron
        final icons = tester
            .widgetList<Icon>(find.byType(Icon))
            .where((i) => i.size == 24)
            .toList();
        expect(icons, hasLength(14));
        for (final icon in icons) {
          expect(icon.color, context.textSecondary);
        }
        expect(find.byIcon(AppIcons.chevron), findsNWidgets(14));

        // 52pt minimum row height on every menu item
        final rows = tester
            .widgetList<ConstrainedBox>(find.byType(ConstrainedBox))
            .where((c) => c.constraints.minHeight == 52)
            .toList();
        expect(rows, hasLength(14));

        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('DiscoverPage menu icons stay neutral under any host accent', (
    tester,
  ) async {
    await _pumpDiscover(tester, accent: const Color(0xFF12B886), dark: false);

    final context = tester.element(find.byType(DiscoverPage));
    final icons = tester
        .widgetList<Icon>(find.byType(Icon))
        .where((i) => i.size == 24)
        .toList();
    expect(icons, isNotEmpty);
    for (final icon in icons) {
      expect(icon.color, context.textSecondary);
    }

    expect(mePagePadding.top, AppDimensions.spacingM);
    expect(mePagePadding.bottom, AppDimensions.spacingXL);
  });
}
