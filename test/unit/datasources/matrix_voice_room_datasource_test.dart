import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart' as matrix;
import 'package:mocktail/mocktail.dart';

import 'package:n42_chat/src/data/datasources/matrix/matrix_client_manager.dart';
import 'package:n42_chat/src/data/datasources/matrix/matrix_voice_room_datasource.dart';
import 'package:n42_chat/src/domain/entities/voice_room_entity.dart';

class _MockClientManager extends Mock implements MatrixClientManager {}

class _MockClient extends Mock implements matrix.Client {}

class _MockRoom extends Mock implements matrix.Room {}

class _MockEvent extends Mock implements matrix.Event {}

void main() {
  late _MockClient client;
  late MatrixVoiceRoomDataSource dataSource;

  const creatorId = '@alice:example.org';
  const roomId = '!voice:example.org';

  setUp(() {
    client = _MockClient();
    dataSource = MatrixVoiceRoomDataSource(
      _MockClientManager(),
      clientProvider: () => client,
    );
    when(() => client.userID).thenReturn(creatorId);
  });

  group('createVoiceRoom', () {
    test('does not include creator in initial power_levels.users', () async {
      List<matrix.StateEvent>? capturedInitialState;
      when(
        () => client.createRoom(
          name: any(named: 'name'),
          topic: any(named: 'topic'),
          creationContent: any(named: 'creationContent'),
          initialState: any(named: 'initialState'),
          preset: any(named: 'preset'),
          invite: any(named: 'invite'),
          invite3pid: any(named: 'invite3pid'),
          isDirect: any(named: 'isDirect'),
          powerLevelContentOverride: any(named: 'powerLevelContentOverride'),
          roomAliasName: any(named: 'roomAliasName'),
          roomVersion: any(named: 'roomVersion'),
          visibility: any(named: 'visibility'),
        ),
      ).thenAnswer((invocation) async {
        capturedInitialState =
            invocation.namedArguments[#initialState] as List<matrix.StateEvent>;
        return roomId;
      });

      final room = await dataSource.createVoiceRoom(
        name: '1234',
        topic: '1234',
      );

      expect(room, isNotNull);
      expect(room!.roomId, roomId);
      expect(room.name, '1234');
      expect(room.status, VoiceRoomStatus.live);
      expect(room.creatorId, creatorId);

      final powerLevels = capturedInitialState!.firstWhere(
        (event) => event.type == 'm.room.power_levels',
      );
      expect(powerLevels.content.containsKey('users'), isFalse);
      expect(powerLevels.content['events_default'], 0);
      expect(powerLevels.content['state_default'], 50);
    });
  });

  group('getActiveVoiceRooms', () {
    matrix.Event createEvent({
      required String type,
      required Map<String, Object?> content,
      String senderId = creatorId,
    }) {
      final event = _MockEvent();
      when(() => event.type).thenReturn(type);
      when(() => event.content).thenReturn(content);
      when(() => event.senderId).thenReturn(senderId);
      return event;
    }

    test('skips and ends unnamed orphan voice rooms', () async {
      final create = createEvent(
        type: 'm.room.create',
        content: {'type': 'n42.voice_room'},
      );
      final orphan = _MockRoom();
      when(() => orphan.id).thenReturn('!orphan:example.org');
      when(() => orphan.getState('m.room.create')).thenReturn(create);
      when(() => orphan.getState('m.room.name')).thenReturn(null);
      when(() => orphan.getState('m.room.canonical_alias')).thenReturn(null);

      Map<String, Object?>? capturedContent;
      when(() => client.rooms).thenReturn([orphan]);
      when(() => client.setRoomStateWithKey(any(), any(), any(), any()))
          .thenAnswer((invocation) async {
            capturedContent =
                invocation.positionalArguments[3] as Map<String, Object?>;
            return '!event:example.org';
          });

      final rooms = await dataSource.getActiveVoiceRooms();
      await dataSource.getActiveVoiceRooms();

      expect(rooms, isEmpty);
      verify(
        () => client.setRoomStateWithKey(
          '!orphan:example.org',
          'n42.voice_room',
          '',
          any(),
        ),
      ).called(1);
      expect(capturedContent?['status'], 'ended');
    });

    test('keeps named live voice rooms', () async {
      final create = createEvent(
        type: 'm.room.create',
        content: {'type': 'n42.voice_room'},
      );
      final name = createEvent(
        type: 'm.room.name',
        content: {'name': 'My Voice Room'},
      );
      final voiceState = createEvent(
        type: 'n42.voice_room',
        content: {'status': 'live'},
      );
      final validRoom = _MockRoom();
      when(() => validRoom.id).thenReturn(roomId);
      when(() => validRoom.getState('m.room.create')).thenReturn(create);
      when(() => validRoom.getState('m.room.name')).thenReturn(name);
      when(() => validRoom.getState('n42.voice_room')).thenReturn(voiceState);
      when(() => validRoom.getState('m.room.power_levels')).thenReturn(null);
      when(() => validRoom.getParticipants()).thenReturn([]);
      when(() => validRoom.topic).thenReturn('');
      when(() => validRoom.getLocalizedDisplayname())
          .thenReturn('My Voice Room');

      when(() => client.rooms).thenReturn([validRoom]);

      final rooms = await dataSource.getActiveVoiceRooms();

      expect(rooms, hasLength(1));
      expect(rooms.first.roomId, roomId);
      expect(rooms.first.name, 'My Voice Room');
    });
  });
}
