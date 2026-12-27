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

class MockStorageDataSource extends Mock implements PreferencesDataSource {}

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
}
