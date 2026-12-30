import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart' show Client;
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/data/datasources/matrix/matrix_client_manager.dart';
import 'package:n42_chat/src/presentation/pages/chat/viewers/video_player_page.dart';
import 'package:n42_chat/src/presentation/pages/media/media_preview_page.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

class _Manager extends Fake implements MatrixClientManager {
  @override
  Client? get client => null;
}

/// Each player stays loading until the test completes [ready].
class _Player extends VideoPlayerPlatform {
  final created = <String>[];
  final ready = <int, StreamController<VideoEvent>>{};
  final playing = <int>{};
  final disposed = <int>{};

  @override
  Future<void> init() async {}

  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async {
    created.add(options.dataSource.uri ?? '');
    final id = created.length;
    ready[id] = StreamController<VideoEvent>();
    return id;
  }

  void finishLoading(int id) => ready[id]!.add(
    VideoEvent(
      eventType: VideoEventType.initialized,
      duration: const Duration(seconds: 10),
      size: const Size(100, 100),
    ),
  );

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) => ready[playerId]!.stream;
  @override
  Future<void> play(int playerId) async => playing.add(playerId);
  @override
  Future<void> pause(int playerId) async => playing.remove(playerId);
  @override
  Future<void> dispose(int playerId) async {
    playing.remove(playerId);
    disposed.add(playerId);
  }

  @override
  Future<void> setLooping(int playerId, bool looping) async {}
  @override
  Future<void> setVolume(int playerId, double volume) async {}
  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}
  @override
  Future<void> seekTo(int playerId, Duration position) async {}
  @override
  Future<Duration> getPosition(int playerId) async => Duration.zero;
  @override
  Widget buildViewWithOptions(VideoViewOptions options) =>
      const SizedBox.expand();
}

/// Stream cancellation completes outside the fake clock.
Future<void> _settleAsync(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  late _Player player;

  setUp(() async {
    await getIt.reset();
    getIt.registerSingleton<MatrixClientManager>(_Manager());
    VideoPlayerPlatform.instance = player = _Player();
  });
  tearDown(getIt.reset);

  testWidgets('leaving after a failed load does not throw', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: VideoPlayerPage(videoUrl: '')),
    );
    await tester.pump();
    expect(find.text('Retry'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });

  testWidgets('a video closed while loading never starts to play', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: VideoPlayerPage(videoUrl: 'https://media.test/a.mp4'),
      ),
    );
    await tester.pump();
    expect(player.created, hasLength(1));

    await tester.pumpWidget(const SizedBox.shrink());
    player.finishLoading(1);
    await _settleAsync(tester);

    expect(tester.takeException(), isNull);
    expect(player.playing, isEmpty);
    expect(player.disposed, {1});
  });

  testWidgets('preview: a slow first video does not play over the second', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaPreviewPage(
          items: [
            MediaItem(url: 'https://media.test/a.mp4', isVideo: true),
            MediaItem(url: 'https://media.test/b.mp4', isVideo: true),
          ],
        ),
      ),
    );
    await tester.pump();
    await tester.drag(find.byType(PageView), const Offset(-700, 0));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(player.created, hasLength(2));

    player.finishLoading(2);
    await tester.pump();
    player.finishLoading(1);
    await _settleAsync(tester);

    expect(player.playing, {2});
    expect(player.disposed, contains(1));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('preview: a failed video explains itself and can be retried', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaPreviewPage(
          items: [MediaItem(url: 'https://media.test/a.mp4', isVideo: true)],
        ),
      ),
    );
    await tester.pump();
    player.ready[1]!.addError(PlatformException(code: 'boom', message: 'boom'));
    await _settleAsync(tester);

    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.tap(find.text('Retry'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(player.created, hasLength(2));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('preview offers no actions that do nothing', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaPreviewPage(
          items: [MediaItem(url: 'https://media.test/a.jpg')],
        ),
      ),
    );
    expect(find.byTooltip('Download'), findsNothing);
    expect(find.byTooltip('Forward'), findsNothing);
  });
}
