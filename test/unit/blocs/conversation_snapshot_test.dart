import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/src/data/datasources/local/preferences_datasource.dart';
import 'package:n42_chat/src/domain/entities/conversation_entity.dart';
import 'package:n42_chat/src/domain/repositories/conversation_repository.dart';
import 'package:n42_chat/src/presentation/blocs/conversation/conversation_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/conversation/conversation_event.dart';

class MockConversationRepository extends Mock
    implements IConversationRepository {}

class MockStorageDataSource extends Mock implements PreferencesDataSource {
  MockStorageDataSource() {
    when(() => getHiddenChatIdsStrict()).thenAnswer((_) async => <String>{});
  }
}

void main() {
  for (final refresh in [false, true]) {
    for (final failed in [false, true]) {
      test(
        'preserve latest stream on refresh=$refresh failed=$failed',
        () async {
          final repo = MockConversationRepository();
          final start = Completer<void>();
          final old = Completer<List<ConversationEntity>>();
          final live = StreamController<List<ConversationEntity>>();
          final sub = Completer<void>();
          live.onListen = () => sub.complete();
          when(() => repo.watchConversations()).thenAnswer((_) => live.stream);
          when(() => repo.getConversations()).thenAnswer((_) {
            start.complete();
            return old.future;
          });
          when(() => repo.getTotalUnreadCount()).thenAnswer((_) async => 1);
          final bloc = ConversationBloc(
            conversationRepository: repo,
            storageDataSource: MockStorageDataSource(),
          );
          addTearDown(() async {
            await bloc.close();
            await live.close();
          });
          bloc.add(const SubscribeConversations());
          await sub.future;
          if (refresh) {
            bloc.add(const RefreshConversations());
          } else {
            bloc.add(const LoadConversations());
          }
          await start.future;
          final first = bloc.stream.firstWhere((s) => s.totalUnreadCount == 2);
          live.add([
            const ConversationEntity(
              id: '!r:test',
              name: 'latest',
              unreadCount: 2,
            ),
          ]);
          await first;
          final done = bloc.stream.firstWhere(
            (s) => refresh ? !s.isRefreshing : !s.isLoading,
          );
          if (failed) {
            old.completeError(StateError('stale'));
          } else {
            old.complete([
              const ConversationEntity(
                id: '!r:test',
                name: 'old',
                unreadCount: 1,
              ),
            ]);
          }
          final s = await done;
          expect(s.error, isNull);
          expect(
            [s.conversations.single.name, s.totalUnreadCount],
            ['latest', 2],
          );
        },
      );
    }
  }
  group('snapshot ordering', () {
    const room = ConversationEntity(
      id: '!r:test',
      name: 'room',
      unreadCount: 3,
    );
    late MockConversationRepository repo;
    late ConversationBloc bloc;
    setUp(() {
      repo = MockConversationRepository();
      bloc = ConversationBloc(
        conversationRepository: repo,
        storageDataSource: MockStorageDataSource(),
      );
      when(() => repo.getTotalUnreadCount()).thenAnswer((_) async => 7);
    });
    tearDown(() => bloc.close());

    test(
      'overlapping refreshes keep the newest snapshot and its count',
      () async {
        final old = Completer<List<ConversationEntity>>();
        var reads = 0;
        when(() => repo.getConversations())
            .thenAnswer((_) async => ++reads == 1 ? old.future : [room]);
        bloc.add(const RefreshConversations());
        await bloc.stream.firstWhere((s) => s.isRefreshing);
        bloc.add(const RefreshConversations());
        await bloc.stream.firstWhere((s) => !s.isRefreshing);
        old.complete([]);
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.conversations, [room]);
        expect(bloc.state.totalUnreadCount, 3);
      },
    );

    for (final delete in [true, false]) {
      test(
        'pending refresh cannot undo ${delete ? "delete" : "mark read"}',
        () async {
          bloc.add(const ConversationsUpdated([room]));
          await bloc.stream.first;
          final old = Completer<List<ConversationEntity>>();
          when(() => repo.getConversations()).thenAnswer((_) => old.future);
          when(() => repo.deleteConversation(room.id)).thenAnswer((_) async {});
          when(() => repo.markAsRead(room.id)).thenAnswer((_) async {});
          bloc.add(const RefreshConversations());
          await bloc.stream.firstWhere((s) => s.isRefreshing);
          bloc.add(
            delete
                ? DeleteConversation(room.id)
                : MarkConversationAsRead(room.id),
          );
          final changed = await bloc.stream.first;
          old.complete([room]);
          await Future<void>.delayed(Duration.zero);
          expect(changed.totalUnreadCount, 0);
          expect(changed.normalConversations, changed.conversations);
          expect(bloc.state.conversations, changed.conversations);
          expect(bloc.state.isRefreshing, isFalse);
        },
      );
    }

    test('a late read acknowledgment preserves a newer unread event', () async {
      final ack = Completer<void>();
      final started = Completer<void>();
      when(() => repo.markAsRead(room.id)).thenAnswer((_) {
        started.complete();
        return ack.future;
      });
      bloc.add(const ConversationsUpdated([room]));
      await bloc.stream.first;
      bloc.add(MarkConversationAsRead(room.id));
      await started.future;
      bloc.add(ConversationsUpdated([room.copyWith(unreadCount: 4)]));
      await bloc.stream.first;
      ack.complete();
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.totalUnreadCount, 4);
    });
  });
  group('hidden room snapshots', () {
    const room = ConversationEntity(id: '!private:test', name: 'hidden');
    late MockConversationRepository repo;
    late MockStorageDataSource prefs;
    late ConversationBloc bloc;
    setUp(() {
      repo = MockConversationRepository();
      prefs = MockStorageDataSource();
      when(() => prefs.getHiddenChatIdsStrict())
          .thenAnswer((_) async => {room.id});
      when(() => repo.getConversations()).thenAnswer((_) async => [room]);
      when(() => repo.searchConversations('hidden'))
          .thenAnswer((_) async => [room]);
      bloc = ConversationBloc(
        conversationRepository: repo,
        storageDataSource: prefs,
      );
    });
    tearDown(() => bloc.close());
    for (final event in const <ConversationEvent>[
      LoadConversations(),
      RefreshConversations(),
      ConversationsUpdated([room]),
    ]) {
      test('keeps hidden rooms out of ${event.runtimeType}', () async {
        bloc.add(event);
        final s = await bloc.stream.firstWhere(
          (s) => s.conversations.isNotEmpty,
        );
        expect(s.normalConversations, isEmpty);
        expect(s.hiddenConversations.single.id, room.id);
      });
    }
    test('search excludes hidden rooms', () async {
      bloc.add(const SearchConversations('hidden'));
      final s = await bloc.stream.firstWhere(
        (s) => s.filteredConversations != null,
      );
      expect(s.filteredConversations, isEmpty);
    });
    test(
      'unreadable visibility settings never publish unfiltered data',
      () async {
        when(() => prefs.getHiddenChatIdsStrict())
            .thenThrow(const FormatException('invalid'));
        bloc.add(const LoadConversations());
        final s = await bloc.stream.firstWhere((s) => !s.isLoading);
        expect(s.conversations, isEmpty);
        expect(s.error, isNotNull);
      },
    );
  });
  test(
    'unsubscribe drops pending stream work before a new subscription',
    () async {
      final repo = MockConversationRepository();
      final prefs = MockStorageDataSource();
      final live = StreamController<List<ConversationEntity>>();
      final started = Completer<void>();
      final ready = Completer<void>();
      final cancelled = Completer<void>();
      final hidden = Completer<Set<String>>();
      live.onListen = () => ready.complete();
      live.onCancel = () => cancelled.complete();
      when(() => repo.watchConversations()).thenAnswer((_) => live.stream);
      when(() => prefs.getHiddenChatIdsStrict()).thenAnswer((_) {
        started.complete();
        return hidden.future;
      });
      final bloc = ConversationBloc(
        conversationRepository: repo,
        storageDataSource: prefs,
      );
      addTearDown(bloc.close);
      addTearDown(live.close);
      bloc.add(const SubscribeConversations());
      await ready.future;
      live.add([const ConversationEntity(id: '!old:test', name: 'old')]);
      await started.future;
      bloc.add(const UnsubscribeConversations());
      await cancelled.future;
      hidden.complete({});
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.conversations, isEmpty);
    },
  );
}
