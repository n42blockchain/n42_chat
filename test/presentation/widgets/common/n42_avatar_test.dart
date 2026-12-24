import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:n42_chat/src/domain/entities/avatar_decoration_preset.dart';
import 'package:n42_chat/src/presentation/widgets/common/n42_avatar.dart';

void main() {
  testWidgets('renders decoration badge when preset is enabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: N42Avatar(
            name: 'Arcade',
            decorationPreset: AvatarDecorationPreset.arcade,
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.sports_esports), findsOneWidget);
  });

  testWidgets('does not render decoration badge for default preset', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: N42Avatar(name: 'Default')),
      ),
    );

    expect(find.byIcon(Icons.sports_esports), findsNothing);
    expect(find.byIcon(Icons.auto_awesome), findsNothing);
  });

  testWidgets('decodes the photo at display size, not at source size', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: N42Avatar(
            name: 'Ann',
            size: 48,
            imageUrl: 'https://hs.test/a.jpg',
          ),
        ),
      ),
    );
    final image = tester.widget<CachedNetworkImage>(
      find.byType(CachedNetworkImage),
    );
    // Twice the side keeps cover-cropped, non-square photos sharp.
    expect(image.memCacheWidth, 48 * 3 * 2);
  });
}
