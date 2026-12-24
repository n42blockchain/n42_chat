import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/extensions/context_extension.dart';
import 'package:n42_chat/src/core/theme/app_colors.dart';
import 'package:n42_chat/src/core/theme/app_dimensions.dart';
import 'package:n42_chat/src/core/theme/app_icons.dart';
import 'package:n42_chat/src/presentation/pages/profile/status_page.dart';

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
  String? currentStatus,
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
      home: StatusPage(currentStatus: currentStatus),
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
    testWidgets('Status page uses host page background and V3 cards in '
        '${dark ? 'dark' : 'light'} mode', (tester) async {
      await _pump(
        tester,
        accent: const Color(0xFF7C3AED),
        dark: dark,
        currentStatus: 'Lucky',
      );

      final context = tester.element(find.byType(StatusPage));
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, context.pageBackground);

      final cards = _v3Cards(tester, dark: dark);
      // Write Status + 4 category cards
      expect(cards.length, greaterThanOrEqualTo(5));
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

      final primary = AppColors.primaryOf(context);
      final icons = tester
          .widgetList<Icon>(find.byType(Icon))
          .where(
            (i) =>
                i.size == 20 &&
                i.icon != AppIcons.chevron &&
                i.icon != AppIcons.close,
          )
          .toList();
      expect(icons.length, greaterThanOrEqualTo(20));
      // The selected status uses a solid primary fill with a white icon.
      expect(icons.where((i) => i.color == Colors.white), hasLength(1));
      for (final icon in icons.where((i) => i.color != Colors.white)) {
        expect(icon.color, primary);
      }
      expect(tester.takeException(), isNull);
    });
  }

  Future<String?> _pumpWithResult(
    WidgetTester tester, {
    required Future<void> Function(WidgetTester) action,
  }) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    String? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: _theme(const Color(0xFF12B886), dark: false),
        locale: const Locale('en'),
        localizationsDelegates: S.localizationsDelegates,
        supportedLocales: S.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await Navigator.of(context).push<String>(
                  MaterialPageRoute<String>(builder: (_) => const StatusPage()),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await action(tester);
    return result;
  }

  testWidgets('tapping a status returns its label', (tester) async {
    final result = await _pumpWithResult(
      tester,
      action: (t) async {
        await t.tap(find.text('Happy'));
        await t.pumpAndSettle();
      },
    );

    expect(result, 'Happy');
    expect(tester.takeException(), isNull);
  });

  testWidgets('custom status dialog accepts text and closes cleanly', (
    tester,
  ) async {
    final result = await _pumpWithResult(
      tester,
      action: (t) async {
        await t.tap(find.text('Write Status'));
        await t.pumpAndSettle();
        await t.enterText(find.byType(TextField), 'Building V3');
        await t.tap(find.text('OK'));
        await t.pumpAndSettle();
      },
    );

    expect(result, 'Building V3');
    expect(tester.takeException(), isNull);
  });
}
