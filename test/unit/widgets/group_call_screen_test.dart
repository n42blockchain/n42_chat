import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:n42_chat/src/presentation/pages/call/group_call_screen.dart';
import 'package:n42_chat/src/services/voip/livekit_service.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  testWidgets('renders positioned call controls without parent data errors', (
    tester,
  ) async {
    final service = LiveKitService();

    await tester.pumpWidget(
      MaterialApp(
        home: GroupCallScreen(liveKitService: service, roomName: 'Test group'),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Test group'), findsOneWidget);
    expect(find.text('Mute'), findsOneWidget);
    expect(find.text('Leave'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('fits all group call controls on a narrow portrait screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final service = LiveKitService();
    await tester.pumpWidget(
      MaterialApp(
        home: GroupCallScreen(liveKitService: service, roomName: 'Test group'),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    final labels = <String>[
      'Mute',
      'Turn off video',
      'Share screen',
      'Chat',
      'Switch',
      'Leave',
    ];
    final labelRects = labels
        .map((label) => tester.getRect(find.text(label)))
        .toList();
    for (var index = 0; index < labelRects.length - 1; index++) {
      expect(
        labelRects[index].right,
        lessThanOrEqualTo(labelRects[index + 1].left),
      );
    }

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('restores controls without exposing hidden actions to taps', (
    tester,
  ) async {
    final service = _ConnectedCallService();
    await tester.pumpWidget(
      MaterialApp(
        home: GroupCallScreen(liveKitService: service, roomName: 'Test group'),
      ),
    );
    await tester.pump();

    expect(
      tester.getRect(find.text('Local user (Me)')).bottom,
      lessThanOrEqualTo(tester.getRect(find.byIcon(Icons.mic)).top),
    );

    await tester.pump(const Duration(seconds: 6));
    final opacityFinder = find.byType(AnimatedOpacity);
    expect(
      tester
          .widgetList<AnimatedOpacity>(opacityFinder)
          .every((widget) => widget.opacity == 0),
      isTrue,
    );
    expect(
      find.byKey(const ValueKey('group-call-controls-restore-layer')),
      findsOneWidget,
    );
    expect(
      tester
          .widgetList<IgnorePointer>(find.byType(IgnorePointer))
          .where((widget) => widget.ignoring)
          .length,
      greaterThanOrEqualTo(2),
    );

    await tester.tap(
      find.byKey(const ValueKey('group-call-controls-restore-layer')),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      tester
          .widgetList<AnimatedOpacity>(opacityFinder)
          .every((widget) => widget.opacity == 1),
      isTrue,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  group('with several participants', () {
    MeetingParticipant person(
      int i, {
      bool muted = false,
      bool share = false,
    }) => MeetingParticipant(
      id: 'p$i',
      name: 'Person $i',
      isMuted: muted,
      isVideoEnabled: false,
      isScreenSharing: share,
    );

    Future<_RoomService> open(
      WidgetTester tester,
      List<MeetingParticipant> people,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final service = _RoomService(people);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => GroupCallScreen(
                    liveKitService: service,
                    roomName: 'Test group',
                  ),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      return service;
    }

    testWidgets('every name stays inside its tile while controls show', (
      tester,
    ) async {
      await open(tester, [for (var i = 0; i < 4; i++) person(i)]);
      for (var i = 0; i < 4; i++) {
        final tile = tester.getRect(
          find.byKey(ValueKey('group-call-participant-p$i')),
        );
        final name = tester.getRect(find.text('Person $i'));
        expect(tile.contains(name.topLeft), isTrue);
        expect(tile.contains(name.bottomRight), isTrue);
      }
    });

    testWidgets('a 60 person call only builds the visible tiles', (
      tester,
    ) async {
      await open(tester, [for (var i = 0; i < 60; i++) person(i)]);
      expect(find.textContaining('Person').evaluate().length, lessThan(40));
      await tester.drag(find.byType(GridView), const Offset(0, -5000));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Person 59'), findsOneWidget);
    });

    testWidgets('the focused participant shows live state', (tester) async {
      final service = await open(tester, [person(0), person(1)]);
      await tester.tap(find.byTooltip('Focus view'));
      await tester.pump();
      expect(find.byIcon(Icons.mic_off), findsNothing);

      service.onParticipantsChanged!([person(0, muted: true), person(1)]);
      await tester.pump();
      expect(find.byIcon(Icons.mic_off), findsOneWidget);
    });

    testWidgets('screen sharing lays out and names the sharer', (tester) async {
      await open(tester, [person(0, share: true), person(1)]);
      expect(tester.takeException(), isNull);
      expect(find.text('Person 0 is sharing screen'), findsOneWidget);
    });

    testWidgets('a drop with a dialog open closes the call page', (
      tester,
    ) async {
      final service = await open(tester, [person(0)]);
      await tester.tap(find.text('Leave'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(AlertDialog), findsOneWidget);

      service.onStateChanged!(MeetingState.disconnected);
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(GroupCallScreen), findsNothing);
    });

    testWidgets('controls can be activated by a screen reader', (tester) async {
      final handle = tester.ensureSemantics();
      await open(tester, [person(0)]);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Mute')),
        isSemantics(isButton: true, hasTapAction: true, label: 'Mute'),
      );
      handle.dispose();
    });
  });
}

class _ConnectedCallService extends LiveKitService {
  @override
  MeetingState get state => MeetingState.connected;

  @override
  List<MeetingParticipant> get participants => [
    MeetingParticipant(id: 'local-user', name: 'Local user', isLocal: true),
  ];
}

class _RoomService extends LiveKitService {
  _RoomService(this._people);

  final List<MeetingParticipant> _people;

  @override
  MeetingState get state => MeetingState.connected;

  @override
  List<MeetingParticipant> get participants => _people;
}
