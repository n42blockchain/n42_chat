import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/core/services/download_service.dart';
import 'package:n42_chat/src/domain/entities/message_entity.dart';
import 'package:n42_chat/src/presentation/pages/media/media_gallery_page.dart';

MessageEntity _message(int id, MessageType type, {MessageMetadata? metadata}) =>
    MessageEntity(
      id: '$id',
      roomId: '!gallery:test',
      senderId: '@alice:test',
      senderName: 'Alice',
      content: '',
      type: type,
      timestamp: DateTime(2026, 5, 1),
      metadata: metadata,
    );

class _Downloads extends Fake implements DownloadService {
  String? savePath;

  @override
  Future<String> download({
    required String url,
    required String savePath,
    String? fileName,
    Map<String, String>? headers,
    Map<String, String>? metadata,
    String? encryptKey,
    String? encryptIv,
    String? encryptSha256,
  }) async {
    this.savePath = savePath;
    throw StateError('stop here');
  }
}

Future<void> _pump(WidgetTester tester, List<MessageEntity> messages) async {
  await tester.pumpWidget(
    MaterialApp(
      home: MediaGalleryPage(
        roomName: 'Gallery',
        roomId: '!gallery:test',
        mediaMessages: messages,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  tearDown(getIt.reset);

  testWidgets('a day with 600 photos only builds the visible tiles', (
    tester,
  ) async {
    await _pump(tester, [
      for (var i = 0; i < 600; i++) _message(i, MessageType.image),
    ]);
    expect(
      find.byIcon(Icons.image, skipOffstage: false).evaluate().length,
      lessThan(40),
    );
  });

  testWidgets('"All" shows a file by name and opens it', (tester) async {
    final downloads = _Downloads();
    getIt.registerSingleton<DownloadService>(downloads);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => 'C:/docs',
        );
    await _pump(tester, [
      _message(
        1,
        MessageType.file,
        metadata: const MessageMetadata(
          fileName: r'..\../../startup/evil.zip',
          httpUrl: 'https://media.test/f',
        ),
      ),
    ]);

    await tester.tap(find.textContaining('evil.zip'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();

    // The sender-controlled name must not leave the download folder.
    expect(downloads.savePath, endsWith('/Downloads/evil.zip'));
    expect(downloads.savePath, isNot(contains('..')));
  });
}
