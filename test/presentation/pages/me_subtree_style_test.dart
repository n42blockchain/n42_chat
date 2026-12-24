import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/extensions/context_extension.dart';
import 'package:n42_chat/src/domain/entities/user_profile_entity.dart';
import 'package:n42_chat/src/core/theme/app_colors.dart';
import 'package:n42_chat/src/core/theme/app_dimensions.dart';
import 'package:n42_chat/src/core/theme/app_icons.dart';
import 'package:n42_chat/src/core/theme/chat_colors.dart';
import 'package:n42_chat/src/presentation/pages/settings/appearance_settings_page.dart';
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final dark in [false, true]) {
    testWidgets('meGroupCard matches V3 card elevation and hosts ListTile ink '
        'in ${dark ? 'dark' : 'light'} mode', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: _theme(const Color(0xFF7C3AED), dark: dark),
          home: Scaffold(
            body: Builder(
              builder: (context) => ListView(
                children: [
                  meGroupCard(
                    context,
                    children: const [ListTile(title: Text('First'))],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final cards = tester
          .widgetList<Container>(find.byType(Container))
          .map((c) => c.decoration)
          .whereType<BoxDecoration>()
          .where(
            (d) =>
                d.color == AppColors.surfaceOf(dark) &&
                d.borderRadius ==
                    BorderRadius.circular(AppDimensions.cardRadius),
          )
          .toList();
      expect(cards, hasLength(1));
      if (dark) {
        expect(cards.single.border, isNotNull);
        expect(cards.single.boxShadow, isNull);
      } else {
        expect(cards.single.border, isNull);
        expect(cards.single.boxShadow, isNotNull);
        expect(cards.single.boxShadow!.single.offset, const Offset(0, 2));
        expect(cards.single.boxShadow!.single.blurRadius, 8);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('meMenuItem and meIconBox follow host primary in '
        '${dark ? 'dark' : 'light'} mode', (tester) async {
      const accent = Color(0xFF12B886);
      await tester.pumpWidget(
        MaterialApp(
          theme: _theme(accent, dark: dark),
          locale: const Locale('en'),
          localizationsDelegates: S.localizationsDelegates,
          supportedLocales: S.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => ListView(
                children: [
                  meGroupCard(
                    context,
                    children: [
                      meMenuItem(
                        context,
                        icon: Icons.settings_outlined,
                        title: 'Settings',
                      ),
                      meDivider(context),
                      meMenuItem(
                        context,
                        icon: Icons.info_outlined,
                        title: 'About',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final context = tester.element(find.text('Settings'));
      final primary = AppColors.primaryOf(context);
      final menuIcons = tester
          .widgetList<Icon>(find.byType(Icon))
          .where((i) => i.size == 20 && i.icon != AppIcons.chevron)
          .toList();
      expect(menuIcons.length, greaterThanOrEqualTo(2));
      for (final icon in menuIcons) {
        expect(icon.color, primary);
      }

      final boxes = tester
          .widgetList<Container>(find.byType(Container))
          .where(
            (c) =>
                c.constraints?.maxWidth == 40 && c.constraints?.maxHeight == 40,
          )
          .toList();
      expect(boxes, hasLength(2));
      for (final box in boxes) {
        final decoration = box.decoration as BoxDecoration;
        expect(decoration.color, ChatColors.of(context).brandTintSoft(primary));
      }

      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Divider && w.color == context.dividerThin && w.indent == 68,
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  test('mePagePadding matches Me template', () {
    expect(
      mePagePadding,
      const EdgeInsets.fromLTRB(
        AppDimensions.spacing,
        AppDimensions.spacingM,
        AppDimensions.spacing,
        AppDimensions.spacingXL,
      ),
    );
  });

  for (final dark in [false, true]) {
    testWidgets('AppearanceSettingsPage uses Me group cards in '
        '${dark ? 'dark' : 'light'} mode', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: _theme(const Color(0xFF12B886), dark: dark),
          locale: const Locale('en'),
          localizationsDelegates: S.localizationsDelegates,
          supportedLocales: S.supportedLocales,
          home: const AppearanceSettingsPage(
            settings: AppearanceSettings(
              themeMode: ThemeMode.system,
              fontSize: FontSize.medium,
              bubbleStyle: BubbleStyle.wechat,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final cards = tester
          .widgetList<Container>(find.byType(Container))
          .map((c) => c.decoration)
          .whereType<BoxDecoration>()
          .where(
            (d) =>
                d.color == AppColors.surfaceOf(dark) &&
                d.borderRadius ==
                    BorderRadius.circular(AppDimensions.cardRadius),
          )
          .toList();
      expect(cards, isNotEmpty);
      for (final card in cards) {
        if (dark) {
          expect(card.border, isNotNull);
          expect(card.boxShadow, isNull);
        } else {
          expect(card.border, isNull);
          expect(card.boxShadow, isNotNull);
        }
      }
      expect(tester.takeException(), isNull);
    });
  }
}
