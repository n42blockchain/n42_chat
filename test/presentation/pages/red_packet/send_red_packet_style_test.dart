import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/theme/app_colors.dart';
import 'package:n42_chat/src/core/theme/app_dimensions.dart';
import 'package:n42_chat/src/presentation/pages/red_packet/send_red_packet_page.dart';
import 'package:n42_chat/src/presentation/widgets/common/n42_button.dart';

Future<void> _pumpRedPacket(
  WidgetTester tester, {
  ThemeData? theme,
  bool isGroup = false,
}) async {
  await tester.binding.setSurfaceSize(const Size(390, 844));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      localizationsDelegates: S.localizationsDelegates,
      supportedLocales: S.supportedLocales,
      locale: const Locale('en'),
      home: SendRedPacketPage(
        receiverName: 'Alice',
        isGroup: isGroup,
        onSend: (amount, token, greeting, count, isLucky) async => true,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

BoxDecoration _cardDecoration(WidgetTester tester, Finder finder) {
  final inks = tester.widgetList<Ink>(
    find.ancestor(of: finder, matching: find.byType(Ink)),
  );
  final card = inks.firstWhere(
    (ink) =>
        (ink.decoration as BoxDecoration?)?.borderRadius ==
        BorderRadius.circular(AppDimensions.cardRadius),
  );
  return card.decoration! as BoxDecoration;
}

void main() {
  testWidgets('form cards use V3 elevCard decoration', (tester) async {
    await _pumpRedPacket(tester);
    for (final label in [
      'Transfer Amount',
      'Best wishes',
      'Red Packet Cover',
    ]) {
      final decoration = _cardDecoration(tester, find.text(label));
      expect(
        decoration.borderRadius,
        BorderRadius.circular(AppDimensions.cardRadius),
      );
      expect(decoration.border, isNull);
      expect(decoration.boxShadow, hasLength(1));
    }
  });

  testWidgets('form cards use 1px border in dark mode', (tester) async {
    await _pumpRedPacket(
      tester,
      theme: ThemeData(
        colorScheme: const ColorScheme.dark(primary: Color(0xFF9B8CFF)),
      ),
    );
    final decoration = _cardDecoration(tester, find.text('Red Packet Cover'));
    expect(decoration.border, isA<Border>());
    expect(decoration.boxShadow, isNull);
  });

  testWidgets('text fields suppress theme input borders', (tester) async {
    await _pumpRedPacket(tester);
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2));
    for (var i = 0; i < 2; i++) {
      final decoration = tester.widget<TextField>(fields.at(i)).decoration!;
      expect(decoration.border, InputBorder.none);
      expect(decoration.enabledBorder, InputBorder.none);
      expect(decoration.focusedBorder, InputBorder.none);
      expect(decoration.disabledBorder, InputBorder.none);
    }
  });

  testWidgets('accent icons and primary button follow host theme', (
    tester,
  ) async {
    const accent = Color(0xFF6C4CF6);
    await _pumpRedPacket(
      tester,
      theme: ThemeData(colorScheme: const ColorScheme.light(primary: accent)),
    );
    final context = tester.element(find.byType(Scaffold));
    expect(AppColors.primaryOf(context), accent);

    final emojiIconColor = IconTheme.of(
      tester.element(find.byIcon(Icons.emoji_emotions_outlined)),
    ).color;
    expect(emojiIconColor, accent);

    final chevron = tester.widget<Icon>(
      find.byIcon(Icons.chevron_right_rounded),
    );
    expect(chevron.color, accent);

    final submit = tester.widget<ElevatedButton>(
      find.descendant(
        of: find.byType(N42Button),
        matching: find.byType(ElevatedButton),
      ),
    );
    expect(
      submit.style?.backgroundColor?.resolve({}),
      AppColors.primaryFillOf(context),
    );
  });

  testWidgets('bottom sheets hide drag handle and stay constrained', (
    tester,
  ) async {
    await _pumpRedPacket(tester);
    await tester.tap(find.text('CNY').first);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.drag_handle), findsNothing);
    final sheetHeight = tester.getRect(find.byType(BottomSheet)).height;
    expect(sheetHeight, lessThanOrEqualTo(844 * 0.72 + 1));
  });
}
