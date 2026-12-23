import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:n42_chat/src/core/theme/app_colors.dart';
import 'package:n42_chat/src/domain/entities/mini_app_entity.dart';
import 'package:n42_chat/src/presentation/pages/mini_app/mini_app_market_page.dart';
import 'package:n42_chat/src/presentation/widgets/common/common_widgets.dart';

void main() {
  testWidgets(
    'MiniAppMarketPage builds every category chip without controller mismatch',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: MiniAppMarketPage(roomId: '!room:server')),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Commerce'), findsWidgets);
      expect(find.text('Social'), findsOneWidget);
      expect(
        find.byType(ChatFilterChip),
        findsNWidgets(MiniAppCategory.values.length + 1),
      );
      expect(find.byType(Tab), findsNothing);
      expect(find.byType(N42SearchBar), findsOneWidget);
    },
  );

  testWidgets('MiniAppMarketPage uses V3 elevCard and host accent', (
    tester,
  ) async {
    const accent = Color(0xFF2E9E5B);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          colorScheme: const ColorScheme.light(primary: accent),
          scaffoldBackgroundColor: const Color(0xFFF5F6F8),
        ),
        home: const MiniAppMarketPage(roomId: '!room:server'),
      ),
    );
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(MiniAppMarketPage));
    final expectedIconColor = AppColors.primaryOnTintOf(context);
    final expectedTint = AppColors.primaryOf(context).withValues(alpha: 0.1);

    final v3Cards = find.byWidgetPredicate((widget) {
      if (widget is! DecoratedBox || widget.decoration is! BoxDecoration) {
        return false;
      }
      final decoration = widget.decoration as BoxDecoration;
      return decoration.borderRadius == BorderRadius.circular(16) &&
          decoration.border == null &&
          decoration.boxShadow?.length == 1 &&
          decoration.boxShadow!.single.offset == const Offset(0, 2) &&
          decoration.boxShadow!.single.blurRadius == 8;
    });
    // ListViews build lazily, so assert on the visible V3 cards.
    final cardCount = v3Cards.evaluate().length;
    expect(cardCount, greaterThanOrEqualTo(3));

    final categoryIcons = find.byWidgetPredicate(
      (widget) => widget is Icon && widget.color == expectedIconColor,
    );
    expect(categoryIcons, findsWidgets);

    final iconTiles = find.byWidgetPredicate((widget) {
      if (widget is! Container || widget.decoration is! BoxDecoration) {
        return false;
      }
      return (widget.decoration as BoxDecoration).color == expectedTint;
    });
    // Each card has one tinted icon tile; Official badges share the same tint.
    expect(iconTiles.evaluate().length, greaterThanOrEqualTo(cardCount));
  });

  testWidgets('MiniAppMarketPage filters by category and search', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: MiniAppMarketPage(roomId: '!room:server')),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('DeFi').first);
    await tester.pumpAndSettle();
    expect(find.text('N42 Swap'), findsWidgets);
    expect(find.text('NFT Gallery'), findsNothing);

    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'shop');
    await tester.pumpAndSettle();
    expect(find.text('N42 Shop'), findsWidgets);
    expect(find.text('N42 Swap'), findsNothing);

    await tester.enterText(find.byType(TextField), 'nonexistent-app');
    await tester.pumpAndSettle();
    expect(find.byType(N42EmptyState), findsOneWidget);
    expect(find.text('No apps found'), findsOneWidget);
  });

  testWidgets('marks undeployed built-in apps as coming soon', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: MiniAppMarketPage(roomId: '!room:server')),
    );

    expect(find.text('Coming soon'), findsWidgets);
  });

  testWidgets(
    'tapping undeployed apps shows feedback instead of doing nothing',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: MiniAppMarketPage(roomId: '!room:server')),
      );
      await tester.pumpAndSettle();

      // Featured card
      await tester.tap(find.text('N42 Bridge').first);
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('N42 Bridge coming soon'), findsOneWidget);

      // Regular list item
      await tester.tap(find.text('N42 Swap').last);
      await tester.pumpAndSettle();
      expect(find.text('N42 Swap coming soon'), findsOneWidget);
    },
  );
}
