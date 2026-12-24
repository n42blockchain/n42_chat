import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/src/data/datasources/matrix/matrix_message_datasource.dart';
import 'package:n42_chat/src/domain/entities/live_location_entity.dart';
import 'package:n42_chat/src/presentation/blocs/live_location/live_location_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/live_location/live_location_event.dart';
import 'package:n42_chat/src/presentation/blocs/live_location/live_location_state.dart';

class MockMatrixMessageDataSource extends Mock
    implements MatrixMessageDataSource {}

const _kRoomId = '!room:s';

class _PositionSource extends GeolocatorPlatform {
  // Lazy, so that it belongs to the fake-async zone of the test.
  late final permission = Completer<LocationPermission>();
  int positionRequests = 0;

  @override
  Future<bool> isLocationServiceEnabled() async => true;
  @override
  Future<LocationPermission> checkPermission() => permission.future;
  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    positionRequests++;
    return Position(
      longitude: 20,
      latitude: 10,
      timestamp: DateTime(2026),
      accuracy: 1,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
  }
}

LiveLocationEntity _makeLocation({
  String userId = '@alice:s',
  bool expired = false,
}) {
  final now = DateTime.now();
  return LiveLocationEntity(
    userId: userId,
    displayName: 'Alice',
    latitude: 31.23,
    longitude: 121.47,
    updatedAt: now,
    expiresAt: expired
        ? now.subtract(const Duration(minutes: 1))
        : now.add(const Duration(hours: 1)),
    durationMinutes: 60,
  );
}

void main() {
  late MockMatrixMessageDataSource mockDataSource;

  setUp(() {
    mockDataSource = MockMatrixMessageDataSource();
  });

  LiveLocationBloc buildBloc() =>
      LiveLocationBloc(messageDataSource: mockDataSource);

  // ─────────────────────────────────────────────────
  // Initial state
  // ─────────────────────────────────────────────────

  group('initial state', () {
    test('has correct defaults', () {
      final bloc = buildBloc();
      expect(bloc.state.isSharing, isFalse);
      expect(bloc.state.activeSharings, isEmpty);
      expect(bloc.state.currentRoomId, isNull);
      expect(bloc.state.myLatitude, isNull);
      expect(bloc.state.myLongitude, isNull);
      expect(bloc.state.error, isNull);
      bloc.close();
    });
  });

  // ─────────────────────────────────────────────────
  // UpdateMyLocation
  // ─────────────────────────────────────────────────

  group('UpdateMyLocation', () {
    blocTest<LiveLocationBloc, LiveLocationState>(
      'emits updated latitude and longitude when not sharing',
      build: buildBloc,
      act: (bloc) => bloc.add(const UpdateMyLocation(
        latitude: 31.23,
        longitude: 121.47,
      )),
      expect: () => [
        isA<LiveLocationState>()
            .having((s) => s.myLatitude, 'myLatitude', 31.23)
            .having((s) => s.myLongitude, 'myLongitude', 121.47),
      ],
    );

    blocTest<LiveLocationBloc, LiveLocationState>(
      'calls updateLiveLocation when isSharing is true',
      build: buildBloc,
      seed: () => const LiveLocationState(
        isSharing: true,
        currentRoomId: _kRoomId,
      ),
      setUp: () {
        when(
          () => mockDataSource.updateLiveLocation(
            any(),
            any(),
            any(),
            any(),
          ),
        ).thenAnswer((_) async {});
      },
      act: (bloc) => bloc.add(const UpdateMyLocation(
        latitude: 31.23,
        longitude: 121.47,
        accuracy: 5.0,
      )),
      expect: () => [
        isA<LiveLocationState>()
            .having((s) => s.myLatitude, 'myLatitude', 31.23),
      ],
      verify: (bloc) {
        verify(
          () => mockDataSource.updateLiveLocation(
            _kRoomId,
            31.23,
            121.47,
            5.0,
          ),
        ).called(1);
      },
    );
  });

  group('ObserveLiveLocationRoom', () {
    blocTest<LiveLocationBloc, LiveLocationState>(
      'subscribes to live locations and syncs snapshot into state',
      build: buildBloc,
      setUp: () {
        when(
          () => mockDataSource.watchLiveLocations(any()),
        ).thenAnswer((_) => Stream.value([_makeLocation()]));
        when(() => mockDataSource.currentUserId).thenReturn('@alice:s');
      },
      act: (bloc) => bloc.add(const ObserveLiveLocationRoom(roomId: _kRoomId)),
      expect: () => [
        isA<LiveLocationState>()
            .having((s) => s.currentRoomId, 'currentRoomId', _kRoomId),
        isA<LiveLocationState>()
            .having((s) => s.activeSharings.containsKey('@alice:s'), 'hasAlice', isTrue)
            .having((s) => s.isSharing, 'isSharing', isTrue),
      ],
      verify: (_) {
        verify(() => mockDataSource.watchLiveLocations(_kRoomId)).called(1);
      },
    );
  });

  // ─────────────────────────────────────────────────
  // LiveLocationUpdated
  // ─────────────────────────────────────────────────

  group('LiveLocationUpdated', () {
    blocTest<LiveLocationBloc, LiveLocationState>(
      'adds non-expired location to activeSharings',
      build: buildBloc,
      act: (bloc) => bloc.add(LiveLocationUpdated(_makeLocation())),
      expect: () => [
        isA<LiveLocationState>().having(
          (s) => s.activeSharings.containsKey('@alice:s'),
          'hasAlice',
          isTrue,
        ),
      ],
    );

    blocTest<LiveLocationBloc, LiveLocationState>(
      'removes expired location from activeSharings',
      build: buildBloc,
      seed: () => LiveLocationState(
        activeSharings: {'@alice:s': _makeLocation()},
      ),
      act: (bloc) =>
          bloc.add(LiveLocationUpdated(_makeLocation(expired: true))),
      expect: () => [
        isA<LiveLocationState>().having(
          (s) => s.activeSharings.containsKey('@alice:s'),
          'hasAlice',
          isFalse,
        ),
      ],
    );

    blocTest<LiveLocationBloc, LiveLocationState>(
      'updates existing location in activeSharings',
      build: buildBloc,
      seed: () => LiveLocationState(
        activeSharings: {'@alice:s': _makeLocation()},
      ),
      // Move the sharer so the update differs from the seed even when the
      // host clock gives both fixtures the same timestamp.
      act: (bloc) => bloc.add(
        LiveLocationUpdated(
          _makeLocation(userId: '@alice:s').copyWith(latitude: 31.24),
        ),
      ),
      // The location is updated (replaced); map still has the key
      expect: () => [
        isA<LiveLocationState>()
            .having(
              (s) => s.activeSharings.length,
              'activeSharings.length',
              1,
            )
            .having(
              (s) => s.activeSharings['@alice:s']?.latitude,
              'alice latitude',
              31.24,
            ),
      ],
    );
  });

  // ─────────────────────────────────────────────────
  // LiveLocationExpired
  // ─────────────────────────────────────────────────

  group('LiveLocationExpired', () {
    blocTest<LiveLocationBloc, LiveLocationState>(
      'removes userId from activeSharings',
      build: buildBloc,
      seed: () => LiveLocationState(
        activeSharings: {
          '@alice:s': _makeLocation(),
          '@bob:s': _makeLocation(userId: '@bob:s'),
        },
      ),
      act: (bloc) => bloc.add(const LiveLocationExpired('@alice:s')),
      expect: () => [
        isA<LiveLocationState>()
            .having((s) => s.activeSharings.containsKey('@alice:s'), 'hasAlice', isFalse)
            .having((s) => s.activeSharings.containsKey('@bob:s'), 'hasBob', isTrue),
      ],
    );

    blocTest<LiveLocationBloc, LiveLocationState>(
      'emits empty activeSharings when userId not present',
      build: buildBloc,
      // empty activeSharings — handler still creates a new Map instance → state emitted
      act: (bloc) => bloc.add(const LiveLocationExpired('@unknown:s')),
      expect: () => [
        isA<LiveLocationState>()
            .having((s) => s.activeSharings, 'activeSharings', isEmpty),
      ],
    );
  });

  // ─────────────────────────────────────────────────
  // StopLiveLocation
  // ─────────────────────────────────────────────────

  group('StopLiveLocation', () {
    blocTest<LiveLocationBloc, LiveLocationState>(
      'emits isSharing=false and clears currentRoomId on success',
      build: buildBloc,
      seed: () => const LiveLocationState(
        isSharing: true,
        currentRoomId: _kRoomId,
      ),
      setUp: () {
        when(
          () => mockDataSource.stopLiveLocation(any()),
        ).thenAnswer((_) async {});
      },
      act: (bloc) => bloc.add(const StopLiveLocation(roomId: _kRoomId)),
      expect: () => [
        isA<LiveLocationState>()
            .having((s) => s.isSharing, 'isSharing', isFalse)
            .having((s) => s.currentRoomId, 'currentRoomId', isNull),
      ],
      verify: (bloc) {
        verify(() => mockDataSource.stopLiveLocation(_kRoomId)).called(1);
      },
    );

    blocTest<LiveLocationBloc, LiveLocationState>(
      'emits error when stopLiveLocation throws',
      build: buildBloc,
      seed: () => const LiveLocationState(isSharing: true, currentRoomId: _kRoomId),
      setUp: () {
        when(
          () => mockDataSource.stopLiveLocation(any()),
        ).thenThrow(Exception('Network error'));
      },
      act: (bloc) => bloc.add(const StopLiveLocation(roomId: _kRoomId)),
      expect: () => [
        isA<LiveLocationState>()
            .having((s) => s.error, 'error', isNotNull),
      ],
    );
  });

  group('stopping while the server is unreachable', () {
    late _PositionSource positions;

    setUp(() {
      final original = GeolocatorPlatform.instance;
      addTearDown(() => GeolocatorPlatform.instance = original);
      GeolocatorPlatform.instance = positions = _PositionSource();
      when(
        () => mockDataSource.startLiveLocation(any(), any()),
      ).thenAnswer((_) async {});
      when(
        () => mockDataSource.updateLiveLocation(any(), any(), any(), any()),
      ).thenAnswer((_) async {});
      when(
        () => mockDataSource.stopLiveLocation(any()),
      ).thenThrow(Exception('offline'));
    });

    testWidgets('sends no further positions and can be retried', (
      tester,
    ) async {
      final bloc = buildBloc();
      positions.permission.complete(LocationPermission.always);
      bloc.add(
        const StartLiveLocation(roomId: _kRoomId, durationMinutes: 15),
      );
      await tester.pump(const Duration(seconds: 1));
      bloc.add(const StopLiveLocation(roomId: _kRoomId));
      await tester.pump(const Duration(seconds: 1));
      final before = positions.positionRequests;

      await tester.pump(const Duration(seconds: 30));

      expect(positions.positionRequests, before);
      expect(bloc.state.isSharing, isTrue);
      expect(bloc.state.error, isNotNull);
      unawaited(bloc.close());
      await tester.pump();
    });
  });

  group('GPS polling', () {
    late _PositionSource positions;

    setUp(() {
      final original = GeolocatorPlatform.instance;
      addTearDown(() => GeolocatorPlatform.instance = original);
      GeolocatorPlatform.instance = positions = _PositionSource();
      when(() => mockDataSource.currentUserId).thenReturn('@alice:s');
      when(
        () => mockDataSource.startLiveLocation(any(), any()),
      ).thenAnswer((_) async {});
      when(
        () => mockDataSource.updateLiveLocation(any(), any(), any(), any()),
      ).thenAnswer((_) async {});
    });

    testWidgets('never starts when the page closed during the permission '
        'prompt', (tester) async {
      final bloc = buildBloc()
        ..add(const StartLiveLocation(roomId: _kRoomId, durationMinutes: 15));
      await tester.pump();
      unawaited(bloc.close());
      await tester.pump();
      positions.permission.complete(LocationPermission.whileInUse);
      await tester.pump();
      await tester.pump(const Duration(minutes: 1));
      expect(positions.positionRequests, 0);
      verifyNever(() => mockDataSource.startLiveLocation(any(), any()));
    });

    testWidgets('never starts when the page closed while the share was being '
        'published', (tester) async {
      final published = Completer<void>();
      when(
        () => mockDataSource.startLiveLocation(any(), any()),
      ).thenAnswer((_) => published.future);
      positions.permission.complete(LocationPermission.whileInUse);
      final bloc = buildBloc()
        ..add(const StartLiveLocation(roomId: _kRoomId, durationMinutes: 15));
      await tester.pump();
      unawaited(bloc.close());
      await tester.pump();
      published.complete();
      await tester.pump();
      await tester.pump(const Duration(minutes: 1));
      expect(positions.positionRequests, 0);
    });

    testWidgets('stops at the end of the chosen duration', (tester) async {
      positions.permission.complete(LocationPermission.whileInUse);
      final bloc = buildBloc()
        ..add(const StartLiveLocation(roomId: _kRoomId, durationMinutes: 15));
      await tester.pump();
      await tester.pump(const Duration(seconds: 25));
      expect(bloc.state.isSharing, isTrue);
      expect(positions.positionRequests, 3);

      await tester.pump(const Duration(minutes: 15));
      expect(bloc.state.isSharing, isFalse);
      final atEnd = positions.positionRequests;
      await tester.pump(const Duration(minutes: 5));
      expect(positions.positionRequests, atEnd);
      unawaited(bloc.close());
      await tester.pump();
    });
  });
}
