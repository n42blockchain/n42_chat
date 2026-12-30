import 'dart:async';

import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/domain/repositories/story_repository.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart' show Client;
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/domain/entities/story_entity.dart';
import 'package:n42_chat/src/core/utils/story_image_provider.dart';
import 'package:n42_chat/src/presentation/pages/story/story_viewer_page.dart';

StoryEntity makeStory(String id) {
  final createdAt = DateTime(2025, 6, 1, 12);
  return StoryEntity(
    id: id,
    eventId: '\$$id:event',
    userId: '@alice:server',
    userName: 'Alice',
    content: 'Story $id',
    createdAt: createdAt,
    expiresAt: createdAt.add(const Duration(hours: 24)),
    backgroundColor: Colors.blue.toARGB32(),
    textColor: Colors.white.toARGB32(),
  );
}

class _StoryRepository extends Mock implements IStoryRepository {}

class _Client extends Mock implements Client {}

void main() {
  testWidgets('revoked status disappears from an already-open viewer', (
    tester,
  ) async {
    final changes = StreamController<List<UserStories>>.broadcast();
    final repository = _StoryRepository();
    when(() => repository.watchStories()).thenAnswer((_) => changes.stream);
    getIt.registerSingleton<IStoryRepository>(repository);
    addTearDown(() async {
      await changes.close();
      await getIt.unregister<IStoryRepository>();
    });
    final group = UserStories(
      userId: '@alice:server',
      userName: 'Alice',
      stories: [makeStory('private')],
      lastUpdated: DateTime.now(),
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: S.localizationsDelegates,
        supportedLocales: S.supportedLocales,
        home: StoryViewerPage(allUserStories: [group]),
      ),
    );
    await tester.pump();
    expect(find.text('Story private'), findsOneWidget);
    changes.add([]);
    await tester.pump();
    expect(find.text('Story private'), findsNothing);
    expect(find.text('Failed to load'), findsOneWidget);
  });

  testWidgets('onStoryViewed receives the actual currently visible story', (
    tester,
  ) async {
    final viewedStoryIds = <String>[];
    final userStories = UserStories(
      userId: '@alice:server',
      userName: 'Alice',
      stories: [makeStory('story-1'), makeStory('story-2')],
      lastUpdated: DateTime(2025, 6, 1, 12),
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: S.localizationsDelegates,
        supportedLocales: S.supportedLocales,
        locale: const Locale('en'),
        home: StoryViewerPage(
          allUserStories: [userStories],
          onStoryViewed: (story) => viewedStoryIds.add(story.id),
          currentUserId: '@bob:server',
        ),
      ),
    );
    await tester.pump();

    expect(viewedStoryIds, ['story-1']);

    await tester.tapAt(const Offset(700, 300));
    await tester.pump();

    expect(viewedStoryIds, ['story-1', 'story-2']);
  });

  testWidgets('failed story reply keeps draft text', (tester) async {
    final userStories = UserStories(
      userId: '@alice:server',
      userName: 'Alice',
      stories: [makeStory('story-1')],
      lastUpdated: DateTime(2025, 6, 1, 12),
    );
    final replyCalls = <String>[];

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: S.localizationsDelegates,
        supportedLocales: S.supportedLocales,
        locale: const Locale('en'),
        home: StoryViewerPage(
          allUserStories: [userStories],
          currentUserId: '@bob:server',
          onReply: (userId, storyId, message) async {
            replyCalls.add('$userId|$storyId|$message');
            return false;
          },
        ),
      ),
    );
    await tester.pump();

    final replyField = find.byType(TextField, skipOffstage: false);
    final sendButton = find.byIcon(Icons.send, skipOffstage: false);

    await tester.enterText(replyField, 'keep this');
    await tester.tap(sendButton);
    await tester.pump();

    expect(replyCalls, ['@alice:server|story-1|keep this']);
    final textField = tester.widget<TextField>(replyField);
    expect(textField.controller?.text, 'keep this');
  });

  testWidgets('successful story reply clears draft text', (tester) async {
    final userStories = UserStories(
      userId: '@alice:server',
      userName: 'Alice',
      stories: [makeStory('story-1')],
      lastUpdated: DateTime(2025, 6, 1, 12),
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: S.localizationsDelegates,
        supportedLocales: S.supportedLocales,
        locale: const Locale('en'),
        home: StoryViewerPage(
          allUserStories: [userStories],
          currentUserId: '@bob:server',
          onReply: (userId, storyId, message) async => true,
        ),
      ),
    );
    await tester.pump();

    final replyField = find.byType(TextField, skipOffstage: false);
    final sendButton = find.byIcon(Icons.send, skipOffstage: false);

    await tester.enterText(replyField, 'clear this');
    await tester.tap(sendButton);
    await tester.pump();

    final textField = tester.widget<TextField>(replyField);
    expect(textField.controller?.text, isEmpty);
  });

  testWidgets('my story delete action calls callback and closes viewer', (
    tester,
  ) async {
    final deleteCalls = <String>[];
    final userStories = UserStories(
      userId: '@alice:server',
      userName: 'Alice',
      stories: [makeStory('story-1')],
      lastUpdated: DateTime(2025, 6, 1, 12),
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: S.localizationsDelegates,
        supportedLocales: S.supportedLocales,
        locale: const Locale('en'),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => StoryViewerPage(
                      allUserStories: [userStories],
                      currentUserId: '@alice:server',
                      onDeleteStory: (story) async {
                        deleteCalls.add(story.id);
                        return true;
                      },
                    ),
                  ),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pump(const Duration(milliseconds: 250));

    final deleteButton = find.byKey(
      const Key('story_delete_button'),
      skipOffstage: false,
    );
    expect(deleteButton, findsOneWidget);

    tester.widget<IconButton>(deleteButton).onPressed!.call();
    await tester.pump();
    await tester.tap(find.byKey(const Key('story_delete_confirm_button')));
    await tester.pump(const Duration(milliseconds: 250));

    expect(deleteCalls, ['story-1']);
    expect(find.text('Open'), findsOneWidget);
  });

  Future<void> openViewer(
    WidgetTester tester,
    List<StoryEntity> stories,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: S.localizationsDelegates,
        supportedLocales: S.supportedLocales,
        locale: const Locale('en'),
        home: StoryViewerPage(
          allUserStories: [
            UserStories(
              userId: '@alice:server',
              userName: 'Alice',
              stories: stories,
              lastUpdated: DateTime(2025, 6, 1, 12),
            ),
          ],
          currentUserId: '@bob:server',
          onReply: (_, _, _) async => true,
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('the story waits while a reply is being typed', (tester) async {
    await openViewer(tester, [makeStory('one'), makeStory('two')]);
    await tester.enterText(find.byType(TextField), 'half a thought');
    await tester.pump();
    await tester.pump(const Duration(seconds: 6));
    await tester.pump();

    expect(find.text('Story one'), findsOneWidget);
    expect(find.text('half a thought'), findsOneWidget);
  });

  testWidgets('untouched stories still advance on their own', (tester) async {
    await openViewer(tester, [makeStory('one'), makeStory('two')]);
    await tester.pump(const Duration(seconds: 6));
    await tester.pump();
    expect(find.text('Story two'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a story revoked in the background is not shown later', (
    tester,
  ) async {
    final changes = StreamController<List<UserStories>>.broadcast();
    final repository = _StoryRepository();
    when(() => repository.watchStories()).thenAnswer((_) => changes.stream);
    getIt.registerSingleton<IStoryRepository>(repository);
    addTearDown(() async {
      await changes.close();
      await getIt.unregister<IStoryRepository>();
    });
    await openViewer(tester, [makeStory('one'), makeStory('two')]);
    changes.add([
      UserStories(
        userId: '@alice:server',
        userName: 'Alice',
        stories: [makeStory('one')],
        lastUpdated: DateTime(2025, 6, 1, 12),
      ),
    ]);
    await tester.pump();
    expect(find.text('Story one'), findsOneWidget);

    await tester.tapAt(const Offset(700, 300));
    await tester.pump();
    expect(find.text('Story two'), findsNothing);
    expect(find.text('Failed to load'), findsOneWidget);
  });

  testWidgets('the caption of a photo story is shown', (tester) async {
    await openViewer(tester, [
      makeStory('photo').copyWith(
        content: 'Sunset at the pier',
        media: const [StoryMedia(type: StoryMediaType.image, url: '')],
      ),
    ]);
    expect(find.text('Sunset at the pier'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('the access token only goes to our own homeserver', () {
    final client = _Client();
    when(() => client.homeserver).thenReturn(Uri.parse('https://home.test'));
    when(() => client.accessToken).thenReturn('secret');
    Map<String, String>? headers(String url) =>
        ((storyImageProvider(url, client: client, decodeSide: 100)!
                        as ResizeImage)
                    .imageProvider
                as CachedNetworkImageProvider)
            .headers;

    expect(headers('https://evil.test/pixel.jpg'), isEmpty);
    expect(headers('https://home.test/media/1'), {
      'Authorization': 'Bearer secret',
    });
  });
}
