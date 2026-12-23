import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:n42_chat/src/presentation/widgets/chat/chat_input_bar.dart';

void main() {
  testWidgets('long press scheduling leaves text for owner acknowledgement', (
    tester,
  ) async {
    var scheduled = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatInputBar(
            showVoiceButton: false,
            showEmojiButton: false,
            onSendText: (_) {},
            onScheduledSend: (_) => scheduled++,
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'Keep until saved');
    await tester.pump();
    await tester.longPress(find.byIcon(Icons.send));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.schedule));
    await tester.pumpAndSettle();
    expect(scheduled, 1);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Keep until saved',
    );
  });

  testWidgets('窄屏输入栏把快捷回复和相机收进更多面板，输入框保持宽敞', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatInputBar(onMorePressed: () {}, onSendText: (_) {}),
        ),
      ),
    );

    // 常驻按钮仅保留语音、表情、附件/发送，避免挤压输入框。
    expect(find.byIcon(Icons.mic), findsOneWidget);
    expect(find.byIcon(Icons.emoji_emotions_outlined), findsOneWidget);
    expect(find.byIcon(Icons.attach_file), findsOneWidget);
    expect(find.byIcon(Icons.flash_on_outlined), findsNothing);
    expect(find.byIcon(Icons.camera_alt_outlined), findsNothing);

    final inputWidth = tester.getSize(find.byType(TextField)).width;
    expect(inputWidth, greaterThanOrEqualTo(200));

    final attachment = find.byKey(
      const ValueKey<String>('chat_input_attachment_toggle'),
    );
    expect(tester.getSize(attachment).width, greaterThanOrEqualTo(44));
    expect(tester.getSize(attachment).height, greaterThanOrEqualTo(44));

    await tester.enterText(find.byType(TextField), 'hello');
    await tester.pump();
    expect(find.byIcon(Icons.attach_file), findsNothing);
    expect(find.byIcon(Icons.send), findsOneWidget);
    final send = find
        .ancestor(of: find.byIcon(Icons.send), matching: find.byType(InkWell))
        .first;
    expect(tester.getSize(send).width, greaterThanOrEqualTo(44));
    expect(tester.getSize(send).height, greaterThanOrEqualTo(44));
  });

  testWidgets('附件面板打开时附件按钮切换为键盘入口', (tester) async {
    var pressed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatInputBar(
            showVoiceButton: false,
            showEmojiButton: false,
            isMorePanelOpen: true,
            onMorePressed: () => pressed = true,
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.keyboard_alt_outlined), findsOneWidget);
    expect(find.byIcon(Icons.attach_file), findsNothing);
    await tester.tap(find.byIcon(Icons.keyboard_alt_outlined));
    expect(pressed, isTrue);
  });
}
