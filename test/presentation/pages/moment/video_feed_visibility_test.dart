// ignore_for_file: depend_on_referenced_packages
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/domain/entities/moment_entity.dart';
import 'package:n42_chat/src/domain/repositories/moment_repository.dart';
import 'package:n42_chat/src/presentation/pages/moment/video_feed_page.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

class _Repository extends Mock implements IMomentRepository {}

class _Video extends VideoPlayerPlatform {
  final calls = <String>[];
  @override
  Future<void> init() async {}
  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async => 1;
  @override
  Stream<VideoEvent> videoEventsFor(int playerId) => Stream.value(
    VideoEvent(
      eventType: VideoEventType.initialized,
      duration: const Duration(seconds: 20),
      size: const Size(9, 16),
    ),
  );
  @override
  Future<void> setLooping(int playerId, bool looping) async {}
  @override
  Future<void> play(int playerId) async => calls.add('play');
  @override
  Future<void> pause(int playerId) async => calls.add('pause');
  @override
  Future<void> setVolume(int playerId, double volume) async {}
  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}
  @override
  Future<Duration> getPosition(int playerId) async => Duration.zero;
  @override
  Future<void> dispose(int playerId) async {}
  @override
  Widget buildViewWithOptions(VideoViewOptions options) => const SizedBox();
}

void main() {
  late _Repository repo;
  late _Video video;

  setUp(() async {
    await getIt.reset();
    repo = _Repository();
    video = _Video();
    VideoPlayerPlatform.instance = video;
    when(repo.watchMoments).thenAnswer((_) => const Stream.empty());
    getIt.registerSingleton<IMomentRepository>(repo);
  });
  tearDown(getIt.reset);

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: S.localizationsDelegates,
        supportedLocales: S.supportedLocales,
        locale: Locale('en'),
        home: VideoFeedPage(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('playback stops while another page covers the feed', (
    tester,
  ) async {
    when(() => repo.getMoments(limit: 50)).thenAnswer(
      (_) async => [
        MomentEntity(
          id: 'v',
          userId: 'a',
          userName: 'Alice',
          timestamp: DateTime(2026),
          media: const [
            MomentMedia(
              url: 'https://x/v.mp4',
              httpUrl: 'https://x/v.mp4',
              type: MomentMediaType.video,
            ),
          ],
        ),
      ],
    );
    await pump(tester);
    expect(video.calls.last, 'play');

    final navigator = tester.state<NavigatorState>(find.byType(Navigator))
      ..push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(video.calls.last, 'pause');

    navigator.pop();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(video.calls.last, 'play');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a failed load is not reported as an empty feed', (tester) async {
    when(() => repo.getMoments(limit: 50)).thenThrow(Exception('offline'));
    await pump(tester);
    final l10n = S.of(tester.element(find.byType(VideoFeedPage)))!;
    expect(find.text(l10n.ui3MomentNoVideos), findsNothing);
    expect(find.text(l10n.commonRetry), findsOneWidget);
  });
}
