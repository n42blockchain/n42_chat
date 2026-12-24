import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../domain/entities/contact_entity.dart';
import '../../../domain/repositories/contact_repository.dart';
import '../../../domain/repositories/message_repository.dart';
import '../../widgets/chat/contact_card_select_sheet.dart';
import '../../blocs/contact/contact_bloc.dart';
import '../../blocs/contact/contact_block_origin.dart';
import '../../blocs/contact/contact_event.dart';
import '../../blocs/contact/contact_state.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/detail_group.dart';
import '../../widgets/common/me_style_widgets.dart';
import '../../widgets/common/user_report_dialog.dart';
import '../../../n42_chat.dart';
import '../contact/contact_header_card.dart';

import '../../../core/theme/chat_contrast.dart';

import '../../../core/theme/app_dimensions.dart';

typedef UserProfileChatStartedCallback = Future<void> Function(
  String roomId,
  BuildContext context,
);

/// 用户资料页面
class UserProfilePage extends StatefulWidget {
  final String userId;
  final UserProfileChatStartedCallback? onChatStarted;

  const UserProfilePage({super.key, required this.userId, this.onChatStarted});

  @override
  State<UserProfilePage> createState() => _UserProfilePageState();
}

class _UserProfilePageState extends State<UserProfilePage> {
  late final ContactBlockOrigin? _blockOrigin;
  ContactEntity? _contact;
  bool _isLoading = true;
  bool _isSavingRemark = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _blockOrigin = ContactBlockOrigin.capture();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // 从BLoC状态中获取联系人信息，或者直接从仓库加载
      final bloc = context.read<ContactBloc>();
      final state = bloc.state;

      if (state.isLoaded) {
        // 首先从本地联系人中查找
        final contact = state.contacts.cast<ContactEntity?>().firstWhere(
          (c) => c?.userId == widget.userId,
          orElse: () => null,
        );

        if (contact != null) {
          if (!mounted) return;
          setState(() {
            _contact = contact;
            _isLoading = false;
          });
          return;
        }
      }

      final repository = getIt<IContactRepository>();
      final remoteContact = await repository.getContactById(widget.userId);
      if (!mounted) return;

      setState(() {
        _contact =
            remoteContact ??
            ContactEntity(
              userId: widget.userId,
              displayName: widget.userId.split(':').first.replaceFirst('@', ''),
            );
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final contact = _isLoading || _error != null ? null : _contact;
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        backgroundColor: context.pageBackground,
        onBackPressed: () => Navigator.pop(context),
        actions: [
          if (contact != null)
            IconButton(
              icon: Icon(AppIcons.more, color: context.textPrimary),
              tooltip: S.of(context)?.commonMore ?? 'More',
              onPressed: _showMoreOptions,
            ),
        ],
      ),
      bottomNavigationBar: contact == null
          ? null
          : DetailActionBar(
              children: [
                N42Button.primary(
                  icon: Icons.chat_bubble_outline,
                  text: S.of(context)?.commonSendMessage ?? 'Message',
                  onPressed: _startChat,
                ),
                N42Button.secondary(
                  icon: Icons.call_outlined,
                  text: S.of(context)?.commonVoiceCall ?? 'Voice Call',
                  onPressed: _startVoiceCall,
                ),
              ],
            ),
      body: BlocListener<ContactBloc, ContactState>(
        listener: (context, state) {
          if (state.status == ContactStatus.chatStarted &&
              state.startedChatUserId == widget.userId) {
            final roomId = state.startedChatRoomId;
            if (roomId == null || roomId.isEmpty) {
              return;
            }

            if (widget.onChatStarted != null) {
              widget.onChatStarted!(roomId, context);
              return;
            }

            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop(roomId);
            }
          } else if (state.status == ContactStatus.remarkUpdated &&
              state.updatedRemarkUserId == widget.userId) {
            final updatedRemark = state.updatedRemark;
            setState(() {
              _isSavingRemark = false;
              // copyWith ignores null, so an empty remark means cleared.
              _contact = _contact?.copyWith(remark: updatedRemark ?? '');
            });
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  updatedRemark == null || updatedRemark.isEmpty
                      ? (S.of(context)?.profileRemarkCleared ??
                            'Remark cleared')
                      : (S.of(context)?.profileRemarkSaved ?? 'Remark saved'),
                ),
              ),
            );
          } else if (state.status == ContactStatus.error) {
            if (_isSavingRemark) {
              setState(() {
                _isSavingRemark = false;
              });
            }
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(state.errorMessage ?? '')));
          }
        },
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    final l10n = S.of(context);
    if (_isLoading) return const PeopleListSkeleton(rows: 3);
    final contact = _contact;
    if (_error != null || contact == null) {
      return N42EmptyState.error(
        title: l10n?.commonLoadFailed,
        description: _error,
        buttonText: l10n?.commonRetry,
        onButtonPressed: _loadUserProfile,
      );
    }

    const gap = SizedBox(height: AppDimensions.spacingXL);
    return SingleChildScrollView(
      padding: mePagePadding,
      child: Column(
        children: [
          ContactHeaderCard(
            name: contact.effectiveDisplayName,
            avatarUrl: contact.avatarUrl,
            isOnline: contact.isOnline,
            caption: _buildUserId(contact.userId),
          ),
          gap,
          DetailGroup(
            hasIcons: false,
            children: [
              if (contact.statusMessage?.isNotEmpty == true)
                DetailRow(
                  title: l10n?.profileBio ?? 'Bio',
                  subtitle: contact.statusMessage,
                  onTap: null,
                ),
              DetailRow(
                title: l10n?.profileStatus ?? 'Status',
                value: contact.isOnline
                    ? (l10n?.profileOnline ?? 'Online')
                    : (contact.formattedLastActive.isNotEmpty
                          ? contact.formattedLastActive
                          : (l10n?.profileOffline ?? 'Offline')),
                onTap: null,
              ),
              DetailRow(
                title: l10n?.profileHomeServer ?? 'Server',
                value: contact.server,
                onTap: null,
              ),
            ],
          ),
          gap,
          DetailGroup(
            children: [
              DetailRow(
                icon: Icons.edit_outlined,
                title: l10n?.commonSetRemark ?? 'Set remark',
                onTap: _setRemark,
              ),
              // The ignore list lives in the repository; a contact refresh is
              // the signal that it changed.
              BlocBuilder<ContactBloc, ContactState>(
                builder: (context, _) => DetailRow(
                  icon: Icons.block_rounded,
                  title:
                      getIt<IContactRepository>().isUserIgnored(widget.userId)
                      ? (l10n?.profileRemoveFromBlacklist ??
                            'Remove from Blacklist')
                      : (l10n?.profileAddToBlacklist ?? 'Add to Blacklist'),
                  onTap: _toggleBlock,
                ),
              ),
              DetailRow(
                icon: Icons.flag_outlined,
                title: l10n?.commonReport ?? 'Report',
                onTap: _report,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUserId(String userId) => N42TapArea(
    onTap: () {
      Clipboard.setData(ClipboardData(text: userId));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(S.of(context)?.profileUserIdCopied ?? 'User ID copied'),
        ),
      );
    },
    child: Row(
      children: [
        Flexible(
          child: Text(
            userId,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(
              color: context.textSupporting,
            ),
          ),
        ),
        const SizedBox(width: AppDimensions.spacingXS),
        Icon(
          Icons.copy_rounded,
          size: AppDimensions.iconSizeXSmall,
          color: context.textSupporting,
        ),
      ],
    ),
  );

  void _startChat() {
    context.read<ContactBloc>().add(StartChat(widget.userId));
  }

  void _setRemark() {
    final controller = TextEditingController(text: _contact?.remark);
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(S.of(context)?.commonSetRemark ?? 'Set remark'),
          content: TextField(
            controller: controller,
            decoration: InputDecoration(
              hintText: S.of(context)?.profileEnterRemark ?? 'Enter remark',
              border: InputBorder.none,
            ),
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
            ),
            TextButton(
              onPressed: () {
                final remark = controller.text.trim();
                Navigator.pop(dialogContext);

                setState(() {
                  _isSavingRemark = true;
                });
                context.read<ContactBloc>().add(
                  SetContactRemark(
                    widget.userId,
                    remark.isEmpty ? null : remark,
                  ),
                );
              },
              child: Text(S.of(context)?.commonConfirm ?? 'Confirm'),
            ),
          ],
        );
      },
    ).whenComplete(controller.dispose);
  }

  void _toggleBlock() {
    final origin = _blockOrigin;
    if (origin == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(S.of(context)?.commonSaveFailed ?? 'Failed to save'),
        ),
      );
      return;
    }
    if (!origin.isCurrent) return;
    final isBlocked = getIt<IContactRepository>().isUserIgnored(widget.userId);

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          isBlocked
              ? (S.of(context)?.profileRemoveFromBlacklist ??
                    'Remove from Blacklist')
              : (S.of(context)?.profileAddToBlacklist ?? 'Add to Blacklist'),
        ),
        content: Text(
          isBlocked
              ? (S.of(context)?.profileConfirmRemoveBlacklist ??
                    'Are you sure you want to remove this user from blacklist?')
              : (S.of(context)?.profileConfirmAddBlacklist ??
                    'Are you sure you want to add this user to blacklist? You will not receive messages from them.'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () {
              if (!origin.isCurrent) {
                Navigator.pop(dialogContext);
                return;
              }
              Navigator.pop(dialogContext);
              if (isBlocked) {
                context.read<ContactBloc>().add(
                  UnignoreUser(widget.userId, origin: origin),
                );
              } else {
                context.read<ContactBloc>().add(
                  IgnoreUser(widget.userId, origin: origin),
                );
              }
            },
            child: Text(
              isBlocked
                  ? (S.of(context)?.commonRemove ?? 'Remove')
                  : (S.of(context)?.commonAdd ?? 'Add'),
            ),
          ),
        ],
      ),
    );
  }

  void _report() {
    showUserReportDialog(context, userId: widget.userId);
  }

  Future<void> _startVoiceCall() async {
    final contact = _contact;
    if (contact == null) return;

    try {
      final roomId = await N42Chat.createDirectMessage(contact.userId);
      final callManager = N42Chat.callManager;

      if (callManager == null || !callManager.isInitialized) {
        await N42Chat.initializeCallManager();
      }

      final readyCallManager = N42Chat.callManager;
      if (readyCallManager == null || !readyCallManager.isInitialized) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              S.of(context)?.chatCallServiceNotInitialized ??
                  'Call service not available',
            ),
          ),
        );
        return;
      }

      await readyCallManager.startVoiceCall(
        roomId: roomId,
        peerId: contact.userId,
        peerName: contact.effectiveDisplayName,
        peerAvatarUrl: contact.avatarUrl,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.of(context)?.callFailed ?? 'Call failed')),
      );
    }
  }

  Future<void> _shareContactCard() async {
    final contact = _contact;
    if (contact == null) return;

    final l10n = S.of(context);
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ContactCardSelectSheet(
        isDark: context.isDarkMode,
        selectContactText:
            l10n?.contactSelectFriendToRecommend ??
            'Select friend to recommend',
        searchContactHintText: l10n?.commonSearchContacts ?? 'Search contacts',
        noContactsFoundText:
            l10n?.contactNoContactsFound ?? 'No contacts found',
        excludeUserId: contact.userId,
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
        userId: contact.userId,
        displayName: contact.effectiveDisplayName,
        avatarUrl: contact.avatarUrl,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();

      if (eventId == null || eventId.isEmpty) {
        throw StateError('Failed to send contact card');
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n?.contactRecommendedCardTo(
                  contact.effectiveDisplayName,
                  targetDisplayName,
                ) ??
                'Recommended ${contact.effectiveDisplayName}\'s card to $targetDisplayName',
          ),
          backgroundColor: ChatContrast.fillForWhiteText(AppColors.success),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n?.contactRecommendFailed(e.toString()) ??
                'Recommend failed: $e',
          ),
          backgroundColor: AppColors.errorFill,
        ),
      );
    }
  }

  Future<void> _showUserQrCode() async {
    final contact = _contact;
    if (contact == null) return;

    await showResolvedShareableLinkQrPage(
      context,
      resolveLink: () async => 'n42chat://user/${contact.userId}',
      presentation: ShareableLinkPresentation(
        entityName: contact.effectiveDisplayName,
        linkLabel: contact.userId,
        qrCodeTitle: S.of(context)?.profileQrCode ?? 'QR Code',
        qrCodeSubtitle:
            S.of(context)?.ui3ProfileQrSubtitle ??
            'Scan to open this profile or start a chat',
        errorPrefix:
            S.of(context)?.transferQrCodeGenerateFailed ??
            'QR code generation failed',
        copySuccessMessage:
            S.of(context)?.commonCopiedToClipboard ?? 'Copied to clipboard',
        icon: Icons.person_outline,
      ),
    );
  }

  void _showMoreOptions() {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.share),
              title: Text(
                S.of(context)?.profileShareContactCard ?? 'Share Contact Card',
              ),
              onTap: () async {
                Navigator.pop(sheetContext);
                await _shareContactCard();
              },
            ),
            ListTile(
              leading: const Icon(Icons.qr_code),
              title: Text(S.of(context)?.profileQrCode ?? 'QR Code'),
              onTap: () async {
                Navigator.pop(sheetContext);
                await _showUserQrCode();
              },
            ),
          ],
        ),
      ),
    );
  }
}
