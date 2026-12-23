import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/core/theme/app_colors.dart';
import 'package:n42_chat/src/domain/entities/space_entity.dart';
import 'package:n42_chat/src/domain/repositories/space_repository.dart';
import 'package:n42_chat/src/presentation/blocs/space/space_bloc.dart';
import 'package:n42_chat/src/presentation/pages/space/space_create_page.dart';
import 'package:n42_chat/src/presentation/pages/space/space_list_page.dart';
import 'package:n42_chat/src/presentation/widgets/common/common_widgets.dart';

class _MockSpaceRepository extends Mock implements ISpaceRepository {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const accent = Color(0xFF2E9E5B);
  ThemeData hostTheme() => ThemeData(
    colorScheme: const ColorScheme.light(primary: accent),
    scaffoldBackgroundColor: const Color(0xFFF5F6F8),
  );

  late _MockSpaceRepository repository;
  late SpaceBloc bloc;

  setUp(() async {
    await getIt.reset();
    repository = _MockSpaceRepository();
  });

  tearDown(() async {
    if (!bloc.isClosed) await bloc.close();
    await getIt.reset();
  });

  void registerBloc({
    List<SpaceEntity> joined = const [],
    List<SpaceEntity> publicSpaces = const [],
  }) {
    when(() => repository.getJoinedSpaces()).thenAnswer((_) async => joined);
    when(() => repository.watchJoinedSpaces())
        .thenAnswer((_) => const Stream<List<SpaceEntity>>.empty());
    when(
      () => repository.discoverPublicSpaces(
        searchQuery: any(named: 'searchQuery'),
      ),
    ).thenAnswer((_) async => publicSpaces);
    bloc = SpaceBloc(repository: repository);
    getIt.registerSingleton<SpaceBloc>(bloc);
  }

  // Loading uses an infinite CircularProgressIndicator, so avoid pumpAndSettle.
  Future<void> flush(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  testWidgets('Communities V3 chips, accent add button and empty state', (
    tester,
  ) async {
    registerBloc();
    await tester.pumpWidget(
      MaterialApp(theme: hostTheme(), home: const SpaceListPage()),
    );
    await flush(tester);

    final context = tester.element(find.byType(SpaceListPage));
    expect(
      tester.widget<Icon>(find.byIcon(Icons.add)).color,
      AppColors.primaryOf(context),
    );
    expect(find.byType(ChatFilterChip), findsNWidgets(2));
    expect(find.byType(TabBar), findsNothing);
    expect(find.byType(N42EmptyState), findsOneWidget);
    expect(find.text('No communities joined yet'), findsOneWidget);

    await tester.tap(find.text('Explore Communities'));
    await flush(tester);
    expect(find.byType(N42SearchBar), findsOneWidget);
    final discoverChip = tester
        .element(find.text('Discover'))
        .findAncestorWidgetOfExactType<ChatFilterChip>();
    expect(discoverChip?.selected, isTrue);
  });

  testWidgets('community cards use V3 elevCard and host accent join button', (
    tester,
  ) async {
    final space = SpaceEntity(
      id: '!community:example.org',
      name: 'Builders',
      description: 'A test community',
      type: SpaceType.public,
      creatorId: '@owner:example.org',
      memberCount: 12,
      topics: const [],
      createdAt: DateTime.utc(2026, 1, 1),
    );
    registerBloc(joined: [space], publicSpaces: [space]);

    await tester.pumpWidget(
      MaterialApp(theme: hostTheme(), home: const SpaceListPage()),
    );
    await flush(tester);

    final v3Cards = find.byWidgetPredicate((widget) {
      if (widget is! DecoratedBox || widget.decoration is! BoxDecoration) {
        return false;
      }
      final decoration = widget.decoration as BoxDecoration;
      return decoration.borderRadius == BorderRadius.circular(16) &&
          decoration.border == null &&
          decoration.boxShadow?.length == 1 &&
          decoration.boxShadow!.single.offset == const Offset(0, 2) &&
          decoration.boxShadow!.single.blurRadius == 8;
    });
    expect(v3Cards, findsOneWidget);
    expect(find.byType(ListTile), findsNothing);

    await tester.tap(find.text('Discover'));
    await flush(tester);
    expect(find.byType(N42Button), findsOneWidget);
  });

  testWidgets('Create Community page uses V3 inputs and filled submit button', (
    tester,
  ) async {
    registerBloc();
    await tester.pumpWidget(
      MaterialApp(
        theme: hostTheme(),
        home: BlocProvider.value(value: bloc, child: const SpaceCreatePage()),
      ),
    );
    await flush(tester);

    expect(find.byType(N42Button), findsOneWidget);
    expect(find.text('Create Community'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
