import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/core/services/red_packet_service.dart';
import 'package:n42_chat/src/domain/entities/red_packet_entity.dart';
import 'package:n42_chat/src/core/theme/app_colors.dart';
import 'package:n42_chat/src/core/theme/app_icons.dart';
import 'package:n42_chat/src/data/datasources/local/preferences_datasource.dart';
import 'package:n42_chat/src/data/datasources/matrix/matrix_client_manager.dart';
import 'package:n42_chat/src/domain/repositories/auth_repository.dart';
import 'package:n42_chat/src/domain/repositories/message_action_repository.dart';
import 'package:n42_chat/src/presentation/blocs/points/points_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/points/points_event.dart';
import 'package:n42_chat/src/presentation/blocs/points/points_state.dart';
import 'package:n42_chat/src/presentation/pages/favorite/favorite_list_page.dart';
import 'package:n42_chat/src/presentation/pages/points/points_dashboard_page.dart';
import 'package:n42_chat/src/presentation/pages/profile/orders_and_cards_page.dart';
import 'package:n42_chat/src/presentation/pages/qrcode/my_qrcode_page.dart';
import 'package:n42_chat/src/presentation/pages/settings/quick_replies_page.dart';

class _MockPreferences extends Mock implements PreferencesDataSource {}

class _MockMessageActionRepository extends Mock
    implements IMessageActionRepository {}

class _MockRedPacketService extends Mock implements IRedPacketService {}

class _MockAuthRepository extends Mock implements IAuthRepository {}

class _MockMatrixClientManager extends Mock implements MatrixClientManager {}

class _MockPointsBloc extends Mock implements PointsBloc {}

class _FakePointsEvent extends Fake implements PointsEvent {}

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

Future<void> _pump(WidgetTester tester, Color seed, Widget child) async {
  tester.view.physicalSize = const Size(1080, 1920);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpWidget(_app(_hostTheme(seed), child));
  await tester.pump();
}

void main() {
  setUpAll(() => registerFallbackValue(_FakePointsEvent()));

  testWidgets('QuickRepliesPage actions follow host accent', (tester) async {
    final prefs = _MockPreferences();
    when(() => prefs.getQuickReplies()).thenAnswer((_) async => const []);
    when(() => prefs.saveQuickReplies(any()))
        .thenAnswer((_) async => Future.value());

    final accents = <Color>[];
    for (final seed in _seeds) {
      await _pump(tester, seed, QuickRepliesPage(storageDataSource: prefs));
      final accent = AppColors.primaryOf(
        tester.element(find.byType(QuickRepliesPage)),
      );
      accents.add(accent);
      expect(tester.widget<Icon>(find.byIcon(Icons.add)).color, accent);
      expect(tester.widget<Icon>(find.byIcon(Icons.more_vert)).color, accent);
    }
    expect(accents.toSet().length, 2);
  });

  testWidgets('Favorites and Orders actions follow host accent', (
    tester,
  ) async {
    await getIt.reset();
    final repo = _MockMessageActionRepository();
    when(() => repo.getSavedMessages()).thenAnswer((_) async => const []);
    getIt.registerSingleton<IMessageActionRepository>(repo);

    final redPacket = _MockRedPacketService();
    when(() => redPacket.getRedPacketHistory())
        .thenAnswer((_) async => <RedPacketEntity>[]);
    getIt.registerSingleton<IRedPacketService>(redPacket);

    final accents = <Color>[];
    for (final seed in _seeds) {
      await _pump(tester, seed, const FavoriteListPage());
      var accent = AppColors.primaryOf(
        tester.element(find.byType(FavoriteListPage)),
      );
      accents.add(accent);
      expect(tester.widget<Icon>(find.byIcon(Icons.search)).color, accent);
      expect(
        tester
            .widget<Icon>(
              find.descendant(
                of: find.byType(AppBar),
                matching: find.byIcon(Icons.add),
              ),
            )
            .color,
        accent,
      );

      await _pump(tester, seed, const OrdersAndCardsPage());
      accent = AppColors.primaryOf(
        tester.element(find.byType(OrdersAndCardsPage)),
      );
      expect(
        tester
            .widget<Icon>(
              find.descendant(
                of: find.byType(AppBar),
                matching: find.byIcon(Icons.history),
              ),
            )
            .color,
        accent,
      );
    }
    expect(accents.toSet().length, 2);
    await getIt.reset();
  });

  testWidgets('My QR Code and Points actions follow host accent', (
    tester,
  ) async {
    await getIt.reset();
    final auth = _MockAuthRepository();
    when(() => auth.getCurrentUserProfile()).thenAnswer((_) async => null);
    getIt.registerSingleton<IAuthRepository>(auth);
    final manager = _MockMatrixClientManager();
    when(() => manager.client).thenReturn(null);
    getIt.registerSingleton<MatrixClientManager>(manager);

    final bloc = _MockPointsBloc();
    when(() => bloc.state).thenReturn(const PointsState());
    when(() => bloc.stream)
        .thenAnswer((_) => const Stream<PointsState>.empty());
    when(() => bloc.add(any())).thenReturn(null);

    final accents = <Color>[];
    for (final seed in _seeds) {
      await _pump(tester, seed, const MyQRCodePage());
      var accent = AppColors.primaryOf(
        tester.element(find.byType(MyQRCodePage)),
      );
      accents.add(accent);
      expect(tester.widget<Icon>(find.byIcon(AppIcons.more)).color, accent);

      await _pump(
        tester,
        seed,
        BlocProvider<PointsBloc>.value(
          value: bloc,
          child: const PointsDashboardPage(
            userId: '@alice:server',
            roomId: '!room:server',
            isAdmin: true,
          ),
        ),
      );
      accent = AppColors.primaryOf(
        tester.element(find.byType(PointsDashboardPage)),
      );
      expect(
        tester.widget<Icon>(find.byIcon(Icons.settings_outlined)).color,
        accent,
      );
    }
    expect(accents.toSet().length, 2);
    await getIt.reset();
  });
}
