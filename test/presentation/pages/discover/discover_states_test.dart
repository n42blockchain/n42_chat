import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/domain/entities/social/social_profile.dart';
import 'package:n42_chat/src/domain/entities/social/social_recommendation.dart';
import 'package:n42_chat/src/domain/entities/story_entity.dart';
import 'package:n42_chat/src/domain/repositories/story_repository.dart';
import 'package:n42_chat/src/presentation/blocs/social/social_graph_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/social/social_graph_event.dart';
import 'package:n42_chat/src/presentation/blocs/social/social_graph_state.dart';
import 'package:n42_chat/src/presentation/pages/discover/listen_page.dart';
import 'package:n42_chat/src/presentation/pages/social/social_graph_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Stories extends Mock implements IStoryRepository {}

class _Player extends Mock implements AudioPlayer {}

class _Graph extends Mock implements SocialGraphBloc {}

class _GraphEvent extends Fake implements SocialGraphEvent {}

Widget _app(Widget child) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: S.localizationsDelegates,
  supportedLocales: S.supportedLocales,
  home: child,
);

void main() {
  late _Stories stories;
  late _Player player;

  setUpAll(() => registerFallbackValue(_GraphEvent()));
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    stories = _Stories();
    player = _Player();
    when(() => player.onPositionChanged)
        .thenAnswer((_) => const Stream.empty());
    when(() => player.onDurationChanged)
        .thenAnswer((_) => const Stream.empty());
    when(() => player.onPlayerComplete).thenAnswer((_) => const Stream.empty());
    when(player.dispose).thenAnswer((_) async {});
    when(player.resume).thenAnswer((_) async {});
    when(stories.watchStories).thenAnswer((_) => const Stream.empty());
  });

  Widget listen() =>
      _app(ListenPage(storyRepository: stories, audioPlayer: player));

  testWidgets('a failed load is not reported as an empty library', (
    tester,
  ) async {
    when(stories.getStories).thenThrow(Exception('offline'));
    await tester.pumpWidget(listen());
    await tester.pumpAndSettle();
    expect(find.text('No music Stories yet'), findsNothing);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('tapping a track that failed to load never shows it playing', (
    tester,
  ) async {
    final now = DateTime.now();
    final story = StoryEntity(
      id: 's',
      eventId: 's',
      userId: '@a:x',
      userName: 'Alice',
      createdAt: now,
      expiresAt: now.add(const Duration(hours: 1)),
      musicUrl: 'Z:/missing.mp3',
      musicTitle: 'Night Drive',
      musicArtist: 'N42',
    );
    when(stories.getStories).thenAnswer(
      (_) async => [
        UserStories(
          userId: '@a:x',
          userName: 'Alice',
          stories: [story],
          lastUpdated: now,
        ),
      ],
    );
    await tester.pumpWidget(listen());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Night Drive').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Night Drive').first);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.pause), findsNothing);
    verifyNever(player.resume);
  });

  testWidgets('leaving during the first load does not leave a listener', (
    tester,
  ) async {
    final load = Completer<List<UserStories>>();
    final feed = StreamController<List<UserStories>>();
    when(stories.getStories).thenAnswer((_) => load.future);
    when(stories.watchStories).thenAnswer((_) => feed.stream);
    await tester.pumpWidget(listen());
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    load.complete(const []);
    await tester.pump();
    expect(feed.hasListener, isFalse);
  });

  testWidgets('a failed profile offers a retry beside loaded connections', (
    tester,
  ) async {
    final bloc = _Graph();
    when(() => bloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => bloc.state).thenReturn(
      const SocialGraphState(
        profileStatus: SocialGraphStatus.error,
        profileErrorMessage: 'offline',
        recommendationsStatus: SocialGraphStatus.loaded,
        recommendations: [
          SocialRecommendation(
            profile: SocialProfile(
              address: '0xdef0000000000000000000000000000000000000',
              ensName: 'bob.eth',
            ),
            similarityScore: 0.4,
            reason: 'Same chains',
          ),
        ],
      ),
    );
    await tester.pumpWidget(
      _app(
        BlocProvider<SocialGraphBloc>.value(
          value: bloc,
          child: const SocialGraphPage(
            address: '0xabc0000000000000000000000000000000000000',
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Retry'), findsOneWidget);
  });
}
