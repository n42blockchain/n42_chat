import 'package:flutter/material.dart';

import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../../data/datasources/matrix/contact_privacy_service.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../domain/entities/contact_entity.dart';
import '../../../domain/repositories/contact_repository.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/detail_group.dart';
import 'contact_tile.dart';
import 'contact_detail_page.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/contact/contact_bloc.dart';
import '../../../core/utils/debug_log.dart';

/// 仅聊天的朋友列表页面
class ChatOnlyFriendsPage extends StatefulWidget {
  const ChatOnlyFriendsPage({super.key});

  @override
  State<ChatOnlyFriendsPage> createState() => _ChatOnlyFriendsPageState();
}

class _ChatOnlyFriendsPageState extends State<ChatOnlyFriendsPage> {
  List<ContactEntity> _chatOnlyFriends = [];
  bool _isLoading = true;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _loadChatOnlyFriends();
  }

  Future<void> _loadChatOnlyFriends() async {
    try {
      final privacy = ContactPrivacyService(getIt<MatrixClientManager>());
      final allContacts = await getIt<IContactRepository>().getContacts();
      if (allContacts.isNotEmpty) await privacy.load(allContacts.first.userId);
      final chatOnlyIds = allContacts
          .where((c) => privacy.forUser(c.userId)['chatOnly'] == true)
          .map((c) => c.userId)
          .toSet();

      if (mounted) {
        setState(() {
          _chatOnlyFriends = allContacts
              .where((c) => chatOnlyIds.contains(c.userId))
              .toList();
          _isLoading = false;
          _loadFailed = false;
        });
      }
    } catch (e) {
      debugLog('Failed to load chat-only friends: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadFailed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: S.of(context)?.contactChatOnlyFriends ?? 'Chat-only Friends',
      ),
      body: _isLoading
          ? const PeopleListSkeleton()
          : _loadFailed && _chatOnlyFriends.isEmpty
          ? N42EmptyState.error(
              title: S.of(context)?.commonLoadFailed,
              description: S.of(context)?.ui3CheckNetworkRetry,
              buttonText: S.of(context)?.commonRetry,
              onButtonPressed: () {
                setState(() => _isLoading = true);
                _loadChatOnlyFriends();
              },
            )
          : _chatOnlyFriends.isEmpty
          ? N42EmptyState(
              icon: Icons.person_outline,
              title:
                  S.of(context)?.contactNoChatOnlyFriends ??
                  'No chat-only friends',
            )
          : ListView.builder(
              padding: const EdgeInsets.symmetric(
                vertical: AppDimensions.spacingS,
              ),
              itemCount: _chatOnlyFriends.length,
              itemBuilder: (context, index) {
                final contact = _chatOnlyFriends[index];
                return ContactTile(
                  contact: contact,
                  onTap: () async {
                    final bloc = context.read<ContactBloc>();
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => BlocProvider.value(
                          value: bloc,
                          child: ContactDetailPage(
                            userId: contact.userId,
                            displayName: contact.effectiveDisplayName,
                            avatarUrl: contact.avatarUrl,
                          ),
                        ),
                      ),
                    );
                    if (mounted) await _loadChatOnlyFriends();
                  },
                );
              },
            ),
    );
  }
}
