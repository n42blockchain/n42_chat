import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart' as matrix;
import 'package:matrix/src/utils/cached_stream_controller.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/src/integration/bridge/bridge_bot_service.dart';
import 'package:n42_chat/src/integration/bridge/bridge_platform.dart';
import 'package:n42_chat/src/integration/bridge/bridge_state.dart';

class _MockClient extends Mock implements matrix.Client {}

class _MockRoom extends Mock implements matrix.Room {}

class _MockEvent extends Mock implements matrix.Event {}

void main() {
  late _MockClient client;
  late _MockRoom room;
  late BridgeBotService service;

  const roomId = '!bridge:example.com';

  setUp(() {
    client = _MockClient();
    room = _MockRoom();
    when(() => client.homeserver).thenReturn(Uri.parse('https://example.com'));
    when(() => client.getRoomById(roomId)).thenReturn(room);
    when(() => room.sendTextEvent(any())).thenAnswer((_) async => '\$event');

    service = BridgeBotService(client: client);
    service.registerManagementRoomForTest(BridgePlatform.discord, roomId);
  });

  tearDown(() async {
    await service.dispose();
  });

  test(
    'rejects a second concurrent command for the same management room',
    () async {
      final first = service.sendCommand(
        BridgePlatform.discord,
        BridgeBotCommand.status,
        timeout: const Duration(milliseconds: 300),
      );

      final second = await service.sendCommand(
        BridgePlatform.discord,
        BridgeBotCommand.login,
      );

      expect(second.isSuccess, isFalse);
      expect(second.text, contains('already in progress'));

      service.injectResponseForTest(roomId: roomId, text: 'Logged in as alice');
      final firstResponse = await first;

      expect(firstResponse.detectedStatus, BridgeConnectionStatus.connected);
      expect(firstResponse.remoteUsername, 'alice');
      verify(() => room.sendTextEvent('status')).called(1);
      verifyNever(() => room.sendTextEvent('login'));
    },
  );

  test(
    'disposing the service completes pending commands with a failure response',
    () async {
      final pending = service.sendCommand(
        BridgePlatform.discord,
        BridgeBotCommand.status,
        timeout: const Duration(seconds: 5),
      );

      await Future<void>.delayed(Duration.zero);
      await service.dispose();

      final response = await pending;
      expect(response.isSuccess, isFalse);
      expect(response.text, 'Bridge service disposed');
    },
  );

  for (final text in [
    'You are not logged in',
    'Not connected to Discord',
    'Disconnected',
  ]) {
    test('"$text" is not read as connected', () async {
      final pending = service.queryStatus(BridgePlatform.discord);
      await Future<void>.delayed(Duration.zero);
      service.injectResponseForTest(roomId: roomId, text: text);
      await pending;
      expect(
        service.getState(BridgePlatform.discord).status,
        BridgeConnectionStatus.disconnected,
      );
    });
  }

  test('a login that could not be sent fails and can be tried again', () async {
    when(() => room.sendTextEvent(any())).thenThrow(Exception('offline'));
    await expectLater(service.login(BridgePlatform.discord), throwsException);
    expect(service.getState(BridgePlatform.discord).hasError, isTrue);

    when(() => room.sendTextEvent(any())).thenAnswer((_) async => '\$event');
    final retry = service.login(BridgePlatform.discord);
    await Future<void>.delayed(Duration.zero);
    service.injectResponseForTest(roomId: roomId, text: 'Logged in as alice');
    expect((await retry).isSuccess, isTrue);
  });

  test('the login code is taken from the image the bot sends', () async {
    final timeline = CachedStreamController<matrix.Event>();
    when(() => client.onTimelineEvent).thenReturn(timeline);
    when(() => client.userID).thenReturn('@me:example.com');
    final event = _MockEvent();
    when(() => event.roomId).thenReturn(roomId);
    when(() => event.type).thenReturn('m.room.message');
    when(() => event.body).thenReturn('2@opaque-code');
    when(() => event.senderId).thenReturn('@discordbot:example.com');
    when(() => event.content)
        .thenReturn({'msgtype': 'm.image', 'url': 'mxc://example.com/code'});
    await service.startListening();
    final pending = service.loginWithQR(BridgePlatform.discord);
    await Future<void>.delayed(Duration.zero);
    timeline.add(event);
    expect((await pending).qrCodeUrl, 'mxc://example.com/code');
  });
}
