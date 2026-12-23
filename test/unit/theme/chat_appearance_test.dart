import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:n42_chat/src/core/extensions/context_extension.dart';
import 'package:n42_chat/src/core/theme/app_colors.dart';
import 'package:n42_chat/src/core/theme/chat_appearance.dart';
import 'package:n42_chat/src/core/theme/chat_card_decoration.dart';
import 'package:n42_chat/src/presentation/widgets/story/story_bar.dart';
import 'package:n42_chat/src/core/theme/n42_chat_theme.dart';
import 'package:n42_chat/src/presentation/widgets/common/chat_filter_chip.dart';
import 'package:n42_chat/src/presentation/widgets/common/n42_app_bar.dart';

class _NonlinearScaler extends TextScaler {
  const _NonlinearScaler();
  @override
  double scale(double size) => size < 20 ? size * 3 : size * 2;
  @override
  double get textScaleFactor => 3;
}

void main() {
  test('chat preserves host custom colors and component themes', () {
    const custom = Color(0xFF8B5CF6);
    final host = ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: custom),
      scaffoldBackgroundColor: const Color(0xFF010203),
      textTheme: const TextTheme(
        bodyMedium: TextStyle(fontSize: 17, letterSpacing: -0.41),
      ),
      filledButtonTheme: const FilledButtonThemeData(
        style: ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(44, 44))),
      ),
    );
    final chat = buildChatAppearanceTheme(host);
    expect(chat.scaffoldBackgroundColor, host.scaffoldBackgroundColor);
    expect(chat.colorScheme, host.colorScheme);
    expect(chat.textTheme, host.textTheme);
    expect(chat.filledButtonTheme, host.filledButtonTheme);
    expect(chat.appBarTheme.toolbarHeight, 44);
  });

  test('OS accessibility scales are neither reduced nor capped', () {
    for (final scale in [1.0, 1.6, 2.0, 3.0]) {
      final scaler = ChatPreferenceTextScaler(TextScaler.linear(scale), 1);
      expect(scaler.scale(17), 17 * scale);
    }
  });

  test('chat preference preserves the shape of nonlinear OS scaling', () {
    const scaler = ChatPreferenceTextScaler(_NonlinearScaler(), 1.12);
    expect(scaler.scale(17), 51 * 1.12);
    expect(scaler.scale(28), 56 * 1.12);
  });

  testWidgets(
    'V3 elevCard: light cards have shadow without outline; dark uses border',
    (tester) async {
      for (final brightness in Brightness.values) {
        final isDark = brightness == Brightness.dark;
        final host = ThemeData(brightness: brightness);
        final chat = buildChatAppearanceTheme(host);
        final cardShape = chat.cardTheme.shape! as RoundedRectangleBorder;
        expect(cardShape.borderRadius, BorderRadius.circular(16));
        expect(
          cardShape.side,
          isDark ? isNot(BorderSide.none) : BorderSide.none,
        );
        expect(chat.cardTheme.elevation, isDark ? 0 : 2);
        expect(
          chat.cardTheme.shadowColor,
          isDark ? Colors.transparent : const Color(0xFF101828),
        );
        expect(
          (chat.dialogTheme.shape! as RoundedRectangleBorder).borderRadius,
          BorderRadius.circular(20),
        );
        expect(
          (chat.bottomSheetTheme.shape! as RoundedRectangleBorder).borderRadius,
          const BorderRadius.vertical(top: Radius.circular(20)),
        );

        late BoxDecoration decoration;
        await tester.pumpWidget(
          Theme(
            data: chat,
            child: Builder(
              builder: (context) {
                decoration = chatCardDecoration(context);
                return const SizedBox.shrink();
              },
            ),
          ),
        );
        expect(decoration.borderRadius, BorderRadius.circular(16));
        if (isDark) {
          expect(decoration.border, isNotNull);
          expect(decoration.boxShadow, isNull);
        } else {
          expect(decoration.border, isNull);
          expect(decoration.boxShadow, hasLength(1));
          expect(decoration.boxShadow!.single.offset, const Offset(0, 2));
          expect(decoration.boxShadow!.single.blurRadius, 8);
        }
      }
    },
  );

  test('fallback chat theme uses V3 card and dialog radii', () {
    final theme = N42ChatTheme.wechatLight().toThemeData();
    expect(theme.cardTheme.shape, isA<RoundedRectangleBorder>());
    expect(
      (theme.cardTheme.shape! as RoundedRectangleBorder).borderRadius,
      BorderRadius.circular(16),
    );
    expect(
      (theme.dialogTheme.shape! as RoundedRectangleBorder).borderRadius,
      BorderRadius.circular(20),
    );
  });

  testWidgets('N42AppBar has no bottom divider by default (V3 elevFlat)', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(appBar: N42AppBar(title: 'Add Friend')),
      ),
    );
    expect(tester.widget<AppBar>(find.byType(AppBar)).bottom, isNull);
  });

  testWidgets('ChatFilterChip is a borderless filled 72x44 pill', (
    tester,
  ) async {
    var selected = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => ChatFilterChip(
              label: 'All',
              selected: selected,
              onSelected: (value) => setState(() => selected = value),
            ),
          ),
        ),
      ),
    );

    final size = tester.getSize(find.byType(ChatFilterChip));
    expect(size.width, greaterThanOrEqualTo(72));
    expect(size.width, lessThan(120));
    expect(size.height, 44);
    expect(find.byIcon(Icons.check), findsNothing);

    BoxDecoration decorationOfSelected() =>
        tester
                .widget<Ink>(
                  find.descendant(
                    of: find.byType(ChatFilterChip),
                    matching: find.byType(Ink),
                  ),
                )
                .decoration
            as BoxDecoration;

    expect(decorationOfSelected().border, isNull);
    expect(decorationOfSelected().borderRadius, BorderRadius.circular(999));

    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(selected, isTrue);
    expect(decorationOfSelected().border, isNull);
  });

  testWidgets('chat page and navigation background follow host theme', (
    tester,
  ) async {
    const hostBg = Color(0xFFF5F6F8);
    final host = ThemeData(
      scaffoldBackgroundColor: hostBg,
      appBarTheme: const AppBarTheme(backgroundColor: hostBg),
    );
    late Color pageBackground;
    late Color navBarColor;
    await tester.pumpWidget(
      MaterialApp(
        theme: host,
        home: Scaffold(
          appBar: const N42AppBar(title: 'Messages'),
          body: Builder(
            builder: (context) {
              pageBackground = context.pageBackground;
              navBarColor = context.navBarColor;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
    expect(pageBackground, hostBg);
    expect(navBarColor, hostBg);
    expect(tester.widget<AppBar>(find.byType(AppBar)).backgroundColor, hostBg);
  });

  test('fallback chat theme keeps navigation and page backgrounds equal', () {
    for (final theme in [
      N42ChatTheme.wechatLight().toThemeData(),
      N42ChatTheme.wechatDark().toThemeData(),
    ]) {
      expect(theme.appBarTheme.backgroundColor, theme.scaffoldBackgroundColor);
      expect(
        theme.bottomNavigationBarTheme.backgroundColor,
        theme.scaffoldBackgroundColor,
      );
    }
  });

  testWidgets('chat accent actions follow host custom accent color', (
    tester,
  ) async {
    const accent = Color(0xFF2E9E5B);
    final host = ThemeData(
      colorScheme: const ColorScheme.light(primary: accent),
    );
    final chat = buildChatAppearanceTheme(host);
    late Color resolved;
    await tester.pumpWidget(
      MaterialApp(
        theme: chat,
        home: Builder(
          builder: (context) {
            resolved = AppColors.primaryOf(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(resolved, accent);
  });

  testWidgets('StoryBar uses V3 page background and contrast-safe add badge', (
    tester,
  ) async {
    const pageBg = Color(0xFFF5F6F8);
    const accent = Color(0xFF2E9E5B);
    final host = ThemeData(
      scaffoldBackgroundColor: pageBg,
      colorScheme: const ColorScheme.light(primary: accent),
    );
    Color? expectedBadgeColor;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildChatAppearanceTheme(host),
        home: Builder(
          builder: (context) {
            expectedBadgeColor = AppColors.primaryFillOf(context);
            return Scaffold(
              body: StoryBar(
                userStories: const [],
                myName: 'J',
                onAddStory: () {},
              ),
            );
          },
        ),
      ),
    );

    final barDecoration =
        tester
                .widget<Container>(
                  find
                      .descendant(
                        of: find.byType(StoryBar),
                        matching: find.byType(Container),
                      )
                      .first,
                )
                .decoration
            as BoxDecoration;
    expect(barDecoration.color, pageBg);
    expect(barDecoration.border, isNull);
    expect(
      tester.widget<Icon>(find.byIcon(Icons.add)).color,
      expectedBadgeColor,
    );
  });

  testWidgets('chatCircleDecoration follows V3 elevCard', (tester) async {
    for (final brightness in Brightness.values) {
      final isDark = brightness == Brightness.dark;
      late BoxDecoration decoration;
      await tester.pumpWidget(
        MaterialApp(
          home: Theme(
            data: ThemeData(brightness: brightness),
            child: Builder(
              builder: (context) {
                decoration = chatCircleDecoration(context);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      expect(decoration.shape, BoxShape.circle);
      if (isDark) {
        expect(decoration.border, isNotNull);
        expect(decoration.boxShadow, isNull);
      } else {
        expect(decoration.border, isNull);
        expect(decoration.boxShadow, hasLength(1));
        expect(decoration.boxShadow!.single.offset, const Offset(0, 2));
        expect(decoration.boxShadow!.single.blurRadius, 8);
      }
    }
  });
}
