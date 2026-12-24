import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/services/chat_backup_service.dart';
import 'package:n42_chat/src/core/services/media_lifecycle_service.dart';
import 'package:n42_chat/src/core/services/storage_cleanup_service.dart';
import 'package:n42_chat/src/core/services/storage_manager_service.dart';
import 'package:n42_chat/src/core/services/storage_monitor_service.dart';
import 'package:n42_chat/src/data/datasources/local/media_metadata_database.dart';
import 'package:n42_chat/src/domain/entities/on_chain_notification_entity.dart';
import 'package:n42_chat/src/presentation/blocs/on_chain_notification/on_chain_notification_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/on_chain_notification/on_chain_notification_event.dart';
import 'package:n42_chat/src/presentation/blocs/on_chain_notification/on_chain_notification_state.dart';
import 'package:n42_chat/src/presentation/blocs/storage/storage_management_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/storage/storage_management_event.dart';
import 'package:n42_chat/src/presentation/pages/notification/on_chain_notifications_page.dart';
import 'package:n42_chat/src/presentation/pages/settings/backup_restore_page.dart';
import 'package:n42_chat/src/presentation/pages/settings/room_storage_detail_page.dart';
import 'package:n42_chat/src/presentation/pages/settings/storage_management_page.dart';

class _Storage extends Mock implements StorageManagerService {}

class _Media extends Mock implements MediaLifecycleService {}

class _Cleanup extends Mock implements StorageCleanupService {}

class _Monitor extends Mock implements StorageMonitorService {}

class _Backups extends Mock implements ChatBackupService {}

class _OnChainBloc
    extends MockBloc<OnChainNotificationEvent, OnChainNotificationState>
    implements OnChainNotificationBloc {}

MediaFile _file(String roomId, String name) => MediaFile(
  filePath: '/media/$roomId/$name',
  mxcUrl: '',
  roomId: roomId,
  fileCategory: 'image',
  mimeType: 'image/jpeg',
  fileSize: 1024,
  isThumbnail: false,
  downloadedAt: DateTime(2026),
  lastAccessedAt: DateTime(2026),
  isCleaned: false,
  isPinned: false,
);

Widget _app(Widget home) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: S.localizationsDelegates,
  supportedLocales: S.supportedLocales,
  home: home,
);

/// Not pumpAndSettle: endless spinners are part of what is covered here.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  late _Storage storage;
  late _Media media;

  setUp(() {
    storage = _Storage();
    media = _Media();
    when(() => media.getRoomMediaStats(any())).thenAnswer(
      (i) async => RoomMediaStatsResult(
        roomId: i.positionalArguments.first as String,
        totalSize: 1024,
        totalCount: 1,
        categories: const {},
      ),
    );
  });
  tearDown(GetIt.instance.reset);

  StorageManagementBloc bloc() => StorageManagementBloc(
    storageManager: storage,
    lifecycleService: media,
    cleanupService: _Cleanup(),
    monitorService: _Monitor(),
  );

  Future<S> pumpRoom(
    WidgetTester tester,
    StorageManagementBloc bloc,
    String roomId,
  ) async {
    await tester.pumpWidget(
      _app(
        BlocProvider.value(
          value: bloc,
          child: RoomStorageDetailPage(
            key: ValueKey(roomId),
            roomId: roomId,
            roomName: roomId,
          ),
        ),
      ),
    );
    await _settle(tester);
    return S.of(tester.element(find.byType(RoomStorageDetailPage)))!;
  }

  testWidgets('a room never lists the files of the room opened before', (
    tester,
  ) async {
    final b = bloc();
    addTearDown(b.close);
    when(
      () => media.getRoomMediaFiles(
        roomId: any(named: 'roomId'),
        fileCategory: any(named: 'fileCategory'),
      ),
    ).thenAnswer((i) async {
      final room = i.namedArguments[#roomId] as String;
      if (room == 'second') throw StateError('read failed');
      return [_file(room, 'private.jpg')];
    });
    await pumpRoom(tester, b, 'first');
    expect(find.text('private.jpg'), findsOneWidget);
    final l10n = await pumpRoom(tester, b, 'second');
    expect(find.text('private.jpg'), findsNothing);
    expect(find.text(l10n.commonLoadFailed), findsOneWidget);
    expect(find.text(l10n.storageNoFiles), findsNothing);
  });

  test('a slow tab does not replace the files of the tab shown now', () async {
    final b = bloc();
    addTearDown(b.close);
    final slow = Completer<List<MediaFile>>();
    when(() => media.getRoomMediaFiles(roomId: 'r', fileCategory: 'image'))
        .thenAnswer((_) => slow.future);
    when(() => media.getRoomMediaFiles(roomId: 'r', fileCategory: 'video'))
        .thenAnswer((_) async => [_file('r', 'video.mp4')]);
    b.add(const LoadRoomMediaDetail(roomId: 'r', filterCategory: 'image'));
    await pumpEventQueue();
    b.add(const LoadRoomMediaDetail(roomId: 'r', filterCategory: 'video'));
    await pumpEventQueue();
    slow.complete([_file('r', 'image.jpg')]);
    await pumpEventQueue();
    expect(b.state.roomMediaFiles.single.filePath, endsWith('video.mp4'));
  });

  testWidgets('an unreadable storage shows an error, no warning and no 0 B', (
    tester,
  ) async {
    when(() => storage.getStorageUsage()).thenThrow(StateError('denied'));
    GetIt.instance
      ..registerSingleton<StorageManagerService>(storage)
      ..registerSingleton<MediaLifecycleService>(media)
      ..registerSingleton<StorageCleanupService>(_Cleanup())
      ..registerSingleton<StorageMonitorService>(_Monitor());
    await tester.pumpWidget(_app(const StorageManagementPage()));
    await _settle(tester);
    final l10n = S.of(tester.element(find.byType(StorageManagementPage)))!;
    expect(find.text(l10n.storageWarningHigh), findsNothing);
    expect(find.text(l10n.commonRetry), findsOneWidget);
  });

  testWidgets('a failed backup list is not reported as "no backups"', (
    tester,
  ) async {
    final backups = _Backups();
    when(backups.listBackups).thenThrow(StateError('denied'));
    GetIt.instance.registerSingleton<ChatBackupService>(backups);
    await tester.pumpWidget(_app(const BackupRestorePage()));
    await _settle(tester);
    final l10n = S.of(tester.element(find.byType(BackupRestorePage)))!;
    expect(find.text(l10n.backupNoBackups), findsNothing);
    expect(find.text(l10n.commonRetry), findsOneWidget);
  });

  testWidgets('a failed next page offers a retry, not an endless spinner', (
    tester,
  ) async {
    final b = _OnChainBloc();
    whenListen(
      b,
      const Stream<OnChainNotificationState>.empty(),
      initialState: OnChainNotificationState(
        status: OnChainNotificationStatus.failure,
        notifications: [
          OnChainNotificationEntity(
            id: '1',
            title: 'Transfer received',
            body: '',
            channelAddress: '0x1',
            channelName: 'N42',
            timestamp: DateTime(2026),
          ),
        ],
      ),
    );
    await tester.pumpWidget(
      _app(
        BlocProvider<OnChainNotificationBloc>.value(
          value: b,
          child: const OnChainNotificationsPage(),
        ),
      ),
    );
    await _settle(tester);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    final l10n = S.of(tester.element(find.byType(OnChainNotificationsPage)))!;
    await tester.tap(find.textContaining(l10n.commonRetry));
    verify(() => b.add(const LoadMoreOnChainNotifications())).called(1);
  });
}
