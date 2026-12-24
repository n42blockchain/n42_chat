import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/core/extensions/context_extension.dart';
import 'package:n42_chat/src/core/services/subscription_service.dart';
import 'package:n42_chat/src/core/theme/app_colors.dart';
import 'package:n42_chat/src/core/theme/app_dimensions.dart';
import 'package:n42_chat/src/data/datasources/local/preferences_datasource.dart';
import 'package:n42_chat/src/domain/entities/subscription_entity.dart';
import 'package:n42_chat/src/presentation/pages/subscription/subscription_page.dart';
import 'package:n42_chat/src/presentation/widgets/common/n42_button.dart';
import 'package:n42_chat/src/presentation/widgets/common/n42_empty_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

List<BoxDecoration> _v3CardDecorations(WidgetTester tester) => tester
    .widgetList<Ink>(find.byType(Ink))
    .map((ink) => ink.decoration)
    .whereType<BoxDecoration>()
    .where(
      (d) => d.borderRadius == BorderRadius.circular(AppDimensions.cardRadius),
    )
    .toList();

Future<void> _pump(
  WidgetTester tester, {
  required Color accent,
  bool dark = false,
  List<SubscriptionPlan> plans = const [],
}) async {
  await getIt.reset();
  SharedPreferences.setMockInitialValues({});
  final prefs = PreferencesDataSource();
  if (plans.isNotEmpty) {
    await prefs.saveSubscriptionPlans(
      jsonEncode(plans.map((p) => p.toJson()).toList()),
    );
  }
  getIt
    ..registerSingleton<PreferencesDataSource>(prefs)
    ..registerSingleton<SubscriptionService>(SubscriptionService(prefs));

  await tester.pumpWidget(
    MaterialApp(
      theme: _theme(accent, dark: dark),
      localizationsDelegates: S.localizationsDelegates,
      supportedLocales: S.supportedLocales,
      locale: const Locale('en'),
      home: const SubscriptionPage(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  const accent = Color(0xFF5B6CFF);
  final plan = SubscriptionPlan(
    id: 'plan_1',
    name: 'VIP',
    description: 'Full access',
    price: '9.9',
    creatorId: 'me',
    creatorName: 'Me',
    benefits: ['Benefit A'],
  );

  tearDown(() => getIt.reset());

  testWidgets('V3 nav, cards, empty state and primary CTA follow host accent', (
    tester,
  ) async {
    await _pump(tester, accent: accent, plans: [plan]);

    final appBar = tester.widget<AppBar>(find.byType(AppBar));
    final context = tester.element(find.byType(Scaffold));
    expect(appBar.backgroundColor, context.pageBackground);
    expect(appBar.elevation, 0);
    expect(appBar.scrolledUnderElevation, 0);
    expect(find.byType(Card), findsNothing);

    final cards = _v3CardDecorations(tester);
    expect(cards, isNotEmpty);
    for (final decoration in cards) {
      expect(decoration.border, isNull);
      expect(decoration.boxShadow, hasLength(1));
      expect(decoration.boxShadow!.single.offset, const Offset(0, 2));
      expect(decoration.boxShadow!.single.blurRadius, 8);
    }

    final newPlan = tester.widget<N42Button>(
      find.byWidgetPredicate((w) => w is N42Button && w.text == 'New plan'),
    );
    expect(newPlan.type, N42ButtonType.primary);

    final subscribe = tester.widget<N42Button>(
      find.byWidgetPredicate((w) => w is N42Button && w.text == 'Subscribe'),
    );
    expect(subscribe.type, N42ButtonType.primary);
  });

  testWidgets('dark mode keeps 1px borders without shadow', (tester) async {
    await _pump(tester, accent: accent, dark: true, plans: [plan]);

    final cards = _v3CardDecorations(tester);
    expect(cards, isNotEmpty);
    for (final decoration in cards) {
      expect(decoration.border, isNotNull);
      expect(decoration.boxShadow, isNull);
    }
  });

  testWidgets('empty plans shows N42EmptyState and dialog uses V3 form card', (
    tester,
  ) async {
    await _pump(tester, accent: accent);

    expect(find.byType(N42EmptyState), findsOneWidget);
    expect(find.byType(Card), findsNothing);

    await tester.tap(
      find.byWidgetPredicate((w) => w is N42Button && w.text == 'New plan'),
    );
    await tester.pumpAndSettle();

    final dialog = tester.widget<AlertDialog>(find.byType(AlertDialog));
    expect(
      dialog.shape,
      RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
      ),
    );
    final dialogContext = tester.element(find.byType(AlertDialog));
    final create = tester.widget<Text>(find.text('Create'));
    expect(create.style?.color, AppColors.primaryOnTintOf(dialogContext));

    final fields = tester.widgetList<TextField>(find.byType(TextField));
    expect(fields, hasLength(4));
    for (final field in fields) {
      expect(field.decoration?.border, InputBorder.none);
      expect(field.decoration?.enabledBorder, InputBorder.none);
      expect(field.decoration?.focusedBorder, InputBorder.none);
    }
  });
}
