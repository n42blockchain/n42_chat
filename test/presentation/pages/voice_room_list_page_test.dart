import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/domain/entities/voice_room_entity.dart';
import 'package:n42_chat/src/domain/repositories/voice_room_repository.dart';
import 'package:n42_chat/src/presentation/pages/voice_room/voice_room_list_page.dart';
import 'package:n42_chat/src/presentation/pages/voice_room/voice_room_page.dart';
import 'package:n42_chat/src/services/voip/voice_room_service.dart';

class MockVoiceRoomRepository extends Mock implements IVoiceRoomRepository {}

class MockVoiceRoomService extends Mock implements VoiceRoomService {}

VoiceRoomEntity _makeRoom({
  String roomId = '!voice:server',
  String name = 'Room',
}) {
  return VoiceRoomEntity(
    roomId: roomId,
    name: name,
    creatorId: '@host:server',
    status: VoiceRoomStatus.live,
    createdAt: DateTime(2026, 3, 15),
  );
}

void main() {
  late MockVoiceRoomRepository mockRepo;
  late MockVoiceRoomService mockService;

  setUp(() {
    mockRepo = MockVoiceRoomRepository();
    mockService = MockVoiceRoomService();

    getIt.reset();
    getIt
      ..registerSingleton<IVoiceRoomRepository>(mockRepo)
      ..registerSingleton<VoiceRoomService>(mockService);

    when(() => mockRepo.getActiveVoiceRooms())
        .thenAnswer((_) async => const []);
    when(() => mockRepo.watchActiveVoiceRooms())
        .thenAnswer((_) => const Stream.empty());
    when(() => mockService.stateStream).thenAnswer((_) => const Stream.empty());
    when(() => mockService.isMuted).thenReturn(true);
    when(() => mockService.myRole).thenReturn(VoiceRoomRole.listener);
  });

  tearDown(() async {
    await getIt.reset();
  });

  Widget buildApp() {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const VoiceRoomListPage(),
        ),
        GoRoute(
          path: '/voice-rooms/:roomId',
          builder: (context, state) =>
              Text('Joined ${state.pathParameters['roomId']}'),
        ),
      ],
    );

    return MaterialApp.router(
      localizationsDelegates: S.localizationsDelegates,
      supportedLocales: S.supportedLocales,
      locale: const Locale('en'),
      routerConfig: router,
    );
  }

  testWidgets('create dialog keeps input open on failure', (tester) async {
    when(
      () => mockRepo.createVoiceRoom(
        name: any(named: 'name'),
        topic: any(named: 'topic'),
      ),
    ).thenAnswer((_) async => null);

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'Weekly sync');
    await tester.enterText(find.byType(TextField).at(1), 'Planning');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(find.text('Create Voice Room'), findsWidgets);
    expect(find.text('Failed to create voice room'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField).at(0)).controller?.text,
      'Weekly sync',
    );
    expect(
      tester.widget<TextField>(find.byType(TextField).at(1)).controller?.text,
      'Planning',
    );
  });

  testWidgets('create dialog closes and navigates on success', (tester) async {
    const roomId = '!voice-created:server';
    final room = _makeRoom(roomId: roomId, name: 'Weekly sync');

    when(
      () => mockRepo.createVoiceRoom(
        name: any(named: 'name'),
        topic: any(named: 'topic'),
      ),
    ).thenAnswer((_) async => room);
    when(() => mockService.joinRoom(roomId)).thenAnswer((_) async => true);
    when(() => mockRepo.getVoiceRoom(roomId)).thenAnswer((_) async => room);
    when(() => mockRepo.watchVoiceRoom(roomId))
        .thenAnswer((_) => const Stream.empty());
    when(() => mockService.myRole).thenReturn(VoiceRoomRole.host);
    when(() => mockService.isMuted).thenReturn(false);

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'Weekly sync');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(find.text('Create Voice Room'), findsNothing);
    expect(find.text('Joined $roomId'), findsOneWidget);
  });

  Widget buildNavigatorApp(List<VoiceRoomEntity> rooms) {
    when(() => mockRepo.getActiveVoiceRooms()).thenAnswer((_) async => rooms);
    return MaterialApp(
      localizationsDelegates: S.localizationsDelegates,
      supportedLocales: S.supportedLocales,
      locale: const Locale('en'),
      home: const VoiceRoomListPage(),
    );
  }

  testWidgets('tapping Join opens voice room page without GoRouter', (
    tester,
  ) async {
    const roomId = '!voice-nav:server';
    final room = _makeRoom(roomId: roomId, name: 'Navigator Room');
    when(() => mockService.joinRoom(roomId)).thenAnswer((_) async => true);
    when(() => mockRepo.getVoiceRoom(roomId)).thenAnswer((_) async => room);

    await tester.pumpWidget(buildNavigatorApp([room]));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('Join'));
    await tester.pump();
    await tester.pump();

    expect(find.byType(VoiceRoomPage), findsOneWidget);
    verify(() => mockService.joinRoom(roomId)).called(1);
  });

  testWidgets('creating a room opens voice room page without GoRouter', (
    tester,
  ) async {
    const roomId = '!voice-created-nav:server';
    final room = _makeRoom(roomId: roomId, name: 'New Room');
    when(
      () => mockRepo.createVoiceRoom(
        name: any(named: 'name'),
        topic: any(named: 'topic'),
      ),
    ).thenAnswer((_) async => room);
    when(() => mockService.joinRoom(roomId)).thenAnswer((_) async => true);
    when(() => mockRepo.getVoiceRoom(roomId)).thenAnswer((_) async => room);

    await tester.pumpWidget(buildNavigatorApp(const []));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pump();
    await tester.enterText(find.byType(TextField).at(0), 'New Room');
    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    await tester.pump();

    expect(find.byType(VoiceRoomPage), findsOneWidget);
    // 创建成功后 BLoC 自动加入一次，进入房间页时路由再触发一次加入。
    verify(() => mockService.joinRoom(roomId)).called(2);
  });

  testWidgets('a failed load is not shown as "no rooms" and can be retried', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(buildNavigatorApp(const []));
    await tester.pumpAndSettle();
    expect(find.text('No active voice rooms'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    final app = buildNavigatorApp(const []);
    when(() => mockRepo.getActiveVoiceRooms()).thenAnswer((_) async {
      if (++calls == 1) throw StateError('offline');
      return [_makeRoom(name: 'Back again')];
    });
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    expect(find.text('No active voice rooms'), findsNothing);
    expect(find.text('Bad state: offline'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Back again'), findsOneWidget);
  });
}
