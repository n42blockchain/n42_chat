import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/l10n/app_localizations.dart';
import 'package:n42_chat/src/domain/entities/contact_entity.dart';
import 'package:n42_chat/src/domain/entities/group_entity.dart';
import 'package:n42_chat/src/presentation/blocs/bloc_message_keys.dart';
import 'package:n42_chat/src/presentation/blocs/contact/contact_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/contact/contact_event.dart';
import 'package:n42_chat/src/presentation/blocs/contact/contact_state.dart';
import 'package:n42_chat/src/presentation/blocs/group/group_bloc.dart';
import 'package:n42_chat/src/presentation/blocs/group/group_event.dart';
import 'package:n42_chat/src/presentation/blocs/group/group_state.dart';
import 'package:n42_chat/src/presentation/pages/group/bot_settings_page.dart';
import 'package:n42_chat/src/presentation/pages/group/group_list_page.dart';
import 'package:n42_chat/src/presentation/pages/group/group_members_page.dart';
import 'package:n42_chat/src/presentation/pages/group/group_settings_page.dart';
import 'package:n42_chat/src/presentation/pages/group/invite_members_page.dart';

const _room = '!room:hs.test';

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
  Future<void> close() => _controller.close();
}

class _ContactBloc extends Mock implements ContactBloc {
  _ContactBloc(this.state);

  @override
  final ContactState state;
  final events = <ContactEvent>[];

  @override
  Stream<ContactState> get stream => const Stream.empty();

  @override
  void add(ContactEvent event) => events.add(event);

  @override
  Future<void> close() async {}
}

GroupMember _member(String name, [GroupRole role = GroupRole.member]) =>
    GroupMember(userId: '@$name:hs.test', displayName: name, role: role);

Widget _app(GroupBloc group, Widget page, {ContactBloc? contacts}) =>
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: S.localizationsDelegates,
      supportedLocales: S.supportedLocales,
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => MultiBlocProvider(
                providers: [
                  BlocProvider<GroupBloc>.value(value: group),
                  if (contacts != null)
                    BlocProvider<ContactBloc>.value(value: contacts),
                ],
                child: page,
              ),
            ),
          ),
          child: const Text('open'),
        ),
      ),
    );

Future<void> _open(WidgetTester tester, Widget app) async {
  await tester.pumpWidget(app);
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  const loaded = GroupState(
    status: GroupStatus.loaded,
    currentGroup: GroupEntity(
      roomId: _room,
      name: 'Builders',
      memberCount: 3,
      maxMembers: 50,
      canManageBot: true,
      canManageMemberLimit: true,
    ),
  );

  testWidgets('invite page closes once the invites were sent', (tester) async {
    final group = _GroupBloc(loaded);
    final contacts = _ContactBloc(
      const ContactState(
        status: ContactStatus.loaded,
        contacts: [ContactEntity(userId: '@amy:hs.test', displayName: 'Amy')],
      ),
    );
    await _open(
      tester,
      _app(group, const InviteMembersPage(roomId: _room), contacts: contacts),
    );

    await tester.tap(find.text('Amy'));
    await tester.pump();
    await tester.tap(find.text('Invite(1)'));
    await tester.pump();
    expect(group.events.whereType<InviteMembers>().single.userIds, [
      '@amy:hs.test',
    ]);

    group.push(
      loaded.copyWith(
        status: GroupStatus.success,
        successMessage: '${BlocMessageKeys.groupMembersInvited}:1',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(InviteMembersPage), findsNothing);
  });

  testWidgets('typing a contact search sends one request', (tester) async {
    final contacts = _ContactBloc(
      const ContactState(
        status: ContactStatus.loaded,
        contacts: [ContactEntity(userId: '@amy:hs.test', displayName: 'Amy')],
      ),
    );
    await _open(
      tester,
      _app(
        _GroupBloc(loaded),
        const InviteMembersPage(roomId: _room),
        contacts: contacts,
      ),
    );
    for (final text in ['a', 'am', 'amy']) {
      await tester.enterText(find.byType(TextField), text);
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(milliseconds: 300));
    expect(contacts.events.whereType<SearchContacts>().map((e) => e.query), [
      'amy',
    ]);
  });

  testWidgets('member list sorts a copy of the bloc state', (tester) async {
    final members = List<GroupMember>.unmodifiable([
      _member('zoe'),
      _member('bob', GroupRole.admin),
      _member('amy'),
      _member('kim', GroupRole.owner),
      _member('lee', GroupRole.owner),
    ]);
    await _open(
      tester,
      _app(
        _GroupBloc(loaded.copyWith(members: members)),
        const GroupMembersPage(roomId: _room),
      ),
    );
    expect(tester.takeException(), isNull);
    double y(String name) => tester.getTopLeft(find.text(name)).dy;
    final order = ['kim', 'lee', 'bob', 'amy', 'zoe'];
    for (var i = 1; i < order.length; i++) {
      expect(y(order[i]), greaterThan(y(order[i - 1])));
    }
  });

  testWidgets('member list stays and keeps the search while reloading', (
    tester,
  ) async {
    final state = loaded.copyWith(members: [_member('amy'), _member('zoe')]);
    final bloc = _GroupBloc(state);
    await _open(tester, _app(bloc, const GroupMembersPage(roomId: _room)));
    await tester.enterText(find.byType(TextField), 'zo');
    await tester.pump();
    bloc.push(state.copyWith(status: GroupStatus.loading));
    await tester.pump();
    await tester.pump();
    expect(find.text('zoe'), findsOneWidget);
    expect(find.text('amy'), findsNothing);
  });

  testWidgets('group list survives a failed action and offers retry', (
    tester,
  ) async {
    final bloc = _GroupBloc(const GroupState(status: GroupStatus.loading));
    await tester.pumpWidget(_app(bloc, const GroupListPage()));
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    bloc.push(
      const GroupState(status: GroupStatus.error, errorMessage: 'offline'),
    );
    await tester.pumpAndSettle();
    expect(find.text('No groups'), findsNothing);
    await tester.tap(find.text('Retry'));
    expect(bloc.events.whereType<LoadGroups>(), hasLength(2));

    bloc.push(
      const GroupState(
        status: GroupStatus.error,
        errorMessage: 'could not leave',
        groups: [GroupEntity(roomId: _room, name: 'Builders', memberCount: 3)],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Builders'), findsOneWidget);
  });

  testWidgets('bot settings opened from group settings has its bloc', (
    tester,
  ) async {
    await _open(
      tester,
      _app(_GroupBloc(loaded), const GroupSettingsPage(roomId: _room)),
    );
    await tester.ensureVisible(find.text('Bot Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bot Settings'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final page = tester.element(find.byType(BotSettingsPage));
    expect(() => page.read<GroupBloc>(), returnsNormally);
  });

  testWidgets('an unusable member limit does not lift the limit', (
    tester,
  ) async {
    final bloc = _GroupBloc(loaded);
    await _open(tester, _app(bloc, const GroupSettingsPage(roomId: _room)));
    await tester.ensureVisible(find.text('Member Limit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Member Limit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '5o');
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(bloc.events.whereType<SetMaxMembers>(), isEmpty);
  });
}
