import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/data/datasources/matrix/matrix_client_manager.dart';
import 'package:n42_chat/src/domain/entities/space_entity.dart';
import 'package:n42_chat/src/domain/repositories/space_repository.dart';
import 'package:n42_chat/src/presentation/blocs/space/space_bloc.dart';
import 'package:n42_chat/src/presentation/pages/space/space_list_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:vodozemac/src/generated/frb_generated.dart';

class _VodozemacApi extends Mock implements RustLibApi {}

class _Repository extends Mock implements ISpaceRepository {}

SpaceEntity _space(String id, String avatarUrl) => SpaceEntity(
  id: id,
  name: 'Community $id',
  avatarUrl: avatarUrl,
  type: SpaceType.public,
  creatorId: '@owner:n42.chat',
  memberCount: 3,
  topics: const [],
  createdAt: DateTime.utc(2026),
  isJoined: true,
);

/// Anyone who may edit a community can put any address into its avatar.
void main() {
  const foreign = 'https://tracker.example/a.png';
  const own = 'https://hs.example/_matrix/client/v1/media/download/x/y';

  late Directory dir;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    dir = await Directory.systemTemp.createTemp('chat-space-avatar-');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => dir.path,
        );
    // No cryptography is needed, so the native library may be absent.
    RustLib.initMock(api: _VodozemacApi());
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await MatrixClientManager.instance.initialize(
      clientName: 'N42SpaceAvatar',
      databasePath: dir.path,
      forceReinit: true,
    );
    MatrixClientManager.instance.client!
      ..homeserver = Uri.parse('https://hs.example')
      ..accessToken = 'secret-token';
  });

  tearDownAll(() async {
    await MatrixClientManager.instance.dispose();
    await getIt.reset();
  });

  Map<String, String>? headersFor(WidgetTester tester, String url) => tester
      .widgetList<CachedNetworkImage>(find.byType(CachedNetworkImage))
      .firstWhere((image) => image.imageUrl == url)
      .httpHeaders;

  testWidgets('only the homeserver receives the access token', (tester) async {
    await getIt.reset();
    final repository = _Repository();
    final spaces = [_space('!f:x', foreign), _space('!o:x', own)];
    when(() => repository.watchJoinedSpaces())
        .thenAnswer((_) => const Stream.empty());
    when(() => repository.getJoinedSpaces()).thenAnswer((_) async => spaces);
    when(() => repository.discoverPublicSpaces()).thenAnswer((_) async => []);
    when(() => repository.getSpaceMembers(any())).thenAnswer((_) async => []);
    for (final space in spaces) {
      when(() => repository.getSpaceDetail(space.id))
          .thenAnswer((_) async => space);
    }
    getIt.registerSingleton(SpaceBloc(repository: repository));

    Future<void> settle() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 60));
      }
    }

    await tester.pumpWidget(const MaterialApp(home: SpaceListPage()));
    await settle();
    expect(headersFor(tester, foreign) ?? {}, isEmpty);
    expect(headersFor(tester, own), {'Authorization': 'Bearer secret-token'});

    for (final (id, url, headers) in [
      ('!f:x', foreign, <String, String>{}),
      ('!o:x', own, {'Authorization': 'Bearer secret-token'}),
    ]) {
      await tester.tap(find.text('Community $id'));
      await settle();
      expect(headersFor(tester, url) ?? {}, headers, reason: 'detail of $id');
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await settle();
    }
  });
}
