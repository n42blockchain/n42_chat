import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/core/services/download_service.dart';
import 'package:n42_chat/src/data/datasources/local/secure_storage_datasource.dart';
import 'package:n42_chat/src/domain/entities/channel_entity.dart';
import 'package:n42_chat/src/domain/entities/content_filter_entity.dart';
import 'package:n42_chat/src/domain/entities/group_album_entity.dart';
import 'package:n42_chat/src/domain/entities/group_entity.dart';
import 'package:n42_chat/src/domain/entities/group_file_entity.dart';
import 'package:n42_chat/src/domain/entities/token_gate_entity.dart';
import 'package:n42_chat/src/domain/repositories/group_repository.dart';
import 'package:n42_chat/src/domain/repositories/message_repository.dart';
import 'package:n42_chat/src/presentation/blocs/group/group_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/group/group_event.dart';
import 'package:n42_chat/src/presentation/blocs/group/group_state.dart';
import 'package:n42_chat/src/presentation/pages/group/bot_settings_page.dart';
import 'package:n42_chat/src/presentation/pages/group/content_filter_settings_page.dart';
import 'package:n42_chat/src/presentation/pages/group/group_album_page.dart';
import 'package:n42_chat/src/presentation/pages/group/group_channels_page.dart';
import 'package:n42_chat/src/presentation/pages/group/group_files_page.dart';
import 'package:n42_chat/src/presentation/pages/group/group_topics_page.dart';
import 'package:n42_chat/src/presentation/pages/group/token_gate_settings_page.dart';
import 'package:n42_chat/src/presentation/pages/group/token_gate_verify_page.dart';

const _room = '!room:hs.test';

class _GroupRepository extends Mock implements IGroupRepository {}

class _MessageRepository extends Mock implements IMessageRepository {}

class _Storage extends Mock implements SecureStorageDataSource {}

class _Downloads extends Mock implements DownloadService {}

class _GroupBloc extends Mock implements GroupBloc {
  _GroupBloc(this._state);

  GroupState _state;
  final events = <GroupEvent>[];
  final _controller = StreamController<GroupState>.broadcast();

  void push(GroupState state) {
    _state = state;
    _controller.add(state);
  }

  @override
  GroupState get state => _state;

  @override
  Stream<GroupState> get stream => _controller.stream;

  @override
  void add(GroupEvent event) => events.add(event);

  @override
  Future<void> close() async {}
}

Widget _app(Widget page, {GroupBloc? bloc}) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: S.localizationsDelegates,
  supportedLocales: S.supportedLocales,
  home: Builder(
    builder: (context) => TextButton(
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => bloc == null
              ? page
              : BlocProvider<GroupBloc>.value(value: bloc, child: page),
        ),
      ),
      child: const Text('open'),
    ),
  ),
);

Future<void> _open(WidgetTester tester, Widget app) async {
  await tester.pumpWidget(app);
  await tester.tap(find.text('open'));
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

AlbumMediaEntity _media(int i, {bool video = false, String? thumb}) =>
    AlbumMediaEntity(
      eventId: '\$e$i',
      roomId: _room,
      url: 'mxc://hs.test/$i',
      httpUrl: 'https://hs.test/media/$i',
      thumbnailUrl: thumb,
      type: video ? AlbumMediaType.video : AlbumMediaType.image,
      mimeType: video ? 'video/mp4' : 'image/jpeg',
      size: 2048,
      senderId: '@amy:hs.test',
      senderName: 'Amy',
      sentAt: DateTime(2026, 7, 1, 12),
    );

GroupFileEntity _file(String name, GroupFileType type) => GroupFileEntity(
  eventId: '\$$name',
  name: name,
  url: 'mxc://hs.test/$name',
  size: 2048,
  mimeType: 'application/octet-stream',
  fileType: type,
  senderId: '@amy:hs.test',
  sentAt: DateTime(2026, 7),
  roomId: _room,
);

void main() {
  late _GroupRepository groups;
  late _MessageRepository messages;
  late _Storage storage;

  setUp(() async {
    await getIt.reset();
    groups = _GroupRepository();
    messages = _MessageRepository();
    storage = _Storage();
    getIt
      ..registerSingleton<IGroupRepository>(groups)
      ..registerSingleton<IMessageRepository>(messages)
      ..registerSingleton<SecureStorageDataSource>(storage)
      ..registerSingleton<DownloadService>(_Downloads());
    when(() => storage.getRoomBotWebhookSecret(any()))
        .thenAnswer((_) async => null);
  });

  tearDown(getIt.reset);

  testWidgets('bot settings that failed to load cannot be saved', (
    tester,
  ) async {
    when(() => groups.getBotConfig(_room)).thenThrow(Exception('offline'));
    await _open(
      tester,
      _app(
        const BotSettingsPage(roomId: _room),
        bloc: _GroupBloc(const GroupState()),
      ),
    );
    expect(find.text('Confirm'), findsNothing);
    expect(find.byType(Switch), findsNothing);

    when(() => groups.getBotConfig(_room)).thenAnswer((_) async => null);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Enable Bot'), findsOneWidget);
    expect(find.text('Confirm'), findsOneWidget);
  });

  testWidgets('bot settings opens without a GroupBloc above it', (
    tester,
  ) async {
    when(() => groups.getBotConfig(_room)).thenAnswer((_) async => null);
    getIt.registerFactory<GroupBloc>(() => _GroupBloc(const GroupState()));
    await _open(tester, _app(const BotSettingsPage(roomId: _room)));
    expect(tester.takeException(), isNull);
    expect(find.text('Enable Bot'), findsOneWidget);
  });

  testWidgets('content filter that failed to load cannot be saved', (
    tester,
  ) async {
    when(() => groups.getContentFilter(_room)).thenThrow(Exception('offline'));
    await _open(
      tester,
      _app(
        const ContentFilterSettingsPage(roomId: _room),
        bloc: _GroupBloc(const GroupState()),
      ),
    );
    expect(find.text('Confirm'), findsNothing);

    when(() => groups.getContentFilter(_room)).thenAnswer(
      (_) async =>
          const ContentFilterConfig(enabled: true, forbiddenWords: ['airdrop']),
    );
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('airdrop'), findsOneWidget);
  });

  testWidgets('a short contract address does not crash the rule list', (
    tester,
  ) async {
    await _open(
      tester,
      _app(
        TokenGateSettingsPage(
          roomId: _room,
          currentConfig: TokenGateConfig(
            enabled: true,
            rules: [
              TokenGateRule(
                id: '1',
                tokenStandard: TokenStandard.erc20,
                chainId: 1,
                contractAddress: '0x1',
                minBalance: BigInt.one,
              ),
            ],
          ),
        ),
        bloc: _GroupBloc(const GroupState()),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.textContaining('0x1'), findsOneWidget);
  });

  group('token verification', () {
    final rule = TokenGateRule(
      id: '1',
      tokenStandard: TokenStandard.erc20,
      chainId: 1,
      minBalance: BigInt.from(100),
      symbol: 'N42',
    );
    final page = TokenGateVerifyPage(
      roomId: _room,
      config: TokenGateConfig(enabled: true, rules: [rule]),
    );

    testWidgets('an error without a message offers retry', (tester) async {
      final bloc = _GroupBloc(const GroupState());
      await _open(tester, _app(page, bloc: bloc));
      bloc.push(const GroupState(status: GroupStatus.error));
      await tester.pump();
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Retry'));
      expect(bloc.events.whereType<VerifyTokenGate>(), hasLength(2));
    });

    testWidgets('a pass for another room does not let the user in', (
      tester,
    ) async {
      final bloc = _GroupBloc(const GroupState());
      await _open(tester, _app(page, bloc: bloc));
      bloc.push(
        const GroupState(
          status: GroupStatus.tokenGateVerified,
          tokenGateRoomId: '!other:hs.test',
          tokenGateResult: TokenGateVerificationResult(
            passed: true,
            ruleResults: [],
          ),
        ),
      );
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(TokenGateVerifyPage), findsOneWidget);
    });

    testWidgets('a balance that could not be read is not shown as zero', (
      tester,
    ) async {
      final bloc = _GroupBloc(const GroupState());
      await _open(tester, _app(page, bloc: bloc));
      bloc.push(
        GroupState(
          status: GroupStatus.tokenGateVerified,
          tokenGateRoomId: _room,
          tokenGateResult: TokenGateVerificationResult(
            passed: false,
            ruleResults: [
              TokenGateRuleResult(
                rule: rule,
                passed: false,
                actualBalance: BigInt.zero,
                errorMessage: 'rpc timeout',
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Your balance: —'), findsOneWidget);
      expect(find.text('Your balance: 0'), findsNothing);
    });
  });

  testWidgets('refreshing under a filter keeps the other file types', (
    tester,
  ) async {
    final all = [
      _file('plan.pdf', GroupFileType.document),
      _file('logo.png', GroupFileType.image),
    ];
    when(
      () => messages.getRoomFiles(
        any(),
        type: any(named: 'type'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((invocation) async {
      final type = invocation.namedArguments[#type];
      return [
        for (final file in all)
          if (type == null || file.fileType == type) file,
      ];
    });
    await _open(
      tester,
      _app(const GroupFilesPage(roomId: _room, groupName: 'Builders')),
    );
    await tester.tap(find.text('Images'));
    await tester.pumpAndSettle();
    expect(find.text('plan.pdf'), findsNothing);
    await tester.fling(find.text('logo.png'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(find.text('plan.pdf'), findsOneWidget);
    expect(find.text('logo.png'), findsOneWidget);
  });

  group('album', () {
    void stub(List<AlbumMediaEntity> Function(String? before) page) =>
        when(
          () => messages.getRoomMedia(
            any(),
            filter: any(named: 'filter'),
            limit: any(named: 'limit'),
            beforeEventId: any(named: 'beforeEventId'),
          ),
        ).thenAnswer(
          (i) async => page(i.namedArguments[#beforeEventId] as String?),
        );

    testWidgets('scrolling down loads older media; a failure keeps the grid', (
      tester,
    ) async {
      final requested = <String?>[];
      stub((before) {
        requested.add(before);
        if (before != null) throw Exception('offline');
        return [for (var i = 0; i < 100; i++) _media(i, video: true)];
      });
      await _open(
        tester,
        _app(const GroupAlbumPage(roomId: _room, groupName: 'Builders')),
      );
      expect(requested, [null]);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -9000));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(requested, [null, '\$e99']);
      expect(find.text('Failed to load'), findsNothing);
      expect(find.text('Tap to retry'), findsOneWidget);
    });

    testWidgets('a video without a thumbnail is not fetched as an image', (
      tester,
    ) async {
      stub((_) => [_media(1, video: true)]);
      await _open(
        tester,
        _app(const GroupAlbumPage(roomId: _room, groupName: 'Builders')),
      );
      expect(find.byType(CachedNetworkImage), findsNothing);
      expect(find.byIcon(Icons.videocam_outlined), findsOneWidget);
    });
  });

  testWidgets('channels page is not empty while it is still loading', (
    tester,
  ) async {
    final bloc = _GroupBloc(const GroupState(status: GroupStatus.loading));
    await _open(
      tester,
      _app(const GroupChannelsPage(roomId: _room), bloc: bloc),
    );
    expect(find.text('No channels yet'), findsNothing);
    bloc.push(
      const GroupState(status: GroupStatus.error, errorMessage: 'offline'),
    );
    await tester.pumpAndSettle();
    expect(find.text('No channels yet'), findsNothing);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('topics page can open channel management', (tester) async {
    getIt.registerFactory<GroupBloc>(
      () => _GroupBloc(
        const GroupState(
          status: GroupStatus.loaded,
          currentGroup: GroupEntity(
            roomId: _room,
            name: 'Builders',
            canChangeSettings: true,
          ),
          channels: [
            ChannelEntity(
              roomId: '!c:hs.test',
              parentRoomId: _room,
              name: 'support',
              order: 2,
            ),
          ],
        ),
      ),
    );
    await _open(tester, _app(const GroupTopicsPage(roomId: _room)));
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(GroupChannelsPage), findsOneWidget);
  });
}
