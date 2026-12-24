import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/src/integration/bridge/bridge_bot_service.dart';
import 'package:n42_chat/src/integration/bridge/bridge_manager.dart';
import 'package:n42_chat/src/integration/bridge/bridge_platform.dart';
import 'package:n42_chat/src/integration/bridge/bridge_state.dart';
import 'package:n42_chat/src/presentation/pages/bridge/bridge_detail_page.dart';
import 'package:n42_chat/src/presentation/pages/bridge/bridge_list_page.dart';

class _Service extends Mock implements BridgeBotService {}

const _discord = BridgePlatform.discord;

void main() {
  late _Service service;
  late BridgeManager manager;
  late BridgeState state;

  setUp(() {
    service = _Service();
    state = const BridgeState(
      platform: _discord,
      isAvailable: true,
      status: BridgeConnectionStatus.disconnected,
    );
    when(() => service.states).thenAnswer((_) => {_discord: state});
    when(() => service.getState(_discord)).thenAnswer((_) => state);
    when(() => service.availableBridges).thenReturn([]);
    when(() => service.stateStream).thenAnswer((_) => const Stream.empty());
    when(() => service.startListening()).thenAnswer((_) async {});
    when(() => service.discoverBridges()).thenAnswer((_) async {});
    when(() => service.dispose()).thenAnswer((_) async {});
    manager = BridgeManager.withService(service);
  });

  testWidgets('a failed discovery can be retried from the page', (
    tester,
  ) async {
    when(() => service.discoverBridges()).thenThrow(Exception('offline'));
    await tester.pumpWidget(
      MaterialApp(home: BridgeListPage(bridgeManager: manager)),
    );
    await tester.pump();
    expect(find.text('Failed to load'), findsOneWidget);
    expect(find.text('Discord'), findsNothing);

    when(() => service.discoverBridges()).thenAnswer((_) async {});
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Discord'), findsOneWidget);
    expect(find.text('Not Connected'), findsOneWidget);
    await manager.dispose();
  });

  testWidgets('an unscanned code can be checked and requested again', (
    tester,
  ) async {
    await manager.initialize();
    when(() => service.loginWithQR(_discord)).thenAnswer((_) async {
      state = state.copyWith(status: BridgeConnectionStatus.connecting);
      return const BridgeBotResponse(text: 'Scan', qrCodeUrl: 'mxc://h/code');
    });
    state = state.copyWith(status: BridgeConnectionStatus.connecting);
    await tester.pumpWidget(
      MaterialApp(
        home: BridgeDetailPage(platform: _discord, bridgeManager: manager),
      ),
    );
    expect(find.text('Connecting...'), findsOneWidget);
    expect(find.text('Refresh Status'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Scan QR Code'), findsOneWidget);
    // Without a client the image has no address: say so, no fake code.
    expect(find.textContaining('from bridge bot'), findsNothing);
    expect(find.text('Failed to load'), findsOneWidget);
    await manager.dispose();
  });
}
