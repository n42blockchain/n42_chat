import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/core/theme/app_colors.dart';
import 'package:n42_chat/src/core/theme/app_dimensions.dart';
import 'package:n42_chat/src/domain/entities/conversation_entity.dart';
import 'package:n42_chat/src/domain/repositories/chat_catch_up_repository.dart';
import 'package:n42_chat/src/presentation/blocs/chat_folder/chat_folder_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/chat_folder/chat_folder_event.dart';
import 'package:n42_chat/src/presentation/blocs/chat_folder/chat_folder_state.dart';
import 'package:n42_chat/src/presentation/blocs/conversation/conversation_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/conversation/conversation_event.dart';
import 'package:n42_chat/src/presentation/blocs/conversation/conversation_state.dart';
import 'package:n42_chat/src/presentation/blocs/story/story_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/story/story_event.dart';
import 'package:n42_chat/src/presentation/blocs/story/story_state.dart';
import 'package:n42_chat/src/presentation/pages/chat/chat_folder_management_page.dart';
import 'package:n42_chat/src/presentation/pages/conversation/conversation_list_page.dart';
import 'package:n42_chat/src/presentation/pages/conversation/conversation_tile.dart';
import 'package:n42_chat/src/presentation/pages/conversation/unread_attention_page.dart';
import 'package:n42_chat/src/presentation/widgets/common/n42_search_bar.dart';

class _MockConversationBloc
    extends MockBloc<ConversationEvent, ConversationState>
    implements ConversationBloc {}

class _MockStoryBloc extends MockBloc<StoryEvent, StoryState>
    implements StoryBloc {}

class _FakeConversationEvent extends Fake implements ConversationEvent {}

class _FakeStoryEvent extends Fake implements StoryEvent {}

ThemeData _theme(Color accent, {required bool dark}) => ThemeData(
  brightness: dark ? Brightness.dark : Brightness.light,
  scaffoldBackgroundColor: dark
      ? const Color(0xFF121318)
      : const Color(0xFFF5F6FA),
  colorScheme: dark
      ? ColorScheme.dark(primary: accent)
      : ColorScheme.light(primary: accent),
  appBarTheme: AppBarTheme(
    backgroundColor: dark ? const Color(0xFF121318) : const Color(0xFFF5F6FA),
  ),
);

Widget _app(ThemeData theme, Widget child) => MaterialApp(
  theme: theme,
  locale: const Locale('en'),
  localizationsDelegates: S.localizationsDelegates,
  supportedLocales: S.supportedLocales,
  home: child,
);

Future<void> _pump(WidgetTester tester, ThemeData theme, Widget child) async {
  tester.view.physicalSize = const Size(1080, 1920);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(_app(theme, child));
  await tester.pumpAndSettle();
}

List<BoxDecoration> _v3Cards(WidgetTester tester, {required bool dark}) =>
    tester
        .widgetList<Container>(find.byType(Container))
        .map((c) => c.decoration)
        .whereType<BoxDecoration>()
        .where(
          (d) =>
              d.color == AppColors.surfaceOf(dark) &&
              d.borderRadius == BorderRadius.circular(AppDimensions.cardRadius),
        )
        .toList();

void _expectV3Cards(List<BoxDecoration> cards, {required bool dark}) {
  expect(cards, isNotEmpty);
  for (final card in cards) {
    if (dark) {
      expect(card.border, isNotNull);
      expect(card.boxShadow, isNull);
    } else {
      expect(card.border, isNull);
      expect(card.boxShadow, isNotNull);
      expect(card.boxShadow!.single.offset, const Offset(0, 2));
      expect(card.boxShadow!.single.blurRadius, 8);
    }
  }
}

const _conversations = [
  ConversationEntity(
    id: 'pinned-room',
    name: 'Design team',
    type: ConversationType.group,
    isPinned: true,
    lastMessage: 'New design is ready',
  ),
  ConversationEntity(
    id: 'direct-room',
    name: 'Alice',
    type: ConversationType.direct,
    unreadCount: 2,
    lastMessage: 'See you tomorrow',
  ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    registerFallbackValue(_FakeConversationEvent());
    registerFallbackValue(_FakeStoryEvent());
  });

  for (final dark in [false, true]) {
    testWidgets(
      'MessagesPage follows Me template in ${dark ? 'dark' : 'light'} mode',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        const accent = Color(0xFF7C3AED);
        final conversations = _MockConversationBloc();
        final stories = _MockStoryBloc();
        when(() => conversations.state)
            .thenReturn(const ConversationState(conversations: _conversations));
        when(() => stories.state).thenReturn(const StoryState());
        getIt.registerFactory<StoryBloc>(() => stories);
        addTearDown(() => getIt.unregister<StoryBloc>());

        await _pump(
          tester,
          _theme(accent, dark: dark),
          BlocProvider<ConversationBloc>.value(
            value: conversations,
            child: const ConversationListPage(),
          ),
        );

        expect(find.text('Messages'), findsOneWidget);
        expect(find.text('Design team'), findsOneWidget);
        expect(find.text('Alice'), findsOneWidget);
        expect(find.byType(N42SearchBar), findsNothing);
        _expectV3Cards(_v3Cards(tester, dark: dark), dark: dark);

        final tiles = tester.widgetList<ConversationTile>(
          find.byType(ConversationTile),
        );
        expect(tiles, hasLength(2));
        for (final tile in tiles) {
          expect(tile.transparentBackground, isTrue);
          expect(tile.showDivider, isFalse);
        }

        final ctx = tester.element(find.text('Messages'));
        final addButton = tester.widget<IconButton>(
          find.ancestor(
            of: find.byIcon(Icons.add_circle_outline),
            matching: find.byType(IconButton),
          ),
        );
        expect((addButton.icon as Icon).color, AppColors.primaryOf(ctx));
        final searchButton = tester.widget<IconButton>(
          find.ancestor(
            of: find.byIcon(Icons.search),
            matching: find.byType(IconButton),
          ),
        );
        expect((searchButton.icon as Icon).color, AppColors.primaryOf(ctx));
      },
    );
  }

  testWidgets('Messages app bar search icon opens global search', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    const accent = Color(0xFF7C3AED);
    final conversations = _MockConversationBloc();
    final stories = _MockStoryBloc();
    when(() => conversations.state)
        .thenReturn(const ConversationState(conversations: _conversations));
    when(() => stories.state).thenReturn(const StoryState());
    getIt.registerFactory<StoryBloc>(() => stories);
    addTearDown(() => getIt.unregister<StoryBloc>());

    var searchTaps = 0;
    await _pump(
      tester,
      _theme(accent, dark: false),
      BlocProvider<ConversationBloc>.value(
        value: conversations,
        child: ConversationListPage(onSearchTap: () => searchTaps++),
      ),
    );

    expect(find.byType(N42SearchBar), findsNothing);
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    expect(searchTaps, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Conversation long-press menu uses Me icon boxes', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    const accent = Color(0xFF00B341);
    final conversations = _MockConversationBloc();
    final stories = _MockStoryBloc();
    when(() => conversations.state)
        .thenReturn(const ConversationState(conversations: _conversations));
    when(() => stories.state).thenReturn(const StoryState());
    getIt.registerFactory<StoryBloc>(() => stories);
    addTearDown(() => getIt.unregister<StoryBloc>());

    await _pump(
      tester,
      _theme(accent, dark: false),
      BlocProvider<ConversationBloc>.value(
        value: conversations,
        child: const ConversationListPage(),
      ),
    );

    await tester.longPress(find.text('Alice'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.byIcon(Icons.done_all), findsOneWidget);
    expect(find.byIcon(Icons.notifications_off), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('UnreadAttentionPage uses Me cards and accent action', (
    tester,
  ) async {
    const accent = Color(0xFF8B5CF6);
    final repo = _MockChatCatchUpRepository();
    when(
      () => repo.unreadAttention(any(), isCancelled: any(named: 'isCancelled')),
    ).thenAnswer((_) async => const UnreadAttention());
    registerFallbackValue(const UnreadAttention());

    await _pump(
      tester,
      _theme(accent, dark: false),
      UnreadAttentionPage(
        repository: repo,
        conversations: _conversations,
        onOpen: (_) {},
      ),
    );

    expect(find.text('Unread mentions and replies'), findsOneWidget);
    _expectV3Cards(_v3Cards(tester, dark: false), dark: false);
    final ctx = tester.element(find.text('Unread mentions and replies'));
    final refresh = tester.widget<IconButton>(
      find.ancestor(
        of: find.byIcon(Icons.refresh),
        matching: find.byType(IconButton),
      ),
    );
    expect((refresh.icon as Icon).color, AppColors.primaryOf(ctx));
  });

  testWidgets('ChatFolderManagementPage uses Me cards in light and dark', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    for (final dark in [false, true]) {
      final accent = dark ? const Color(0xFF00B341) : const Color(0xFF7C3AED);
      final folderBloc = _MockChatFolderBloc();
      when(() => folderBloc.state).thenReturn(const ChatFolderState());
      await _pump(
        tester,
        _theme(accent, dark: dark),
        BlocProvider<ChatFolderBloc>.value(
          value: folderBloc,
          child: const ChatFolderManagementPage(),
        ),
      );
      expect(find.text('System Folders'), findsOneWidget);
      _expectV3Cards(_v3Cards(tester, dark: dark), dark: dark);
    }
  });
}

class _MockChatCatchUpRepository extends Mock
    implements IChatCatchUpRepository {}

class _MockChatFolderBloc extends MockBloc<ChatFolderEvent, ChatFolderState>
    implements ChatFolderBloc {}
