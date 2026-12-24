import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/services/contact_sync_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../../domain/repositories/contact_repository.dart';
import '../../widgets/common/common_widgets.dart';
import '../../../core/theme/app_dimensions.dart';

/// 手机通讯录匹配页面
///
/// 从手机通讯录中查找已注册的 Matrix 用户
class PhoneContactsPage extends StatefulWidget {
  const PhoneContactsPage({super.key});

  @override
  State<PhoneContactsPage> createState() => _PhoneContactsPageState();
}

class _PhoneContactsPageState extends State<PhoneContactsPage> {
  late final ContactSyncService _syncService;

  bool _isLoading = true;
  bool _hasPermission = false;
  bool _loadFailed = false;
  List<MatchedContact> _matchedContacts = [];
  List<PhoneContact> _allPhoneContacts = [];

  @override
  void initState() {
    super.initState();
    _syncService = ContactSyncService(getIt<MatrixClientManager>());
    _loadContacts();
  }

  Future<void> _loadContacts() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _loadFailed = false;
    });

    try {
      final result = await _syncService.syncContacts(
        onProgress: (current, total) {
          // 可以用于显示进度
        },
      );
      if (!mounted) return;

      if (!result.success) {
        setState(() {
          _hasPermission = false;
          _isLoading = false;
        });
        return;
      }

      setState(() {
        _hasPermission = true;
        _allPhoneContacts = result.phoneContacts;
        _matchedContacts = result.matchedContacts;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadFailed = true;
        _isLoading = false;
      });
    }
  }

  Future<void> _startDirectChat(String userId) async {
    try {
      final roomId = await getIt<IContactRepository>().startDirectChat(userId);
      if (!mounted) return;
      Navigator.of(context).pop(roomId);
    } catch (e) {
      if (!mounted) return;
      _showError(
        S.of(context)?.contactCreateChatFailed(e.toString()) ??
            'Failed to create chat: $e',
      );
    }
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppColors.errorFill),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: S.of(context)?.ui3FromContacts ?? 'From Contacts',
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return N42Loading(
        message: S.of(context)?.ui3LoadingContacts ?? 'Loading contacts...',
      );
    }

    final l10n = S.of(context);
    // Checked first: a failed read says nothing about the permission.
    if (_loadFailed) {
      return N42EmptyState.error(
        title: l10n?.commonLoadFailed,
        description: l10n?.ui3CheckNetworkRetry,
        buttonText: l10n?.commonRetry,
        onButtonPressed: _loadContacts,
      );
    }

    if (!_hasPermission) {
      return N42EmptyState(
        icon: Icons.contacts_outlined,
        title:
            l10n?.ui3ContactsPermissionRequired ??
            'Contacts Permission Required',
        description: l10n?.ui3ContactsPermissionMessage ?? 'To find friends from your contacts, please allow access to your contacts.',
        buttonText: l10n?.ui3AllowAccess ?? 'Allow Access',
        onButtonPressed: _loadContacts,
      );
    }

    if (_matchedContacts.isEmpty) {
      return N42EmptyState(
        icon: Icons.person_search,
        title: l10n?.ui3NoContactMatches ?? 'No Matches Found',
        description:
            '${l10n?.ui3NoContactMatchesMessage ?? 'None of your contacts are using this app yet. Invite them to join!'}'
            '\n\n${l10n?.ui3ScannedContacts(_allPhoneContacts.length) ?? 'Scanned ${_allPhoneContacts.length} contacts'}',
      );
    }

    return _buildMatchedList();
  }

  Widget _buildMatchedList() {
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: AppDimensions.spacingXL),
      itemCount: _matchedContacts.length + 1,
      itemBuilder: (context, index) => index == 0
          ? Padding(
              padding: const EdgeInsets.all(AppDimensions.spacing),
              child: Text(
                S
                        .of(context)
                        ?.ui3FoundContactMatches(_matchedContacts.length) ??
                    'Found ${_matchedContacts.length} matches from your contacts',
                style: AppTextStyles.listSubtitle.copyWith(
                  color: context.textSecondary,
                ),
              ),
            )
          : _buildMatchTile(_matchedContacts[index - 1]),
    );
  }

  Widget _buildMatchTile(MatchedContact match) {
    final phoneContact = match.phoneContact;
    final displayName = match.matrixDisplayName ?? phoneContact.displayName;

    return ListTile(
      tileColor: context.surfaceColor,
      leading: N42Avatar(
        imageUrl: match.matrixAvatarUrl,
        name: displayName,
        size: 48,
      ),
      title: Text(
        displayName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.listTitle.copyWith(color: context.textPrimary),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            match.matrixUserId,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.listSubtitle.copyWith(
              color: context.textSupporting,
            ),
          ),
          if (phoneContact.displayName != displayName)
            Text(
              S.of(context)?.ui3InContactsAs(phoneContact.displayName) ??
                  'In Contacts: ${phoneContact.displayName}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.listSubtitle.copyWith(
                color: context.textSupporting,
              ),
            ),
        ],
      ),
      isThreeLine: phoneContact.displayName != displayName,
      trailing: OutlinedButton(
        onPressed: () => _startDirectChat(match.matrixUserId),
        style: OutlinedButton.styleFrom(
          foregroundColor: context.textPrimary,
          side: BorderSide(color: context.dividerColor),
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spacing,
          ),
        ),
        child: Text(S.of(context)?.commonChat ?? 'Chat'),
      ),
    );
  }
}
