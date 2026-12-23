import 'dart:async';

import 'package:flutter/material.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/core/services/mini_app_security_service.dart';
import 'package:n42_chat/src/domain/entities/account_action_origin.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/domain/entities/mini_app_entity.dart';
import 'package:n42_chat/src/presentation/pages/mini_app/mini_app_page.dart';

MiniAppEntity _buildApp(String url) {
  return MiniAppEntity(
    id: 'mini-app',
    name: 'Mini App',
    description: 'desc',
    url: url,
    iconUrl: 'icon',
    category: MiniAppCategory.tools,
  );
}

MiniAppEntity _availableBuiltIn() {
  final app = BuiltInMiniApps.all.first;
  return MiniAppEntity(
    id: app.id,
    name: app.name,
    description: app.description,
    url: app.url,
    iconUrl: app.iconUrl,
    category: app.category,
    permissions: app.permissions,
    isBuiltIn: app.isBuiltIn,
    isFeatured: app.isFeatured,
    isAvailable: true,
    developer: app.developer,
    userCount: app.userCount,
  );
}

class _DelayedPolicy extends MiniAppSecurityService {
  final ready = Completer<void>();
  @override
  Future<void> refresh() => ready.future;
}

void main() {
  testWidgets(
    'a policy refresh cannot finish opening for a different account',
    (tester) async {
      final policy = _DelayedPolicy();
      getIt.registerSingleton<MiniAppSecurityService>(policy);
      addTearDown(() async {
        await getIt.unregister<MiniAppSecurityService>();
        policy.dispose();
      });
      var current = true;
      await tester.pumpWidget(
        MaterialApp(
          home: MiniAppPage(
            app: _availableBuiltIn(),
            roomId: '',
            origin: AccountActionOrigin(Object(), () => current),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      current = false;
      policy.ready.complete();
      await tester.pumpAndSettle();
      expect(find.text('Session expired, please login again'), findsOneWidget);
      expect(find.byIcon(Icons.refresh), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('a privileged app without a session requires a fresh login', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: S.localizationsDelegates,
        supportedLocales: S.supportedLocales,
        locale: const Locale('en'),
        home: MiniAppPage(app: _availableBuiltIn(), roomId: ''),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Session expired, please login again'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
    expect(find.byIcon(Icons.refresh), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('shows error state for invalid mini app URL', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: S.localizationsDelegates,
        supportedLocales: S.supportedLocales,
        locale: const Locale('en'),
        home: MiniAppPage(app: _buildApp('notaurl'), roomId: '!room:server'),
      ),
    );
    await tester.pump();

    expect(find.text('Invalid mini app URL'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('shows error state for non-https mini app URL', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: S.localizationsDelegates,
        supportedLocales: S.supportedLocales,
        locale: const Locale('en'),
        home: MiniAppPage(
          app: _buildApp('http://mini.n42.world'),
          roomId: '!room:server',
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Invalid mini app URL'), findsOneWidget);
  });
  testWidgets(
    'unsigned business launch shows recovery message before creating WebView',
    (tester) async {
      final app = _availableBuiltIn();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: S.localizationsDelegates,
          supportedLocales: S.supportedLocales,
          home: MiniAppPage(
            app: app,
            roomId: '!room:server',
            initialUrl: '${app.url}/offer?item=1',
          ),
        ),
      );
      await tester.pump();
      expect(
        find.text(
          'This link is not signed. Open the Mini App from Apps instead.',
        ),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
