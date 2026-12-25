import '../../../data/datasources/matrix/message/encrypted_send_guard.dart';

import 'package:flutter/material.dart';

import '../../../core/services/friend_details_store.dart';
import '../../../data/datasources/local/secure_storage_datasource.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../../domain/repositories/contact_repository.dart';
import '../../../domain/repositories/message_repository.dart';
import '../../blocs/contact/contact_block_origin.dart';
import '../../blocs/contact/contact_bloc.dart';
import '../../blocs/contact/contact_event.dart';
import '../../blocs/contact/contact_state.dart';
import '../../widgets/chat/contact_card_select_sheet.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/me_style_widgets.dart';
import '../../widgets/common/user_report_dialog.dart';
import 'contact_detail_page.dart';
import 'contact_permissions_page.dart';
import '../../../core/utils/debug_log.dart';

import '../../../core/theme/app_dimensions.dart';

/// 联系人设置页面（仿微信 - 图二）
class ContactSettingsPage extends StatefulWidget {
  final String userId;
  final String displayName;
  final bool isStarred;
  final void Function(bool)? onStarChanged;

  const ContactSettingsPage({
    super.key,
    required this.userId,
    required this.displayName,
    this.isStarred = false,
    this.onStarChanged,
  });

  @override
  State<ContactSettingsPage> createState() => _ContactSettingsPageState();
}

class _ContactSettingsPageState extends State<ContactSettingsPage> {
  late final ContactBlockOrigin? _blockOrigin;
  late bool _isStarred;
  bool _isBlocked = false;
  bool _isDeleting = false;
  bool _isUpdatingBlock = false;
  bool _isUpdatingStar = false;
  bool _starLoaded = false;
  String? _starAccountId;
  String? _starHomeserver;

  @override
  void initState() {
    super.initState();
    _blockOrigin = ContactBlockOrigin.capture();
    _isStarred = widget.isStarred;
    _loadStar();
    try {
      // Blocking leaves direct rooms, so blocked users may not be in contacts.
      _isBlocked = getIt<IContactRepository>().isUserIgnored(widget.userId);
    } catch (_) {
      _isBlocked = false;
    }
  }

  Future<void> _loadStar() async {
    try {
      final session = await SecureStorageDataSource().getSession();
      if (session == null) return;
      final details = await FriendDetailsStore(
        session['homeserver']!,
        session['userId']!,
        widget.userId,
      ).load();
      final current = await SecureStorageDataSource().getSession();
      if (current?['userId'] != session['userId'] ||
          current?['homeserver'] != session['homeserver'])
        return;
      _starAccountId = session['userId'];
      _starHomeserver = session['homeserver'];
      if (mounted)
        setState(() {
          _isStarred = details['starred'] == true;
          _starLoaded = true;
        });
    } catch (_) {
      // Leave saving disabled until the owning account is available.
    }
  }

  Future<void> _updateStar(bool starred) async {
    if (_isUpdatingStar || !_starLoaded) return;
    setState(() => _isUpdatingStar = true);
    try {
      final storage = SecureStorageDataSource();
      final session = await storage.getSession();
      if (session == null ||
          session['userId'] != _starAccountId ||
          session['homeserver'] != _starHomeserver)
        throw StateError('Account changed');
      final store = FriendDetailsStore(
        session['homeserver']!,
        session['userId']!,
        widget.userId,
      );
      final details = await store.load();
      final current = await storage.getSession();
      if (current?['userId'] != session['userId'] ||
          current?['homeserver'] != session['homeserver'])
        throw StateError('Account changed');
      await store.save({...details, 'starred': starred});
      final savedSession = await storage.getSession();
      if (!mounted ||
          savedSession?['userId'] != _starAccountId ||
          savedSession?['homeserver'] != _starHomeserver)
        return;
      setState(() => _isStarred = starred);
      widget.onStarChanged?.call(starred);
      context.read<ContactBloc>().add(const RefreshContacts());
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(S.of(context)?.commonSaveFailed ?? 'Failed to save'),
          ),
        );
    } finally {
      if (mounted) setState(() => _isUpdatingStar = false);
    }
  }

  Future<void> _updateBlock(bool blocked) async {
    if (_isUpdatingBlock) return;
    final origin = _blockOrigin;
    setState(() => _isUpdatingBlock = true);
    try {
      if (origin == null || !origin.isCurrent) {
        throw StateError('Matrix account changed');
      }
      final repository = getIt<IContactRepository>();
      if (blocked) {
        await repository.ignoreUser(widget.userId);
      } else {
        await repository.unignoreUser(widget.userId);
      }
      if (!mounted || !origin.isCurrent) return;
      setState(() => _isBlocked = blocked);
      context.read<ContactBloc>().add(const RefreshContacts());
    } catch (_) {
      if (!mounted || (origin != null && !origin.isCurrent)) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(S.of(context)?.commonSaveFailed ?? 'Failed to save'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isUpdatingBlock = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = context.pageBackground;

    return BlocListener<ContactBloc, ContactState>(
      listenWhen: (previous, current) =>
          _isDeleting &&
          (previous.status != current.status ||
              previous.deletedUserId != current.deletedUserId ||
              previous.errorMessage != current.errorMessage),
      listener: (context, state) {
        if (!_isDeleting) {
          return;
        }

        if (state.status == ContactStatus.deleted &&
            state.deletedUserId == widget.userId) {
          setState(() {
            _isDeleting = false;
          });
          final navigator = Navigator.of(context);
          navigator.pop();
          if (navigator.canPop()) {
            navigator.pop();
          }
        } else if (state.status == ContactStatus.error) {
          setState(() {
            _isDeleting = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage ?? ''),
              backgroundColor: AppColors.errorFill,
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: bgColor,
        appBar: N42AppBar(title: S.of(context)?.commonSettings ?? 'Settings'),
        body: Stack(
          children: [
            AbsorbPointer(
              absorbing: _isDeleting,
              child: ListView(
                padding: mePagePadding,
                children: [
                  meGroupCard(
                    context,
                    children: [
                      meMenuItem(
                        context,
                        icon: Icons.edit_outlined,
                        title:
                            S.of(context)?.contactEditRemark ?? 'Edit Remark',
                        onTap: _openEditRemark,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.spacingM),
                  meGroupCard(
                    context,
                    children: [
                      meMenuItem(
                        context,
                        icon: Icons.admin_panel_settings_outlined,
                        title:
                            S.of(context)?.contactSetPermissions ??
                            'Set Permissions',
                        onTap: _openPermissions,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.spacingM),
                  meGroupCard(
                    context,
                    children: [
                      meMenuItem(
                        context,
                        icon: Icons.share_outlined,
                        title:
                            S.of(context)?.contactRecommendToFriend ??
                            'Share contact',
                        onTap: _shareContact,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.spacingM),
                  meGroupCard(
                    context,
                    children: [
                      meSwitchMenuItem(
                        context,
                        icon: Icons.star_outline,
                        title:
                            S.of(context)?.contactSetAsStarred ??
                            'Set as Starred',
                        value: _isStarred,
                        enabled: !_isUpdatingStar && _starLoaded,
                        onChanged: _updateStar,
                      ),
                      meDivider(context),
                      meSwitchMenuItem(
                        context,
                        icon: Icons.block,
                        title:
                            S.of(context)?.contactAddToBlocklist ??
                            'Add to Blocklist',
                        value: _isBlocked,
                        enabled: !_isUpdatingBlock,
                        onChanged: _updateBlock,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.spacingM),
                  meGroupCard(
                    context,
                    children: [
                      meMenuItem(
                        context,
                        icon: Icons.report_outlined,
                        title: S.of(context)?.commonReport ?? 'Report',
                        onTap: _showReportDialog,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.spacingL),
                  meGroupCard(
                    context,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(AppDimensions.spacing),
                        child: N42Button.danger(
                          text:
                              S.of(context)?.contactDeleteContact ??
                              'Delete Contact',
                          onPressed: _showDeleteConfirm,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (_isDeleting)
              const ColoredBox(
                color: Color(0x80000000),
                child: Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }

  void _openPermissions() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ContactPermissionsPage(
          userId: widget.userId,
          displayName: widget.displayName,
        ),
      ),
    );
  }

  Future<void> _shareContact() async {
    final isDark = context.isDarkMode;
    final l10n = S.of(context);
    final currentContact = context
        .read<ContactBloc>()
        .state
        .contacts
        .where((c) => c.userId == widget.userId)
        .firstOrNull;
    final displayName = currentContact?.effectiveDisplayName.isNotEmpty == true
        ? currentContact!.effectiveDisplayName
        : widget.displayName;

    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ContactCardSelectSheet(
        isDark: isDark,
        selectContactText:
            l10n?.contactSelectFriendToRecommend ??
            'Select friend to recommend',
        searchContactHintText: l10n?.commonSearchContacts ?? 'Search contacts',
        noContactsFoundText:
            l10n?.contactNoContactsFound ?? 'No contacts found',
        excludeUserId: widget.userId,
      ),
    );

    if (result == null || !mounted) return;

    final targetUserId = result['id'] as String;
    final targetDisplayName = result['name'] as String;

    try {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Text(l10n?.contactSendingCard ?? 'Sending contact card...'),
            ],
          ),
          duration: const Duration(seconds: 2),
        ),
      );

      final contactRepository = getIt<IContactRepository>();
      final messageRepository = getIt<IMessageRepository>();
      final roomId = await contactRepository.startDirectChat(targetUserId);
      final eventId = await messageRepository.sendContactCard(
        roomId,
        userId: widget.userId,
        displayName: displayName,
        avatarUrl: currentContact?.avatarUrl,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();

      if (eventId == null || eventId.isEmpty) {
        throw StateError('Failed to send contact card');
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n?.contactRecommendedCardTo(displayName, targetDisplayName) ??
                'Recommended $displayName\'s card to $targetDisplayName',
          ),
          backgroundColor: ChatContrast.fillForWhiteText(AppColors.success),
        ),
      );
    } catch (e) {
      debugLog('Share contact error: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is EncryptedSendNotReady
                ? (l10n?.chatEncryptionNotReady ??
                      'Secure connection is not ready. Please retry.')
                : (l10n?.contactRecommendFailed(e.toString()) ??
                      'Recommend failed: $e'),
          ),
          backgroundColor: AppColors.errorFill,
        ),
      );
    }
  }

  void _showReportDialog() {
    showUserReportDialog(context, userId: widget.userId);
  }

  void _openEditRemark() {
    // 获取当前的 ContactBloc
    ContactBloc? contactBloc;
    try {
      contactBloc = context.read<ContactBloc>();
    } catch (e) {
      // ContactBloc 可能不可用
      debugLog('Error: $e');
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) {
          final page = FriendInfoPage(
            userId: widget.userId,
            displayName: widget.displayName,
          );

          if (contactBloc != null) {
            return BlocProvider.value(value: contactBloc, child: page);
          }
          return page;
        },
      ),
    );
  }

  void _showDeleteConfirm() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: dialogContext.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
        ),
        title: Text(S.of(context)?.contactDeleteContact ?? 'Delete Contact'),
        content: Text(
          S.of(context)?.contactDeleteContactConfirm(widget.displayName) ??
              'Are you sure you want to delete ${widget.displayName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _deleteContact();
            },
            child: Text(
              S.of(context)?.commonDelete ?? 'Delete',
              style: TextStyle(color: AppColors.errorTextOf(context)),
            ),
          ),
        ],
      ),
    );
  }

  void _deleteContact() {
    setState(() {
      _isDeleting = true;
    });
    context.read<ContactBloc>().add(DeleteContact(widget.userId));
  }
}
