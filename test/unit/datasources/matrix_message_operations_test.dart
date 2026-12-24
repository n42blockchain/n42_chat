import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart' as matrix;
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/src/data/datasources/matrix/matrix_client_manager.dart';
import 'package:n42_chat/src/data/datasources/matrix/message/matrix_message_operations.dart';

class _MockClientManager extends Mock implements MatrixClientManager {}

class _MockClient extends Mock implements matrix.Client {}

class _MockRoom extends Mock implements matrix.Room {}

class _MockEvent extends Mock implements matrix.Event {}

void main() {
  late _MockClientManager clientManager;
  late _MockClient client;
  late MatrixMessageOperations operations;

  setUp(() {
    clientManager = _MockClientManager();
    client = _MockClient();
    operations = MatrixMessageOperations(clientManager);

    when(() => clientManager.client).thenReturn(client);
    when(() => client.userID).thenReturn('@me:server.test');
    when(
      () => client.setRoomStateWithKey(any(), any(), any(), any()),
    ).thenAnswer((_) async => 'ok');
  });

  test('serializes live location coordinates as strings for Matrix state', () async {
    await operations.updateLiveLocation(
      '!room:server.test',
      43.6532,
      -79.3832,
      5.0,
    );

    final captured = verify(
      () => client.setRoomStateWithKey(captureAny(), captureAny(), captureAny(), captureAny()),
    ).captured;
    final payload = captured[3] as Map<String, dynamic>;

    expect(captured[0], '!room:server.test');
    expect(captured[1], 'n42.live_location.update');
    expect(captured[2], '@me:server.test');
    expect(payload['latitude'], '43.653200');
    expect(payload['longitude'], '-79.383200');
    expect(payload['accuracy'], '5.00');
    expect(payload['updated_at'], isA<String>());
  });

  test('reports that stopping a live location failed', () async {
    when(
      () => client.setRoomStateWithKey(any(), any(), any(), any()),
    ).thenThrow(Exception('offline'));

    await expectLater(
      operations.stopLiveLocation('!room:server.test'),
      throwsException,
    );
  });

  group('editMessage', () {
    late _MockRoom room;
    late _MockEvent original;

    setUp(() {
      room = _MockRoom();
      original = _MockEvent();
      when(() => client.getRoomById('!room:server.test')).thenReturn(room);
      when(() => room.id).thenReturn('!room:server.test');
      when(() => room.encrypted).thenReturn(false);
      when(() => room.partial).thenReturn(false);
      when(() => room.getEventById(r'$1')).thenAnswer((_) async => original);
      when(
        () => room.sendEvent(any(), editEventId: any(named: 'editEventId')),
      ).thenAnswer((_) async => r'$2');
      when(
        () => room.sendTextEvent(any(), editEventId: any(named: 'editEventId')),
      ).thenAnswer((_) async => r'$2');
    });

    test('keeps the self-destruct marker', () async {
      when(() => original.content).thenReturn({
        'msgtype': 'm.text',
        'body': 'old',
        'n42.self_destruct': {'after': 30},
      });

      await operations.editMessage('!room:server.test', r'$1', 'new');

      final content =
          verify(
                () => room.sendEvent(captureAny(), editEventId: r'$1'),
              ).captured.single
              as Map<String, dynamic>;
      expect(content['body'], 'new');
      expect(content['n42.self_destruct'], {'after': 30});
    });

    test('sends a plain text edit for a normal message', () async {
      when(
        () => original.content,
      ).thenReturn({'msgtype': 'm.text', 'body': 'old'});

      await operations.editMessage('!room:server.test', r'$1', 'new');

      verify(() => room.sendTextEvent('new', editEventId: r'$1')).called(1);
    });
  });
}
