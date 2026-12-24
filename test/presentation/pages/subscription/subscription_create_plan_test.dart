import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/core/services/subscription_service.dart';
import 'package:n42_chat/src/data/datasources/local/preferences_datasource.dart';
import 'package:n42_chat/src/presentation/pages/subscription/subscription_page.dart';
import 'package:n42_chat/src/presentation/widgets/common/n42_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(Widget child) => MaterialApp(
  localizationsDelegates: S.localizationsDelegates,
  supportedLocales: S.supportedLocales,
  locale: const Locale('en'),
  home: child,
);

void main() {
  late PreferencesDataSource prefs;
  late SubscriptionService service;

  setUp(() async {
    await getIt.reset();
    SharedPreferences.setMockInitialValues({});
    prefs = PreferencesDataSource();
    service = SubscriptionService(prefs);
    getIt.registerSingleton<PreferencesDataSource>(prefs);
    getIt.registerSingleton<SubscriptionService>(service);
  });

  tearDown(() async => getIt.reset());

  testWidgets(
    'New plan Create does not dispose controllers during dialog exit',
    (tester) async {
      await tester.pumpWidget(_app(const SubscriptionPage()));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(N42Button, 'New plan'));
      await tester.pumpAndSettle();
      expect(find.text('New plan'), findsWidgets);

      await tester.enterText(find.widgetWithText(TextField, 'Name'), '123');
      await tester.pumpAndSettle();

      // Regression: disposing the dialog's TextEditingControllers right after
      // showDialog resolves crashes while the exit animation still rebuilds
      // the TextField (_dependents.isEmpty assertion).
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();

      final plans = await service.getPlans();
      expect(plans.single.name, '123');
      expect(plans.single.price, '0');
      expect(find.text('123'), findsWidgets);
    },
  );

  testWidgets('New plan requires a name before creating', (tester) async {
    await tester.pumpWidget(_app(const SubscriptionPage()));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(N42Button, 'New plan'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    expect(find.text('Name is required'), findsOneWidget);
    expect(await service.getPlans(), isEmpty);

    await tester.enterText(find.widgetWithText(TextField, 'Name'), '123');
    await tester.pumpAndSettle();
    expect(find.text('Name is required'), findsNothing);
  });

  testWidgets('New plan Cancel closes dialog without creating a plan', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const SubscriptionPage()));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(N42Button, 'New plan'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Name'), '123');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(await service.getPlans(), isEmpty);
    expect(find.byType(AlertDialog), findsNothing);
  });
}
