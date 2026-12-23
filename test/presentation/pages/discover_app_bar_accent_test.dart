import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/theme/app_colors.dart';
import 'package:n42_chat/src/domain/entities/mini_app_entity.dart';
import 'package:n42_chat/src/domain/entities/moment_entity.dart';
import 'package:n42_chat/src/domain/repositories/moment_repository.dart';
import 'package:n42_chat/src/presentation/blocs/moment/moment_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/moment/moment_state.dart';
import 'package:n42_chat/src/presentation/pages/discover/nearby_page.dart';
import 'package:n42_chat/src/presentation/pages/game/widgets/game_scaffold.dart';
import 'package:n42_chat/src/presentation/pages/mini_app/mini_app_page.dart';
import 'package:n42_chat/src/presentation/pages/moment/moment_detail_page.dart';

class _MockMomentBloc extends Mock implements MomentBloc {}

class _MockMomentRepository extends Mock implements IMomentRepository {}

const _seeds = [Color(0xFF00B341), Color(0xFF8B5CF6)];

ThemeData _hostTheme(Color seed) => ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.light(primary: seed),
  scaffoldBackgroundColor: const Color(0xFFF5F6F8),
);

Widget _app(ThemeData theme, Widget child) => MaterialApp(
  theme: theme,
  locale: const Locale('en'),
  localizationsDelegates: S.localizationsDelegates,
  supportedLocales: S.supportedLocales,
  home: child,
);

void main() {
  testWidgets('GameScaffold app bar actions follow host accent', (
    tester,
  ) async {
    final accents = <Color>[];
    for (final seed in _seeds) {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        _app(
          _hostTheme(seed),
          GameScaffold(
            title: 'Game',
            score: 10,
            child: const SizedBox.shrink(),
            onRestart: () {},
            onPause: () {},
          ),
        ),
      );
      final context = tester.element(find.byType(GameScaffold));
      final accent = AppColors.primaryOf(context);
      accents.add(accent);
      expect(tester.widget<Icon>(find.byIcon(Icons.refresh)).color, accent);
      expect(tester.widget<Icon>(find.byIcon(Icons.pause)).color, accent);
    }
    expect(accents.toSet().length, 2);
  });

  testWidgets('MomentDetailPage app bar actions follow host accent', (
    tester,
  ) async {
    final moment = MomentEntity(
      id: 'm-1',
      userId: '@author:server.com',
      userName: 'Author',
      content: 'Test moment',
      timestamp: DateTime(2025, 6, 1),
    );
    final bloc = _MockMomentBloc();
    when(() => bloc.state).thenReturn(MomentState(moments: [moment]));
    when(() => bloc.stream)
        .thenAnswer((_) => const Stream<MomentState>.empty());

    final accents = <Color>[];
    for (final seed in _seeds) {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        _app(
          _hostTheme(seed),
          BlocProvider<MomentBloc>.value(
            value: bloc,
            child: MomentDetailPage(moment: moment),
          ),
        ),
      );
      final context = tester.element(find.byType(MomentDetailPage));
      final accent = AppColors.primaryOf(context);
      accents.add(accent);
      expect(
        tester.widget<Icon>(find.byIcon(Icons.flag_outlined)).color,
        accent,
      );
      expect(
        tester.widget<Icon>(find.byIcon(Icons.share_outlined)).color,
        accent,
      );
    }
    expect(accents.toSet().length, 2);
  });

  testWidgets('NearbyPage refresh action follows host accent', (tester) async {
    final repo = _MockMomentRepository();
    when(() => repo.getMoments(limit: 100))
        .thenAnswer((_) async => const <MomentEntity>[]);

    final accents = <Color>[];
    for (final seed in _seeds) {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        _app(
          _hostTheme(seed),
          NearbyPage(
            key: ValueKey(seed),
            momentRepository: repo,
            locationLoader: () async => const NearbyCoordinate(0, 0),
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('nearby-enable')));
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(NearbyPage));
      final accent = AppColors.primaryOf(context);
      accents.add(accent);
      expect(tester.widget<Icon>(find.byIcon(Icons.refresh)).color, accent);
    }
    expect(accents.toSet().length, 2);
  });

  testWidgets('MiniAppPage refresh action follows host accent', (tester) async {
    final app = MiniAppEntity(
      id: 'mini-app',
      name: 'Mini App',
      description: 'desc',
      url: 'https://mini.n42.world',
      iconUrl: 'icon',
      category: MiniAppCategory.tools,
    );
    final accents = <Color>[];
    for (final seed in _seeds) {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        _app(_hostTheme(seed), MiniAppPage(app: app, roomId: '')),
      );
      await tester.pump();
      final context = tester.element(find.byType(MiniAppPage));
      final accent = AppColors.primaryOf(context);
      accents.add(accent);
      expect(
        tester
            .widget<Icon>(
              find.descendant(
                of: find.byType(AppBar),
                matching: find.byIcon(Icons.refresh),
              ),
            )
            .color,
        accent,
      );
    }
    expect(accents.toSet().length, 2);
  });
}
