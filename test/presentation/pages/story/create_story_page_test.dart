import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:material_ui/material_ui.dart' as editor_ui;
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/presentation/blocs/story/story_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/story/story_event.dart';
import 'package:n42_chat/src/presentation/blocs/story/story_state.dart';
import 'package:n42_chat/src/presentation/pages/media/media_editor_page.dart';
import 'package:n42_chat/src/presentation/pages/story/create_story_page.dart';

class MockStoryBloc extends Mock implements StoryBloc {}

class FakeStoryEvent extends Fake implements StoryEvent {}

Widget buildTestHarness(StoryBloc storyBloc) {
  return MaterialApp(
    localizationsDelegates: const [
      ...S.localizationsDelegates,
      // The photo editor is built on material_ui, which has its own.
      editor_ui.DefaultMaterialLocalizations.delegate,
    ],
    supportedLocales: S.supportedLocales,
    locale: const Locale('en'),
    home: Scaffold(
      body: Builder(
        builder: (context) {
          return TextButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => BlocProvider<StoryBloc>.value(
                    value: storyBloc,
                    child: const CreateStoryPage(),
                  ),
                ),
              );
            },
            child: const Text('Open'),
          );
        },
      ),
    ),
  );
}

void main() {
  late MockStoryBloc mockStoryBloc;

  setUpAll(() {
    registerFallbackValue(FakeStoryEvent());
  });

  setUp(() {
    mockStoryBloc = MockStoryBloc();
    when(() => mockStoryBloc.state).thenReturn(StoryState.initial());
    when(() => mockStoryBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => mockStoryBloc.add(any())).thenReturn(null);
    when(() => mockStoryBloc.close()).thenAnswer((_) async {});
  });

  testWidgets(
    'submitting a story dispatches PostStory and stays on page until bloc finishes',
    (tester) async {
      await tester.pumpWidget(buildTestHarness(mockStoryBloc));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'Hello story');
      await tester.pump();
      await tester.tap(find.text('Send'));
      await tester.pump();

      verify(
        () => mockStoryBloc.add(
          any(
            that: isA<PostStory>().having(
              (event) => event.content,
              'content',
              'Hello story',
            ),
          ),
        ),
      ).called(1);
      expect(find.byType(CreateStoryPage), findsOneWidget);
      expect(find.text('Open'), findsNothing);
    },
  );

  testWidgets('a photo picked earlier is not posted with a text story', (
    tester,
  ) async {
    ImagePickerPlatform.instance = _OnePhotoPicker();
    await tester.pumpWidget(buildTestHarness(mockStoryBloc));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Photos'));
    await tester.pump();
    await tester.tap(find.text('Tap to select an image'));
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }
    // The editor opens on top; hand its result back directly.
    if (find.byType(MediaEditorPage).evaluate().isNotEmpty) {
      Navigator.of(tester.element(find.byType(MediaEditorPage))).pop(_pixel);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.byTooltip('Remove image'), findsOneWidget);

    await tester.tap(find.text('Text'));
    await tester.pump();
    await tester.enterText(find.byType(TextField).first, 'Only words');
    await tester.pump();
    await tester.tap(find.text('Send'));
    await tester.pump();

    final posted =
        verify(() => mockStoryBloc.add(captureAny())).captured.single
            as PostStory;
    expect(posted.content, 'Only words');
    expect(posted.media, isEmpty);
  });
}

final _pixel = base64Decode(
  'R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7',
);

class _OnePhotoPicker extends ImagePickerPlatform {
  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async => XFile.fromData(_pixel, name: 'photo.gif', path: 'photo.gif');
}
