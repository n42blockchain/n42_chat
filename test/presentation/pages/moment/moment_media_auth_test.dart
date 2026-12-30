import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart' show Client;
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/core/utils/matrix_utils.dart' as mx_utils;
import 'package:n42_chat/src/data/datasources/matrix/matrix_client_manager.dart';
import 'package:n42_chat/src/domain/entities/moment_entity.dart';
import 'package:n42_chat/src/presentation/blocs/contact/contact_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/contact/contact_state.dart';
import 'package:n42_chat/src/presentation/blocs/moment/moment_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/moment/moment_state.dart';
import 'package:n42_chat/src/presentation/pages/moment/moment_detail_page.dart';
import 'package:n42_chat/src/presentation/pages/moment/moment_list_page.dart';

class _Manager extends Mock implements MatrixClientManager {}

class _Client extends Mock implements Client {}

class _Moments extends Mock implements MomentBloc {}

class _Contacts extends Mock implements ContactBloc {}

void main() {
  const own = 'https://hs.test/_matrix/client/v1/media/download/hs.test/a';
  const foreign = 'https://evil.test/a.jpg';
  late _Client client;
  late MomentEntity moment;
  late _Moments bloc;

  setUp(() async {
    await getIt.reset();
    client = _Client();
    when(() => client.accessToken).thenReturn('secret');
    when(() => client.homeserver).thenReturn(Uri.parse('https://hs.test'));
    final manager = _Manager();
    when(() => manager.client).thenReturn(client);
    getIt.registerSingleton<MatrixClientManager>(manager);
    moment = MomentEntity(
      id: 'm',
      userId: '@a:x',
      userName: 'Alice',
      timestamp: DateTime(2026),
      media: [
        for (final url in [own, foreign])
          MomentMedia(url: url, httpUrl: url, type: MomentMediaType.image),
        // Video posters are poster-supplied as well.
        for (final url in [own, foreign])
          MomentMedia(
            url: url,
            httpUrl: url,
            thumbnailUrl: '$url?thumbnail',
            type: MomentMediaType.video,
          ),
      ],
    );
    bloc = _Moments();
    when(() => bloc.state)
        .thenReturn(MomentState(moments: [moment], hasMore: false));
    when(() => bloc.stream).thenAnswer((_) => const Stream.empty());
    when(bloc.close).thenAnswer((_) async {});
    getIt.registerFactory<MomentBloc>(() => bloc);
  });
  tearDown(getIt.reset);

  Future<void> pump(WidgetTester tester, Widget page) async {
    final contacts = _Contacts();
    when(() => contacts.state).thenReturn(const ContactState.initial());
    when(() => contacts.stream).thenAnswer((_) => const Stream.empty());
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: S.localizationsDelegates,
        supportedLocales: S.supportedLocales,
        builder: (_, child) => MultiBlocProvider(
          providers: [
            BlocProvider<ContactBloc>.value(value: contacts),
            BlocProvider<MomentBloc>.value(value: bloc),
          ],
          child: child!,
        ),
        home: page,
      ),
    );
    await tester.pump();
  }

  /// Checks every remote image on screen and returns the hosts seen.
  Set<String> checkImages(WidgetTester tester) {
    final hosts = <String>{};
    for (final image in tester.widgetList<CachedNetworkImage>(
      find.byType(CachedNetworkImage),
    )) {
      final host = Uri.parse(image.imageUrl).host;
      hosts.add(host);
      expect(
        image.httpHeaders?['Authorization'],
        host == 'hs.test' ? 'Bearer secret' : isNull,
        reason: image.imageUrl,
      );
    }
    return hosts;
  }

  test('a poster-supplied web address is passed through unchanged', () {
    expect(
      mx_utils.MatrixUtils.getMediaDownloadUrl(foreign, client: client),
      foreign,
    );
  });

  testWidgets('the feed sends the token only to the homeserver', (
    tester,
  ) async {
    await pump(tester, const MomentListPage());
    expect(checkImages(tester), {'hs.test', 'evil.test'});
  });

  testWidgets('the detail page sends the token only to the homeserver', (
    tester,
  ) async {
    await pump(tester, MomentDetailPage(moment: moment));
    expect(checkImages(tester), {'hs.test', 'evil.test'});
  });

  for (final index in [0, 1]) {
    testWidgets('the full-screen viewer checks the host, image $index', (
      tester,
    ) async {
      await pump(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => openMomentMedia(context, moment, index),
            child: const Text('open'),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(checkImages(tester), {index == 0 ? 'hs.test' : 'evil.test'});
    });
  }
}
