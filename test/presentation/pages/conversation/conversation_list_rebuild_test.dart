import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/core/services/remark_service.dart';
import 'package:n42_chat/src/data/datasources/local/preferences_datasource.dart';
import 'package:n42_chat/src/domain/entities/conversation_entity.dart';
import 'package:n42_chat/src/presentation/blocs/conversation/conversation_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/conversation/conversation_event.dart';
import 'package:n42_chat/src/presentation/blocs/conversation/conversation_state.dart';
import 'package:n42_chat/src/presentation/blocs/story/story_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/story/story_event.dart';
import 'package:n42_chat/src/presentation/blocs/story/story_state.dart';
import 'package:n42_chat/src/presentation/pages/conversation/conversation_list_page.dart';
import 'package:n42_chat/src/presentation/pages/conversation/conversation_tile.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Conversations extends MockBloc<ConversationEvent, ConversationState>
    implements ConversationBloc {}

class _Stories extends MockBloc<StoryEvent, StoryState> implements StoryBloc {}

List<ConversationEntity> _rooms({int? changed}) => [
  for (var i = 0; i < 60; i++)
    ConversationEntity(
      id: '$i',
      name: 'Room $i',
      directUserId: '@u$i:hs',
      lastMessage: i == changed ? 'new text' : 'text $i',
    ),
];

void main() {
  late StreamController<ConversationState> states;
  final rebuilt = <String>[];

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await getIt.reset();
    final stories = _Stories();
    when(() => stories.state).thenReturn(const StoryState());
    getIt.registerFactory<StoryBloc>(() => stories);
    getIt.registerSingleton<PreferencesDataSource>(PreferencesDataSource());
    states = StreamController<ConversationState>.broadcast();
  });
  tearDown(() async {
    unawaited(states.close());
    await getIt.reset();
  });

  Future<void> pump(WidgetTester tester) async {
    final bloc = _Conversations();
    whenListen(
      bloc,
      states.stream,
      initialState: ConversationState(conversations: _rooms()),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: S.localizationsDelegates,
        supportedLocales: S.supportedLocales,
        home: BlocProvider<ConversationBloc>.value(
          value: bloc,
          child: const ConversationListPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    rebuilt.clear();
    debugOnRebuildDirtyWidget = (element, _) {
      final widget = element.widget;
      if (widget is ConversationTile) rebuilt.add(widget.conversation.id);
    };
  }

  testWidgets('a sync that changes one row rebuilds only that row', (
    tester,
  ) async {
    await pump(tester);
    final total = tester.widgetList(find.byType(ConversationTile)).length;
    expect(total, lessThan(30), reason: 'rows are built lazily');

    states.add(ConversationState(conversations: _rooms(changed: 2)));
    await tester.pumpAndSettle();
    final forSync = [...rebuilt];
    rebuilt.clear();
    states.add(
      ConversationState(
        conversations: _rooms(changed: 2),
        isRefreshing: true,
        totalUnreadCount: 4,
      ),
    );
    await tester.pumpAndSettle();
    final forUnrelated = [...rebuilt];
    debugOnRebuildDirtyWidget = null;

    expect(find.text('new text'), findsOneWidget);
    expect(forSync, ['2'], reason: '$total rows mounted');
    expect(forUnrelated, isEmpty, reason: '$total rows mounted');
  });

  testWidgets('a remark change still reaches its row', (tester) async {
    await pump(tester);
    await RemarkService.instance.setRemark('@u1:hs', 'Neighbour');
    await tester.pumpAndSettle();
    final forRemark = [...rebuilt];
    debugOnRebuildDirtyWidget = null;
    expect(find.text('Neighbour'), findsOneWidget);
    expect(forRemark, ['1']);
    await RemarkService.instance.setRemark('@u1:hs', '');
  });
}
