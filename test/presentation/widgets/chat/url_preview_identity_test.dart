import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:n42_chat/src/core/services/url_preview_service.dart';
import 'package:n42_chat/src/presentation/widgets/chat/url_preview_widget.dart';

void main() {
  testWidgets('review cleartext and encoded domains before any preview', (
    tester,
  ) async {
    var requests = 0;
    final service = UrlPreviewService(
      clientFactory: () => MockClient((req) async {
        requests++;
        return http.Response('<title>Fixture</title>', 200);
      }),
    );
    for (final origin in [
      'http://example.test',
      'https://xn--bcher-kva.test',
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UrlPreviewWidget(
              url: '$origin/private',
              previewService: service,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(await service.getPreview('$origin/private'), isNull);
      expect(await service.getPageTextContent('$origin/private'), isNull);
      expect(requests, 0);
      await tester.tap(find.text(origin));
      await tester.pumpAndSettle();
      expect(find.textContaining('private'), findsNothing);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(requests, 0);
    }
  });

  testWidgets('show actual destination and discard delayed metadata', (
    tester,
  ) async {
    final old = Completer<http.Response>();
    final service = UrlPreviewService(
      clientFactory: () => MockClient((req) async {
        if (req.url.host == 'old.test') return old.future;
        return http.Response(
          '<meta property="og:site_name" content="other.test"><title>Current</title>',
          200,
        );
      }),
    );
    Future<void> show(String host) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UrlPreviewWidget(
              url: 'https://$host/path?private=1',
              previewService: service,
            ),
          ),
        ),
      );
      await tester.pump();
    }

    await show('old.test');
    await show('current.test');
    expect(find.text('Current'), findsOneWidget);
    old.complete(http.Response('<title>Stale</title>', 200));
    await tester.pumpAndSettle();
    expect(find.text('Stale'), findsNothing);
    expect(find.text('current.test'), findsOneWidget);
    expect(find.text('other.test'), findsNothing);
    expect(find.textContaining('private'), findsNothing);
  });

  test('preview and summary stay on the selected URL', () async {
    final redirects = <bool>[];
    final service = UrlPreviewService(
      clientFactory: () => MockClient((req) async {
        redirects.add(req.followRedirects);
        return http.Response(
          '<title>News</title><meta property="og:image" content="https://other.test/image.png">',
          200,
        );
      }),
    );
    final preview = await service.getPreview('https://current.test/path');
    await service.getPageTextContent('https://current.test/path');
    expect(redirects, [false, false]);
    expect(preview, isNotNull);
    expect(preview!.imageUrl, isNull);
  });
}
