import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/src/core/di/injection.dart';
import 'package:n42_chat/src/domain/entities/group_entity.dart';
import 'package:n42_chat/src/domain/repositories/group_repository.dart';
import 'package:n42_chat/src/presentation/widgets/chat/member_picker_sheet.dart';

class _GroupRepository extends Mock implements IGroupRepository {}

void main() {
  testWidgets('a member whose name starts with an emoji is listed', (
    tester,
  ) async {
    final repository = _GroupRepository();
    when(() => repository.getGroupMembers('!room:s')).thenAnswer(
      (_) async => const [GroupMember(userId: '@a:s', displayName: '😀 Ann')],
    );
    getIt.registerSingleton<IGroupRepository>(repository);
    addTearDown(() => getIt.unregister<IGroupRepository>());

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MemberPickerSheet(
            roomId: '!room:s',
            isDark: false,
            onMemberSelected: (_, _) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('😀'), findsOneWidget);
  });
}
