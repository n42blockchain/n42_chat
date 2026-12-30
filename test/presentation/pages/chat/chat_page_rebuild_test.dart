import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart' as matrix;
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/core/services/voice_service.dart';
import 'package:n42_chat/src/data/datasources/local/preferences_datasource.dart';
import 'package:n42_chat/src/data/datasources/matrix/matrix_client_manager.dart';
import 'package:n42_chat/src/domain/entities/conversation_entity.dart';
import 'package:n42_chat/src/domain/entities/message_entity.dart';
import 'package:n42_chat/src/domain/entities/user_entity.dart';
import 'package:n42_chat/src/domain/repositories/auth_repository.dart';
import 'package:n42_chat/src/domain/repositories/group_repository.dart';
import 'package:n42_chat/src/presentation/blocs/chat/chat_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/chat/chat_event.dart';
import 'package:n42_chat/src/presentation/blocs/chat/chat_state.dart';
import 'package:n42_chat/src/presentation/blocs/contact/contact_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/contact/contact_event.dart';
import 'package:n42_chat/src/presentation/blocs/contact/contact_state.dart';
import 'package:n42_chat/src/presentation/pages/chat/chat_page.dart';
import 'package:n42_chat/src/presentation/pages/chat/message_item.dart';
import 'package:n42_chat/src/presentation/widgets/chat/chat_input_bar.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Chat extends MockBloc<ChatEvent, ChatState> implements ChatBloc {}

class _Contacts extends MockBloc<ContactEvent, ContactState>
    implements ContactBloc {}

class _Manager extends Mock implements MatrixClientManager {}

class _Client extends Mock implements matrix.Client {}

class _Auth extends Mock
    implements IAuthRepository, IAccountBoundDeletionLifecycle {}

class _Voice extends Mock implements VoiceService {}

class _Groups extends Mock implements IGroupRepository {}

MessageEntity _msg(
  int i, {
  String? content,
  MessageStatus status = MessageStatus.sent,
  bool mine = false,
}) => MessageEntity(
  id: 'm$i',
  roomId: '!room:hs',
  senderId: mine ? '@me:hs' : '@bob:hs',
  senderName: mine ? 'Me' : 'Bob',
  content: content ?? 'text $i',
  type: MessageType.text,
  timestamp: DateTime(2026, 12, 24, 9).add(Duration(seconds: i)),
  isFromMe: mine,
  status: status,
);

/// Newest first, as the bloc keeps them.
List<MessageEntity> _history(int count) => [
  for (var i = count - 1; i >= 0; i--) _msg(i, mine: i.isOdd),
];

void main() {
  late StreamController<ChatState> states;
  final rebuilt = <String>[];

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await getIt.reset();
    final manager = _Manager();
    final client = _Client();
    final auth = _Auth();
    final groups = _Groups();
    when(() => manager.client).thenReturn(client);
    when(() => client.userID).thenReturn('@me:hs');
    when(() => client.homeserver).thenReturn(Uri.parse('https://hs'));
    when(() => client.accessToken).thenReturn('token');
    when(() => client.deviceID).thenReturn(null);
    when(client.isLogged).thenReturn(true);
    when(() => auth.currentAccountGeneration).thenReturn(
      AuthSessionInvalidation(
        userId: '@me:hs',
        homeserver: Uri.parse('https://hs'),
        deviceId: null,
        isCurrent: () => true,
        matchesClient: (_) => true,
      ),
    );
    when(() => auth.loginStateStream)
        .thenAnswer((_) => const Stream<bool>.empty());
    when(() => auth.currentUser)
        .thenReturn(const UserEntity(userId: '@me:hs', displayName: 'Me'));
    when(() => groups.getGroupMembers(any())).thenAnswer((_) async => []);
    getIt
      ..registerSingleton<PreferencesDataSource>(PreferencesDataSource())
      ..registerSingleton<MatrixClientManager>(manager)
      ..registerSingleton<IAuthRepository>(auth)
      ..registerSingleton<IGroupRepository>(groups);
    states = StreamController<ChatState>.broadcast();
  });
  tearDown(() async {
    debugOnRebuildDirtyWidget = null;
    unawaited(states.close());
    await getIt.reset();
  });

  Future<ChatState> pump(WidgetTester tester, {bool canSend = true}) async {
    final initial = ChatState(
      roomId: '!room:hs',
      messages: _history(40),
      canSendMessages: canSend,
    );
    final chat = _Chat();
    final contacts = _Contacts();
    when(() => chat.isClosed).thenReturn(false);
    when(() => chat.captureCurrentSession()).thenReturn(() => true);
    whenListen(chat, states.stream, initialState: initial);
    whenListen(
      contacts,
      const Stream<ContactState>.empty(),
      initialState: const ContactState(),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: S.localizationsDelegates,
        supportedLocales: S.supportedLocales,
        home: MultiBlocProvider(
          providers: [
            BlocProvider<ChatBloc>.value(value: chat),
            BlocProvider<ContactBloc>.value(value: contacts),
          ],
          child: const ChatPage(
            conversation: ConversationEntity(id: '!room:hs', name: 'Bob'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    rebuilt.clear();
    debugOnRebuildDirtyWidget = (element, _) {
      final widget = element.widget;
      if (widget is MessageItem) rebuilt.add(widget.message.id);
    };
    return initial;
  }

  // Lets the draft timers and snack bars finish before the test ends.
  Future<void> finish(WidgetTester tester) async {
    debugOnRebuildDirtyWidget = null;
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  testWidgets('typing, sync and receipts leave unchanged messages alone', (
    tester,
  ) async {
    final initial = await pump(tester);
    final mounted = tester.widgetList(find.byType(MessageItem)).length;

    states.add(initial.copyWith(isSending: true));
    await tester.pumpAndSettle();
    final forSending = [...rebuilt];
    rebuilt.clear();

    states.add(initial.copyWith(typingUsers: ['Bob']));
    await tester.pump();
    await tester.pump();
    final forTyping = [...rebuilt];
    rebuilt.clear();
    states.add(initial);
    await tester.pumpAndSettle();
    rebuilt.clear();

    final receipt = [..._history(40)];
    receipt[0] = _msg(39, mine: true, status: MessageStatus.read);
    states.add(initial.copyWith(messages: receipt));
    await tester.pumpAndSettle();
    final forReceipt = [...rebuilt];
    rebuilt.clear();

    states.add(initial.copyWith(messages: [_msg(40), ...receipt]));
    await tester.pumpAndSettle();
    final forNew = [...rebuilt];
    await finish(tester);

    // ignore: avoid_print
    print(
      '$mounted mounted; rebuilt: sending ${forSending.length}, '
      'typing ${forTyping.length}, receipt ${forReceipt.length}, '
      'new message ${forNew.length}',
    );
    expect(forSending, isEmpty);
    // A row that enters the viewport may be built; none is built twice.
    expect(forTyping.length, lessThanOrEqualTo(1));
    expect(forReceipt, ['m39']);
    expect(forNew, contains('m40'));
    expect(forNew.length, lessThanOrEqualTo(2));
  });

  testWidgets('one failure shows one snack bar', (tester) async {
    final initial = await pump(tester);
    final failed = initial.copyWith(error: 'Failed to pin message');
    states.add(failed);
    await tester.pump();
    states.add(failed.copyWith(typingUsers: ['Bob']));
    await tester.pump();
    states.add(failed.copyWith(typingUsers: []));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Failed to pin message'), findsOneWidget);
    // Past the first bar's lifetime a queued duplicate would show up.
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Failed to pin message'), findsNothing);
    await finish(tester);
  });

  testWidgets('the composer follows the posting permission', (tester) async {
    final initial = await pump(tester);
    expect(find.byType(ChatInputBar), findsOneWidget);
    states.add(initial.copyWith(canSendMessages: false));
    await tester.pumpAndSettle();
    expect(find.byType(ChatInputBar), findsNothing);
    states.add(initial);
    await tester.pumpAndSettle();
    expect(find.byType(ChatInputBar), findsOneWidget);
    await finish(tester);
  });

  testWidgets('a new incoming message is announced once', (tester) async {
    final initial = await pump(tester);
    tester.takeAnnouncements();
    states.add(
      initial.copyWith(
        messages: [
          _msg(40, content: 'dinner?'),
          ..._history(40),
        ],
      ),
    );
    await tester.pumpAndSettle();
    final said = tester.takeAnnouncements().map((a) => a.message).toList();
    expect(said, hasLength(1));
    expect(said.single, contains('dinner?'));

    // Older history loaded above is not news.
    states.add(
      initial.copyWith(
        messages: [
          _msg(40, content: 'dinner?'),
          ..._history(40),
          _msg(-1, content: 'old'),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeAnnouncements(), isEmpty);
    await finish(tester);
  });

  testWidgets('closing the composer while recording releases the microphone', (
    tester,
  ) async {
    final voice = _Voice();
    when(voice.initialize).thenAnswer((_) async => true);
    when(voice.startRecording).thenAnswer((_) async => true);
    when(voice.cancelRecording).thenAnswer((_) async {});
    when(() => voice.recordingStateStream)
        .thenAnswer((_) => const Stream.empty());
    when(voice.checkPermissionStatus)
        .thenAnswer((_) async => PermissionStatus.granted);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: S.localizationsDelegates,
        supportedLocales: S.supportedLocales,
        home: Scaffold(body: ChatInputBar(voiceService: voice)),
      ),
    );
    await tester.tap(find.byIcon(Icons.mic));
    await tester.pumpAndSettle();
    await tester.startGesture(tester.getCenter(find.text('Hold to talk')));
    await tester.pump();
    verify(voice.startRecording).called(1);
    await tester.pumpWidget(const SizedBox());
    verify(voice.cancelRecording).called(1);
  });

  testWidgets('a closed composer stops listening to the shared controller', (
    tester,
  ) async {
    final controller = TextEditingController();
    final focus = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focus.dispose);
    final changes = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: S.localizationsDelegates,
        supportedLocales: S.supportedLocales,
        home: Scaffold(
          body: ChatInputBar(
            controller: controller,
            focusNode: focus,
            onChanged: changes.add,
          ),
        ),
      ),
    );
    await tester.pumpWidget(const SizedBox());
    controller.text = 'after close';
    expect(tester.takeException(), isNull);
    expect(changes, isEmpty);
  });
}
