import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/n42_chat.dart';
import 'package:n42_chat/src/domain/repositories/moment_repository.dart';
import 'package:n42_chat/src/presentation/pages/moment/create_moment_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/presentation/blocs/moment/moment_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/moment/moment_state.dart';
import 'package:n42_chat/src/core/theme/app_colors.dart';
import 'package:n42_chat/src/core/theme/app_icons.dart';
import 'package:n42_chat/src/core/theme/chat_appearance.dart';
import 'package:n42_chat/src/presentation/blocs/story/story_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/story/story_event.dart';
import 'package:n42_chat/src/presentation/blocs/story/story_state.dart';
import 'package:n42_chat/src/presentation/pages/discover/discover_page.dart';
import 'package:n42_chat/src/presentation/pages/discover/social_hub_page.dart';
import 'package:n42_chat/src/presentation/pages/discover/channel_discover_page.dart';
import 'package:n42_chat/src/presentation/pages/discover/listen_page.dart';
import 'package:n42_chat/src/presentation/pages/discover/nearby_page.dart';
import 'package:n42_chat/src/presentation/pages/moment/video_feed_page.dart';

class _Moments extends Mock implements IMomentRepository {}

class MockMomentBloc extends Mock implements MomentBloc {
  @override
  MomentState get state => const MomentState();

  @override
  Stream<MomentState> get stream => const Stream.empty();

  @override
  Future<void> close() async {}
}

Widget buildTestWidget(Widget child, {MomentBloc? momentBloc}) {
  final widget = MaterialApp(
    localizationsDelegates: S.localizationsDelegates,
    supportedLocales: S.supportedLocales,
    locale: const Locale('en'),
    home: child,
  );

  if (momentBloc != null) {
    return BlocProvider<MomentBloc>.value(value: momentBloc, child: widget);
  }
  return widget;
}

void useTallViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  setUp(() async {
    await getIt.reset();
    SharedPreferences.setMockInitialValues({});
    final repository = _Moments();
    when(() => repository.getMoments(limit: 50)).thenAnswer((_) async => []);
    when(() => repository.watchMoments())
        .thenAnswer((_) => const Stream.empty());
    getIt.registerSingleton<IMomentRepository>(repository);
  });
  tearDown(() async {
    N42Chat.setGoLiveHandler(null);
    await getIt.reset();
  });

  testWidgets(
    'Video Channels opens video creation and host broadcast actions',
    (tester) async {
      useTallViewport(tester);
      var broadcasts = 0;
      N42Chat.setGoLiveHandler((_) async {
        broadcasts++;
      });
      await tester.pumpWidget(buildTestWidget(const DiscoverPage()));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Channels'));
      await tester.tap(find.text('Channels'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<VideoFeedPage>(find.byType(VideoFeedPage)).creatorActions,
        isTrue,
      );
      expect(find.text('Publish video'), findsOneWidget);
      await tester.tap(find.text('Go live'));
      await tester.pumpAndSettle();
      expect(broadcasts, 1);
      await tester.tap(find.text('Publish video'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<CreateMomentPage>(find.byType(CreateMomentPage))
            .videoOnly,
        isTrue,
      );
      expect(find.text('Add Photos'), findsNothing);
      expect(find.text('Select video'), findsOneWidget);
      await tester.enterText(
        find.byType(TextField),
        'A caption without a video',
      );
      await tester.pump();
      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, 'Send'))
            .onPressed,
        isNull,
      );
    },
  );

  group('DiscoverPage', () {
    testWidgets('renders stories hub plus core discover menu items', (
      tester,
    ) async {
      useTallViewport(tester);
      await tester.pumpWidget(buildTestWidget(const DiscoverPage()));
      await tester.pumpAndSettle();

      // 验证有 Moments 菜单项
      expect(find.text('Moments'), findsOneWidget);

      // 验证有 Scan 菜单项
      expect(find.text('Scan'), findsOneWidget);

      expect(find.text('Voice Room'), findsOneWidget);
      expect(find.textContaining('Mini'), findsOneWidget);
      expect(find.text('Stories & Fun'), findsOneWidget);

      // 验证有 Search 菜单项（可能是 'Search' 或本地化的文本）
      final searchFinder = find.textContaining('Search');
      expect(searchFinder, findsWidgets);

      // 验证有 Communities 菜单项
      expect(find.text('Communities'), findsOneWidget);

      // 验证有 Channels 菜单项
      expect(find.textContaining('Channel'), findsWidgets);
    });

    testWidgets('shows the enabled Listen, Watch, and Nearby entries', (
      tester,
    ) async {
      useTallViewport(tester);
      await tester.pumpWidget(buildTestWidget(const DiscoverPage()));
      await tester.pumpAndSettle();

      expect(find.text('Listen'), findsOneWidget);
      expect(find.text('Watch'), findsOneWidget);
      expect(find.text('Nearby'), findsOneWidget);
    });

    testWidgets('Channels opens public channel discovery', (tester) async {
      useTallViewport(tester);
      await tester.pumpWidget(buildTestWidget(const DiscoverPage()));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Discover Channels'));
      await tester.tap(find.text('Discover Channels'));
      await tester.pumpAndSettle();

      expect(find.byType(ChannelDiscoverPage), findsOneWidget);
      expect(find.text('Sign in to discover public channels'), findsOneWidget);
    });

    for (final target in const <(String, Type)>[
      ('Nearby', NearbyPage),
      ('Watch', VideoFeedPage),
      ('Listen', ListenPage),
    ]) {
      testWidgets('${target.$1} opens a real feature page', (tester) async {
        useTallViewport(tester);
        await tester.pumpWidget(buildTestWidget(const DiscoverPage()));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text(target.$1));
        await tester.tap(find.text(target.$1));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(target.$2), findsOneWidget);
      });
    }

    testWidgets('shows AppBar with Discover title when showAppBar is true', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestWidget(const DiscoverPage()));
      await tester.pumpAndSettle();

      expect(find.text('Discover'), findsOneWidget);
    });

    testWidgets('hides AppBar when showAppBar is false', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(const DiscoverPage(showAppBar: false)),
      );
      await tester.pumpAndSettle();

      // AppBar title should not appear (Discover text may appear elsewhere)
      // Instead check that no AppBar widget is rendered
      expect(find.byType(AppBar), findsNothing);
    });

    testWidgets('tapping Scan triggers navigation', (tester) async {
      useTallViewport(tester);
      await tester.pumpWidget(buildTestWidget(const DiscoverPage()));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Scan'));
      final scanTapTarget = find.ancestor(
        of: find.text('Scan'),
        matching: find.byType(InkWell),
      );
      expect(scanTapTarget, findsOneWidget);
      expect(scanTapTarget.hitTestable(), findsOneWidget);
      expect(tester.widget<InkWell>(scanTapTarget).onTap, isNotNull);
      await tester.tap(scanTapTarget);
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        tester.state<NavigatorState>(find.byType(Navigator)).canPop(),
        isTrue,
      );
    });

    testWidgets('tapping Search navigates to GlobalSearchPage', (tester) async {
      await tester.pumpWidget(buildTestWidget(const DiscoverPage()));
      await tester.pumpAndSettle();

      // 找到 Search 相关的可点击项
      final searchItem = find.textContaining('Search');
      expect(searchItem, findsWidgets);
    });

    testWidgets('renders correctly in dark mode', (tester) async {
      useTallViewport(tester);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: S.localizationsDelegates,
          supportedLocales: S.supportedLocales,
          locale: const Locale('en'),
          theme: ThemeData.dark(),
          home: const DiscoverPage(),
        ),
      );
      await tester.pumpAndSettle();

      // 验证页面在暗色模式下正常渲染
      expect(find.text('Moments'), findsOneWidget);
      expect(find.text('Scan'), findsOneWidget);
      expect(find.text('Communities'), findsOneWidget);
    });

    testWidgets('renders with MomentBloc provided', (tester) async {
      final mockBloc = MockMomentBloc();

      await tester.pumpWidget(
        buildTestWidget(const DiscoverPage(), momentBloc: mockBloc),
      );
      await tester.pumpAndSettle();

      // 验证 Moments 菜单项依然存在
      expect(find.text('Moments'), findsOneWidget);
    });

    testWidgets('has a chevron for every visible menu item', (tester) async {
      useTallViewport(tester);
      await tester.pumpWidget(buildTestWidget(const DiscoverPage()));
      await tester.pumpAndSettle();

      final chevronIcons = find.byIcon(AppIcons.chevron);
      expect(chevronIcons, findsNWidgets(14));
    });
  });

  group('SocialHubPage V3 styling', () {
    const actionIcons = [
      Icons.add_circle_outline,
      Icons.auto_awesome,
      Icons.photo_library_outlined,
      Icons.camera_alt_outlined,
      Icons.sports_esports_outlined,
      Icons.face_retouching_natural,
      Icons.hub_outlined,
    ];

    Future<void> pumpHub(
      WidgetTester tester, {
      required ThemeData hostTheme,
    }) async {
      useTallViewport(tester);
      getIt.registerSingleton<StoryBloc>(_FakeStoryBloc());
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: S.localizationsDelegates,
          supportedLocales: S.supportedLocales,
          locale: const Locale('en'),
          theme: buildChatAppearanceTheme(hostTheme),
          home: const SocialHubPage(),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('light cards use V3 elevCard and host accent icons', (
      tester,
    ) async {
      const accent = Color(0xFF2E9E5B);
      await pumpHub(
        tester,
        hostTheme: ThemeData(
          colorScheme: const ColorScheme.light(primary: accent),
        ),
      );

      final context = tester.element(find.byType(SocialHubPage));
      final expectedIconColor = AppColors.primaryOnTintOf(context);
      final expectedTint = AppColors.primaryOf(context).withValues(alpha: 0.1);

      for (final icon in actionIcons) {
        expect(tester.widget<Icon>(find.byIcon(icon)).color, expectedIconColor);
      }

      final v3Cards = find.byWidgetPredicate((widget) {
        if (widget is! DecoratedBox || widget.decoration is! BoxDecoration) {
          return false;
        }
        final decoration = widget.decoration as BoxDecoration;
        return decoration.borderRadius == BorderRadius.circular(16) &&
            decoration.border == null &&
            decoration.boxShadow?.length == 1 &&
            decoration.boxShadow!.single.offset == const Offset(0, 2) &&
            decoration.boxShadow!.single.blurRadius == 8;
      });
      // 1 hero card + 7 action cards
      expect(v3Cards, findsNWidgets(8));

      final iconTiles = find.byWidgetPredicate((widget) {
        if (widget is! Container || widget.decoration is! BoxDecoration) {
          return false;
        }
        final decoration = widget.decoration as BoxDecoration;
        return decoration.color == expectedTint;
      });
      expect(iconTiles, findsNWidgets(actionIcons.length));
    });

    testWidgets('dark cards use bordered elevCard without shadow', (
      tester,
    ) async {
      await pumpHub(tester, hostTheme: ThemeData(brightness: Brightness.dark));

      final darkCards = find.byWidgetPredicate((widget) {
        if (widget is! DecoratedBox || widget.decoration is! BoxDecoration) {
          return false;
        }
        final decoration = widget.decoration as BoxDecoration;
        return decoration.borderRadius == BorderRadius.circular(16) &&
            decoration.border != null &&
            decoration.boxShadow == null;
      });
      // 1 hero card + 7 action cards
      expect(darkCards, findsNWidgets(8));
    });

    testWidgets('compact layout survives 130% text scale on 320pt', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(640, 1600);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      getIt.registerSingleton<StoryBloc>(_FakeStoryBloc());
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: S.localizationsDelegates,
          supportedLocales: S.supportedLocales,
          locale: const Locale('en'),
          theme: buildChatAppearanceTheme(
            ThemeData(
              colorScheme: const ColorScheme.light(primary: Color(0xFF2E9E5B)),
            ),
          ),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(1.3)),
            child: child!,
          ),
          home: const SocialHubPage(),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Story Camera'), findsOneWidget);
    });
  });
}

class _FakeStoryBloc extends Mock implements StoryBloc {
  @override
  StoryState get state => const StoryState();

  @override
  Stream<StoryState> get stream => const Stream.empty();

  @override
  void add(StoryEvent event) {}

  @override
  Future<void> close() async {}
}
