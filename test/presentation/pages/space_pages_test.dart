import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/domain/entities/group_entity.dart';
import 'package:n42_chat/src/domain/entities/space_entity.dart';
import 'package:n42_chat/src/domain/repositories/space_repository.dart';
import 'package:n42_chat/src/presentation/blocs/space/space_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/space/space_event.dart';
import 'package:n42_chat/src/presentation/pages/space/space_list_page.dart';

class _Repository extends Mock implements ISpaceRepository {}

SpaceEntity _space(
  String id,
  String name, {
  bool joined = true,
  List<SpaceChild> children = const [],
}) => SpaceEntity(
  id: id,
  name: name,
  type: SpaceType.public,
  creatorId: '@owner:n42.chat',
  memberCount: 3,
  topics: const [],
  createdAt: DateTime.utc(2026),
  isJoined: joined,
  children: children,
);

void main() {
  late _Repository repository;
  late SpaceBloc bloc;

  setUp(() async {
    await getIt.reset();
    repository = _Repository();
    when(() => repository.watchJoinedSpaces())
        .thenAnswer((_) => const Stream.empty());
    when(() => repository.getJoinedSpaces()).thenAnswer((_) async => []);
    when(() => repository.getSpaceMembers(any())).thenAnswer((_) async => []);
    when(
      () => repository.discoverPublicSpaces(
        searchQuery: any(named: 'searchQuery'),
      ),
    ).thenAnswer((_) async => []);
  });

  tearDown(() async {
    if (!bloc.isClosed) await bloc.close();
    await getIt.reset();
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  // Created inside each test so that its events run in the test's own zone.
  void createBloc() {
    bloc = SpaceBloc(repository: repository);
    getIt.registerSingleton<SpaceBloc>(bloc);
  }

  Future<void> open(WidgetTester tester) async {
    createBloc();
    await tester.pumpWidget(const MaterialApp(home: SpaceListPage()));
    await settle(tester);
  }

  testWidgets('a failed load is not shown as "no communities"', (tester) async {
    when(() => repository.getJoinedSpaces()).thenThrow(Exception('offline'));
    await open(tester);

    expect(find.text('No communities joined yet'), findsNothing);
    expect(find.text('Failed to load'), findsOneWidget);

    when(() => repository.getJoinedSpaces())
        .thenAnswer((_) async => [_space('!a:x', 'Builders')]);
    await tester.tap(find.text('Retry'));
    await settle(tester);
    expect(find.text('Builders'), findsOneWidget);
  });

  testWidgets('a failed search is not shown as "none found"', (tester) async {
    when(
      () => repository.discoverPublicSpaces(
        searchQuery: any(named: 'searchQuery'),
      ),
    ).thenThrow(Exception('offline'));
    await open(tester);
    await tester.tap(find.text('Discover'));
    await settle(tester);

    expect(find.text('No public communities found'), findsNothing);
    expect(find.text('Failed to load'), findsOneWidget);
  });

  testWidgets('a joined community is not offered for joining again', (
    tester,
  ) async {
    when(() => repository.getJoinedSpaces())
        .thenAnswer((_) async => [_space('!a:x', 'Builders')]);
    when(
      () => repository.discoverPublicSpaces(
        searchQuery: any(named: 'searchQuery'),
      ),
    ).thenAnswer((_) async => [_space('!a:x', 'Builders', joined: false)]);
    await open(tester);
    await tester.tap(find.text('Discover'));
    await settle(tester);

    expect(find.text('Builders'), findsOneWidget);
    expect(find.text('Join'), findsNothing);
  });

  testWidgets('the parent shows itself again after a sub-community', (
    tester,
  ) async {
    final parent = _space(
      '!a:x',
      'Builders',
      children: const [
        SpaceChild(
          roomId: '!b:x',
          name: 'Open child',
          type: SpaceChildType.subSpace,
        ),
      ],
    );
    when(() => repository.getJoinedSpaces()).thenAnswer((_) async => [parent]);
    when(() => repository.getSpaceDetail('!a:x'))
        .thenAnswer((_) async => parent);
    final child = Completer<SpaceEntity?>();
    when(() => repository.getSpaceDetail('!b:x'))
        .thenAnswer((_) => child.future);
    await open(tester);
    await tester.tap(find.text('Builders'));
    await settle(tester);
    await tester.tap(find.text('Open child'));
    await settle(tester);

    // Loading: the parent's content must not stand in for the child.
    expect(find.text('Builders'), findsNothing);
    child.complete(_space('!b:x', 'Child community'));
    await settle(tester);
    expect(find.text('Child community'), findsOneWidget);

    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await settle(tester);
    expect(find.text('Child community'), findsNothing);
    expect(find.text('Builders'), findsWidgets);
  });

  testWidgets('a member without a name does not break the page', (
    tester,
  ) async {
    final space = _space('!a:x', 'Builders');
    when(() => repository.getJoinedSpaces()).thenAnswer((_) async => [space]);
    when(() => repository.getSpaceDetail('!a:x'))
        .thenAnswer((_) async => space);
    when(
      () => repository.getSpaceMembers('!a:x'),
    ).thenAnswer((_) async => const [GroupMember(userId: '', displayName: '')]);
    await open(tester);
    await tester.tap(find.text('Builders'));
    await settle(tester);
    expect(find.text('Builders'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('a slow answer never replaces that of a newer search', () async {
    final slow = Completer<List<SpaceEntity>>();
    when(() => repository.discoverPublicSpaces(searchQuery: 'a'))
        .thenAnswer((_) => slow.future);
    when(() => repository.discoverPublicSpaces(searchQuery: 'ab'))
        .thenAnswer((_) async => [_space('!new:x', 'New')]);
    createBloc();
    bloc.add(const DiscoverPublicSpaces(searchQuery: 'a'));
    bloc.add(const DiscoverPublicSpaces(searchQuery: 'ab'));
    await pumpEventQueue();
    slow.complete([_space('!old:x', 'Old')]);
    await pumpEventQueue();
    expect(bloc.state.publicSpaces.single.name, 'New');
  });

  test('a slow detail never replaces that of the community now open', () async {
    final slow = Completer<SpaceEntity?>();
    when(() => repository.getSpaceDetail('!a:x'))
        .thenAnswer((_) => slow.future);
    when(() => repository.getSpaceDetail('!b:x'))
        .thenAnswer((_) async => _space('!b:x', 'B'));
    createBloc();
    bloc.add(const LoadSpaceDetail('!a:x'));
    bloc.add(const LoadSpaceDetail('!b:x'));
    await pumpEventQueue();
    slow.complete(_space('!a:x', 'A'));
    await pumpEventQueue();
    expect(bloc.state.currentSpace?.name, 'B');
  });
}
