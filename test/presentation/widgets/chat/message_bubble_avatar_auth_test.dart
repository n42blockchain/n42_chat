import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:n42_chat/src/presentation/widgets/chat/message_bubble.dart';
import 'package:n42_chat/src/presentation/widgets/common/n42_avatar.dart';

void main() {
  // The bubble used to build its own request and sent the access token to
  // whatever host the avatar pointed at. N42Avatar takes its headers from
  // MatrixUtils.buildAuthenticatedMediaHeaders, whose same-origin rule is
  // covered by matrix_utils_test.dart.
  testWidgets('the sender avatar is loaded by N42Avatar only', (tester) async {
    const url = 'https://other.test/a.jpg';
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MessageBubble(
            isSelf: false,
            avatarUrl: url,
            avatarName: 'Ann',
            child: Text('Hi'),
          ),
        ),
      ),
    );
    expect(tester.widget<N42Avatar>(find.byType(N42Avatar)).imageUrl, url);
  });
}
