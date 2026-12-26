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

  for (final dark in [false, true]) {
    testWidgets(
      'DiscoverPage follows Me template in ${dark ? 'dark' : 'light'} mode',
      (tester) async {
        const accent = Color(0xFF7C3AED);
        await _pumpDiscover(tester, accent: accent, dark: dark);

        final context = tester.element(find.byType(DiscoverPage));
        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(scaffold.backgroundColor, context.pageBackground);

        // 7 menu groups, all V3 cards
        final cards = _v3Cards(tester, dark: dark);
        expect(cards, hasLength(7));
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

        // 14 menu items, each with a 20pt host-primary icon and a chevron
        final primary = AppColors.primaryOf(context);
        final icons = tester
            .widgetList<Icon>(find.byType(Icon))
            .where((i) => i.size == 20 && i.icon != AppIcons.chevron)
            .toList();
        expect(icons, hasLength(14));
        for (final icon in icons) {
          expect(icon.color, primary);
        }
        expect(find.byIcon(AppIcons.chevron), findsNWidgets(14));

        // 56pt minimum row height on every menu item
        final rows = tester
            .widgetList<ConstrainedBox>(find.byType(ConstrainedBox))
            .where((c) => c.constraints.minHeight == 56)
            .toList();
        expect(rows, hasLength(14));

        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('DiscoverPage menu icons follow host primary accent', (
    tester,
  ) async {
    await _pumpDiscover(tester, accent: const Color(0xFF12B886), dark: false);

    final context = tester.element(find.byType(DiscoverPage));
    final primary = AppColors.primaryOf(context);
    final icons = tester
        .widgetList<Icon>(find.byType(Icon))
        .where((i) => i.size == 20 && i.icon != AppIcons.chevron)
        .toList();
    expect(icons, isNotEmpty);
    for (final icon in icons) {
      expect(icon.color, primary);
    }

    expect(mePagePadding.top, AppDimensions.spacingM);
    expect(mePagePadding.bottom, AppDimensions.spacingXL);
  });
}
