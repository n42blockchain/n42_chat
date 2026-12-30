import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart' as matrix;
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/src/data/datasources/matrix/matrix_client_manager.dart';
import 'package:n42_chat/src/data/datasources/matrix/matrix_search_datasource.dart';

class _MockMatrixClientManager extends Mock implements MatrixClientManager {}

class _MockClient extends Mock implements matrix.Client {}

class _MockRoom extends Mock implements matrix.Room {}

class _MockTimeline extends Mock implements matrix.Timeline {}

class _MockEvent extends Mock implements matrix.Event {}

_MockEvent _event(String id, {bool selfDestruct = false}) {
  final event = _MockEvent();
  when(() => event.eventId).thenReturn(id);
  when(() => event.type).thenReturn(matrix.EventTypes.Message);
  when(() => event.redacted).thenReturn(false);
  when(() => event.status).thenReturn(matrix.EventStatus.synced);
  when(() => event.body).thenReturn('the secret plan');
  when(() => event.originServerTs).thenReturn(DateTime(2026));
  when(() => event.content).thenReturn({
    'body': 'the secret plan',
    if (selfDestruct) 'n42.self_destruct': {'after': 10},
  });
  return event;
}

void main() {
  late _MockMatrixClientManager mockClientManager;
  late _MockClient mockClient;
  late MatrixSearchDataSource dataSource;

  setUp(() {
    mockClientManager = _MockMatrixClientManager();
    mockClient = _MockClient();

    when(() => mockClientManager.client).thenReturn(mockClient);
    dataSource = MatrixSearchDataSource(mockClientManager);
  });

  test('searchLocalConversations only returns joined direct chats', () {
    final directRoom = _MockRoom();
    final groupRoom = _MockRoom();
    final invitedDirectRoom = _MockRoom();

    when(() => directRoom.membership).thenReturn(matrix.Membership.join);
    when(() => directRoom.isDirectChat).thenReturn(true);
    when(() => directRoom.getLocalizedDisplayname()).thenReturn('Alice');
    when(() => directRoom.topic).thenReturn('1:1 chat');
    when(() => directRoom.lastEvent).thenReturn(null);

    when(() => groupRoom.membership).thenReturn(matrix.Membership.join);
    when(() => groupRoom.isDirectChat).thenReturn(false);
    when(() => groupRoom.getLocalizedDisplayname()).thenReturn('Dev Group');
    when(() => groupRoom.topic).thenReturn('Engineering');
    when(() => groupRoom.lastEvent).thenReturn(null);

    when(() => invitedDirectRoom.membership)
        .thenReturn(matrix.Membership.invite);
    when(() => invitedDirectRoom.isDirectChat).thenReturn(true);
    when(() => invitedDirectRoom.getLocalizedDisplayname()).thenReturn('Bob');
    when(() => invitedDirectRoom.topic).thenReturn('Pending');
    when(() => invitedDirectRoom.lastEvent).thenReturn(null);

    when(() => mockClient.rooms)
        .thenReturn([directRoom, groupRoom, invitedDirectRoom]);

    final directResults = dataSource.searchLocalConversations('Alice');
    final groupResults = dataSource.searchLocalConversations('Dev');

    expect(directResults, [directRoom]);
    expect(groupResults, isEmpty);
  });

  test('self-destructing messages never appear in search results', () async {
    final room = _MockRoom();
    final timeline = _MockTimeline();
    final normal = _event('normal');
    final last = _event('secret', selfDestruct: true);
    final edit = _event('edited');
    when(() => edit.content).thenReturn({
      'body': 'the secret plan',
      'm.new_content': {
        'n42.self_destruct': {'seconds': 10},
      },
    });
    when(() => mockClient.rooms).thenReturn([room]);
    when(() => mockClient.getRoomById('!r:hs')).thenReturn(room);
    when(() => room.membership).thenReturn(matrix.Membership.join);
    when(() => room.isDirectChat).thenReturn(true);
    when(() => room.getLocalizedDisplayname()).thenReturn('Alice');
    when(() => room.topic).thenReturn('');
    when(() => room.lastEvent).thenReturn(last);
    when(() => room.getTimeline()).thenAnswer((_) async => timeline);
    when(() => timeline.events).thenReturn([last, edit, normal]);
    when(
      () => timeline.requestHistory(historyCount: any(named: 'historyCount')),
    ).thenAnswer((_) async {});

    final inRoom = await dataSource.searchMessagesInRoom('!r:hs', 'secret');
    final global = await dataSource.searchMessagesGlobally('secret');

    expect(inRoom, [normal]);
    expect(global.map((result) => result.event), [normal]);
    expect(dataSource.searchLocalConversations('secret'), isEmpty);
    expect(dataSource.searchLocalConversations('alice'), [room]);
  });
}
