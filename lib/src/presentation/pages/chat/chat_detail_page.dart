import '../../blocs/group/group_bloc.dart';
import '../group/group_members_page.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/encryption/e2ee_manager.dart';
import '../../../core/encryption/key_backup_service.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/services/chat_lock_service.dart';
import '../../../core/services/media_lifecycle_service.dart';
import '../../../core/services/remark_service.dart';
import '../../../core/services/storage_cleanup_service.dart';
import '../../../core/services/storage_manager_service.dart';
import '../../../core/services/storage_monitor_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../data/datasources/local/preferences_datasource.dart';
import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../../domain/entities/conversation_entity.dart';
import '../../../domain/entities/message_entity.dart';
import '../../../domain/repositories/conversation_repository.dart';
import '../../../domain/repositories/group_repository.dart';
import '../../blocs/chat/chat_bloc.dart';
import '../../blocs/contact/contact_bloc.dart';
import '../../blocs/storage/storage_management_bloc.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/detail_group.dart';
import '../../widgets/common/me_style_widgets.dart';
import '../../widgets/common/user_report_dialog.dart';
import '../contact/contact_detail_page.dart';
import '../group/group_media_hub_page.dart';
import '../group/group_settings_page.dart';
import 'chat_detail_members.dart';
import 'chat_export_page.dart';
import 'scheduled_messages_page.dart';
import '../../../domain/entities/recovered_composer_text.dart';
import '../../blocs/chat/scheduled_message_origin.dart';
import '../settings/auto_download_settings_page.dart';
import '../settings/backup_restore_page.dart';
import '../settings/chat_background_page.dart';
import '../settings/room_storage_detail_page.dart';
import '../settings/security_settings_page.dart';
import '../../../core/utils/debug_log.dart';

/// 聊天详情页面（仿微信）
class ChatDetailPage extends StatefulWidget {
  /// 会话信息
  final ConversationEntity conversation;

  /// 是否可以踢人（群主/管理员）
  final bool canKickMembers;

  /// 是否可以修改群设置（群名称等）
  final bool canChangeSettings;

  /// 添加成员到群的回调
  final VoidCallback? onAddMember;

  /// 移除成员的回调
  final void Function(String userId)? onRemoveMember;

  /// 点击成员头像的回调（返回true表示是好友，可以直接聊天）
  final void Function(String userId, String displayName, String? avatarUrl)?
  onMemberTap;

  /// 清空聊天记录的回调
  final VoidCallback? onClearHistory;
  final Future<bool> Function()? onClearHistoryAsync;
  final bool Function()? canClearHistory;

  const ChatDetailPage({
    super.key,
    required this.conversation,
    this.canKickMembers = false,
    this.canChangeSettings = false,
    this.onAddMember,
    this.onRemoveMember,
    this.onMemberTap,
    this.onClearHistory,
    this.onClearHistoryAsync,
    this.canClearHistory,
  });

  @override
  State<ChatDetailPage> createState() => _ChatDetailPageState();
}

class _ChatDetailPageState extends State<ChatDetailPage> {
  bool _isPinned = false;
  bool _isStrongReminder = false;
  bool _isChatLocked = false;
  ConversationNotificationMode _notificationMode =
      ConversationNotificationMode.allMessages;

  late String _displayName;

  // 群名称（可编辑）
  late String _groupName;
  String? _announcement;
  String? _myNickname;

  final ChatLockService _chatLockService = ChatLockService();

  // 备注更新订阅
  StreamSubscription<RemarkUpdateEvent>? _remarkSubscription;

  @override
  void initState() {
    super.initState();
    _isPinned = widget.conversation.isPinned;
    _notificationMode = widget.conversation.isMuted
        ? ConversationNotificationMode.muted
        : ConversationNotificationMode.allMessages;
    _groupName = widget.conversation.name;
    if (widget.conversation.isGroup) unawaited(_loadGroupMetadata());

    _loadNotificationModeStatus();
    // 加载强提醒状态
    _loadStrongReminderStatus();

    // 加载聊天锁状态
    _loadChatLockStatus();

    _displayName = _getDisplayName();
    _remarkSubscription = RemarkService.instance.onRemarkUpdated.listen((_) {
      if (mounted) _refreshDisplayName();
    });
  }

  /// Contact and presence updates arrive often; only a changed name matters.
  void _refreshDisplayName() {
    final name = _getDisplayName();
    if (name != _displayName) setState(() => _displayName = name);
  }

  Future<void> _loadGroupMetadata() async {
    if (!getIt.isRegistered<IGroupRepository>()) return;
    try {
      final group = await getIt<IGroupRepository>().getGroup(
        widget.conversation.id,
      );
      final members = await getIt<IGroupRepository>().getGroupMembers(
        widget.conversation.id,
      );
      final ownId = getIt.isRegistered<MatrixClientManager>()
          ? getIt<MatrixClientManager>().userId
          : null;
      if (!mounted) return;
      setState(() {
        _announcement = group?.announcement;
        _myNickname = members
            .where((m) => m.userId == ownId)
            .firstOrNull
            ?.displayName;
      });
    } catch (_) {
      /* Existing details remain usable while metadata is unavailable. */
    }
  }

  /// 加载强提醒状态
  Future<void> _loadStrongReminderStatus() async {
    try {
      final repository = getIt<IConversationRepository>();
      final isStrongReminder = await repository.getStrongReminder(
        widget.conversation.id,
      );
      if (mounted) {
        setState(() {
          _isStrongReminder = isStrongReminder;
        });
      }
    } catch (e) {
      debugLog('ChatDetailPage: Failed to load strong reminder status: $e');
    }
  }

  Future<void> _loadNotificationModeStatus() async {
    try {
      final repository = getIt<IConversationRepository>();
      final mode = await repository.getNotificationMode(widget.conversation.id);
      if (mounted) {
        setState(() => _notificationMode = mode);
      }
    } catch (e) {
      debugLog('ChatDetailPage: Failed to load notification mode: $e');
    }
  }

  Future<void> _loadChatLockStatus() async {
    final isLocked = await _chatLockService.isChatLocked(
      widget.conversation.id,
    );
    if (mounted) {
      setState(() => _isChatLocked = isLocked);
    }
  }

  Future<void> _toggleChatLock(bool enable) async {
    if (enable) {
      // 锁定：先验证用户身份（生物识别），然后设置 PIN
      final biometricAvailable = await _chatLockService.isBiometricAvailable();
      if (biometricAvailable) {
        if (!mounted) return;
        final verified = await _chatLockService.verifyWithBiometric(
          reason: S.of(context)?.chatLockEnable ?? 'Lock this chat',
        );
        if (!verified) return;
      }

      // 弹出 PIN 设置对话框
      if (mounted) {
        final pin = await _showSetPinDialog();
        if (!mounted || pin == null) {
          return;
        }
        await _chatLockService.lockChat(widget.conversation.id, pin: pin);
        await _applyLockPushRule(widget.conversation.id, locked: true);
        if (mounted) {
          setState(() => _isChatLocked = true);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(S.of(context)?.chatLockEnabled ?? 'Chat locked'),
            ),
          );
        }
      }
    } else {
      // 解锁前先验证
      final biometricAvailable = await _chatLockService.isBiometricAvailable();
      if (!mounted) return;
      bool verified = false;
      if (biometricAvailable) {
        verified = await _chatLockService.verifyWithBiometric(
          reason: S.of(context)?.chatLockDisable ?? 'Unlock this chat',
        );
      }
      if (!verified) {
        // Try PIN
        final hasPin = await _chatLockService.hasPinSet(widget.conversation.id);
        if (hasPin && mounted) {
          verified = await _showVerifyPinDialog();
        }
      }

      if (verified) {
        await _chatLockService.unlockChat(widget.conversation.id);
        await _applyLockPushRule(widget.conversation.id, locked: false);
        if (mounted) {
          setState(() => _isChatLocked = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(S.of(context)?.chatLockDisabled ?? 'Chat unlocked'),
            ),
          );
        }
      }
    }
  }

  /// Mirrors the chat lock into a server-side push rule.
  ///
  /// The local notification filter only runs while Dart is awake. On iOS the
  /// pusher is registered without event_id_only, so the push gateway delivers a
  /// full APNs alert that the OS renders without waking the app — no local
  /// filter can suppress it. Muting the room server-side stops the notification
  /// at the source on every platform. Unlocking only unmutes when the user had
  /// not muted the conversation independently.
  Future<void> _applyLockPushRule(
    String conversationId, {
    required bool locked,
  }) async {
    try {
      final repository = getIt<IConversationRepository>();
      final prefs = getIt<PreferencesDataSource>();
      if (locked) {
        // widget.conversation is a snapshot taken at navigation time, so it
        // cannot be trusted on unlock. Record the state now, once, and read it
        // back later instead of re-deriving it from a mute we wrote ourselves.
        await prefs.rememberPrivacyMuteOrigin(
          conversationId,
          widget.conversation.isMuted,
        );
        await repository.setMuted(conversationId, true);
        return;
      }

      // Hiding and locking share one room-level push rule; if the chat is
      // still hidden, unlocking must not lift the mute and re-expose it.
      final hidden = await prefs.isChatHidden(conversationId);
      if (hidden) return;

      final wasMutedBefore = await prefs.takePrivacyMuteOrigin(conversationId);
      if (wasMutedBefore == false) {
        await repository.setMuted(conversationId, false);
      }
    } catch (e) {
      debugLog('Failed to sync lock push rule for $conversationId: $e');
    }
  }

  Future<String?> _showSetPinDialog() async {
    final pinController = TextEditingController();
    final confirmController = TextEditingController();
    final l10n = S.of(context);

    return showDialog<String>(
      context: context,
      builder: (ctx) {
        String? error;
        return DialogControllerScope(
          controllers: [pinController, confirmController],
          child: StatefulBuilder(
            builder: (ctx, setDialogState) => AlertDialog(
              title: Text(l10n?.chatLockPinSetTitle ?? 'Set PIN'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: pinController,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    maxLength: 6,
                    decoration: InputDecoration(
                      hintText: l10n?.chatLockPinTitle ?? 'Enter PIN',
                      counterText: '',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: confirmController,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    maxLength: 6,
                    decoration: InputDecoration(
                      hintText: l10n?.chatLockPinConfirmTitle ?? 'Confirm PIN',
                      counterText: '',
                      border: const OutlineInputBorder(),
                      errorText: error,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, null),
                  child: Text(l10n?.commonCancel ?? 'Cancel'),
                ),
                TextButton(
                  onPressed: () {
                    final pin = pinController.text;
                    final confirm = confirmController.text;
                    if (pin.length < 4) return;
                    if (pin != confirm) {
                      setDialogState(() {
                        error =
                            l10n?.chatLockPinMismatch ?? 'PIN does not match';
                      });
                      return;
                    }
                    Navigator.pop(ctx, pin);
                  },
                  child: Text(l10n?.commonConfirm ?? 'Confirm'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<bool> _showVerifyPinDialog() async {
    final pinController = TextEditingController();
    final l10n = S.of(context);

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        String? error;
        // Blocks a second verify (and a second pop) while one is running.
        var verifying = false;
        return DialogControllerScope(
          controllers: [pinController],
          child: StatefulBuilder(
            builder: (ctx, setDialogState) => AlertDialog(
              title: Text(l10n?.chatLockPinTitle ?? 'Enter PIN'),
              content: TextField(
                controller: pinController,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 6,
                decoration: InputDecoration(
                  counterText: '',
                  border: const OutlineInputBorder(),
                  errorText: error,
                ),
                onSubmitted: (_) async {
                  if (verifying) return;
                  setDialogState(() => verifying = true);
                  final verified = await _chatLockService.verifyPin(
                    widget.conversation.id,
                    pinController.text,
                  );
                  if (verified) {
                    if (ctx.mounted) Navigator.pop(ctx, true);
                  } else if (ctx.mounted) {
                    setDialogState(() {
                      verifying = false;
                      error =
                          l10n?.chatLockVerifyFailed ?? 'Verification failed';
                      pinController.clear();
                    });
                  }
                },
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(l10n?.commonCancel ?? 'Cancel'),
                ),
                TextButton(
                  onPressed: verifying
                      ? null
                      : () async {
                          setDialogState(() => verifying = true);
                          final verified = await _chatLockService.verifyPin(
                            widget.conversation.id,
                            pinController.text,
                          );
                          if (verified) {
                            if (ctx.mounted) Navigator.pop(ctx, true);
                          } else if (ctx.mounted) {
                            setDialogState(() {
                              verifying = false;
                              error =
                                  l10n?.chatLockVerifyFailed ??
                                  'Verification failed';
                              pinController.clear();
                            });
                          }
                        },
                  child: Text(l10n?.commonConfirm ?? 'Confirm'),
                ),
              ],
            ),
          ),
        );
      },
    );
    return result ?? false;
  }

  @override
  void dispose() {
    _remarkSubscription?.cancel();
    super.dispose();
  }

  /// 获取对方用户ID
  String? _getOtherUserId() {
    final userId =
        widget.conversation.directUserId ??
        MatrixClientManager.instance.client
            ?.getRoomById(widget.conversation.id)
            ?.directChatMatrixID;
    return userId != null && userId.startsWith('@') ? userId : null;
  }

  /// 获取显示名称（私聊时优先使用备注名）
  String _getDisplayName() {
    // 群聊直接使用会话名称
    if (widget.conversation.type == ConversationType.group) {
      return widget.conversation.name;
    }

    // 私聊：直接使用 conversation.directUserId 获取备注名
    final otherUserId = widget.conversation.directUserId;
    if (otherUserId != null) {
      return RemarkService.instance.getDisplayName(
        otherUserId,
        widget.conversation.name,
      );
    }

    return widget.conversation.name;
  }

  /// 更新通知模式
  Future<void> _updateNotificationMode(
    ConversationNotificationMode mode, {
    required ConversationNotificationMode previousMode,
  }) async {
    try {
      final repository = getIt<IConversationRepository>();
      await repository.setNotificationMode(widget.conversation.id, mode);
      debugLog('ChatDetailPage: Notification mode updated to $mode');
    } catch (e) {
      debugLog('ChatDetailPage: Failed to update notification mode: $e');
      // 恢复原状态
      if (mounted) {
        setState(() => _notificationMode = previousMode);
        _showUpdateFailed();
      }
    }
  }

  void _showUpdateFailed() => context.showErrorSnackBar(
    S.of(context)?.chatUpdateFailed ?? 'Update failed',
  );

  String _notificationModeLabel() {
    switch (_notificationMode) {
      case ConversationNotificationMode.allMessages:
        return S.of(context)?.chatNotifyAll ?? 'All Messages';
      case ConversationNotificationMode.mentionsOnly:
        return S.of(context)?.chatNotifyMentions ?? 'Mentions Only';
      case ConversationNotificationMode.muted:
        return S.of(context)?.commonMute ?? 'Mute';
    }
  }

  Future<void> _showNotificationModeSheet() async {
    final textColor = context.textPrimary;
    final secondaryTextColor = context.textSecondary;

    final selected = await showModalBottomSheet<ConversationNotificationMode>(
      context: context,
      backgroundColor: context.surfaceColor,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(
                  S.of(context)?.chatNotifyAll ?? 'All Messages',
                  style: TextStyle(color: textColor),
                ),
                subtitle: Text(
                  S.of(context)?.chatNotifyAllDescription ??
                      'Notify for every new message in this chat',
                  style: TextStyle(color: secondaryTextColor),
                ),
                trailing:
                    _notificationMode ==
                        ConversationNotificationMode.allMessages
                    ? Icon(Icons.check, color: AppColors.primaryOf(context))
                    : null,
                onTap: () => Navigator.pop(
                  ctx,
                  ConversationNotificationMode.allMessages,
                ),
              ),
              ListTile(
                title: Text(
                  S.of(context)?.chatNotifyMentions ?? 'Mentions Only',
                  style: TextStyle(color: textColor),
                ),
                subtitle: Text(
                  S.of(context)?.chatNotifyMentionsDescription ??
                      'Only notify when you are mentioned or @room is used',
                  style: TextStyle(color: secondaryTextColor),
                ),
                trailing:
                    _notificationMode ==
                        ConversationNotificationMode.mentionsOnly
                    ? Icon(Icons.check, color: AppColors.primaryOf(context))
                    : null,
                onTap: () => Navigator.pop(
                  ctx,
                  ConversationNotificationMode.mentionsOnly,
                ),
              ),
              ListTile(
                title: Text(
                  S.of(context)?.commonMute ?? 'Mute',
                  style: TextStyle(color: textColor),
                ),
                subtitle: Text(
                  S.of(context)?.chatNotifyMutedDescription ??
                      'Disable notifications for this chat on all devices',
                  style: TextStyle(color: secondaryTextColor),
                ),
                trailing:
                    _notificationMode == ConversationNotificationMode.muted
                    ? Icon(Icons.check, color: AppColors.primaryOf(context))
                    : null,
                onTap: () =>
                    Navigator.pop(ctx, ConversationNotificationMode.muted),
              ),
            ],
          ),
        ),
      ),
    );

    if (!mounted || selected == null || selected == _notificationMode) {
      return;
    }

    final previousMode = _notificationMode;
    setState(() => _notificationMode = selected);
    await _updateNotificationMode(selected, previousMode: previousMode);
  }

  /// 更新置顶状态
  Future<void> _updatePinnedStatus(bool pinned) async {
    debugLog(
      'ChatDetailPage: _updatePinnedStatus called with pinned=$pinned, roomId=${widget.conversation.id}',
    );
    try {
      final repository = getIt<IConversationRepository>();
      await repository.setPinned(widget.conversation.id, pinned);
      debugLog('ChatDetailPage: Pin status updated successfully to $pinned');
    } catch (e) {
      debugLog('ChatDetailPage: Failed to update pin status: $e');
      // 恢复原状态
      if (mounted) {
        setState(() {
          _isPinned = !pinned;
        });
        _showUpdateFailed();
      }
    }
  }

  /// 更新强提醒状态
  Future<void> _updateStrongReminderStatus(bool enabled) async {
    try {
      final repository = getIt<IConversationRepository>();
      await repository.setStrongReminder(widget.conversation.id, enabled);
      debugLog('ChatDetailPage: Strong reminder status updated to $enabled');
    } catch (e) {
      debugLog('ChatDetailPage: Failed to update strong reminder status: $e');
      // 恢复原状态
      if (mounted) {
        setState(() {
          _isStrongReminder = !enabled;
        });
        _showUpdateFailed();
      }
    }
  }

  /// 显示编辑群名称对话框
  Future<void> _showEditGroupNameDialog() async {
    // 检查权限
    if (!widget.canChangeSettings) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.chatNoPermissionToModify ??
                'You do not have permission to modify',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final controller = TextEditingController(text: _groupName);

    String? newName;
    newName = await showDialog<String>(
      context: context,
      builder: (context) => DialogControllerScope(
        controllers: [controller],
        child: AlertDialog(
          backgroundColor: context.surfaceColor,
          title: Text(
            S.of(context)?.chatGroupName ?? 'Group Name',
            style: TextStyle(color: context.textPrimary),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 50,
            style: TextStyle(color: context.textPrimary),
            decoration: InputDecoration(
              hintText:
                  S.of(context)?.commonEnterGroupName ?? 'Enter group name',
              hintStyle: TextStyle(color: context.textSecondary),
              counterStyle: TextStyle(color: context.textSecondary),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: Text(S.of(context)?.commonSave ?? 'Save'),
            ),
          ],
        ),
      ),
    );

    if (!mounted) return;
    if (newName != null && newName.isNotEmpty && newName != _groupName) {
      await _updateGroupName(newName);
    }
  }

  /// 更新群名称
  Future<void> _updateGroupName(String newName) async {
    try {
      final groupRepository = getIt<IGroupRepository>();
      await groupRepository.setGroupName(widget.conversation.id, newName);

      if (mounted) {
        setState(() {
          _groupName = newName;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              S.of(context)?.chatGroupNameUpdated ?? 'Group name updated',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      debugLog('ChatDetailPage: Failed to update group name: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(S.of(context)?.chatUpdateFailed ?? 'Update failed'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    final isGroup = widget.conversation.type == ConversationType.group;
    const gap = SizedBox(height: AppDimensions.spacingXL);

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: l10n?.chatDetails ?? 'Chat Details',
        backgroundColor: context.pageBackground,
        onBackPressed: () => Navigator.of(context).pop(),
      ),
      body: SingleChildScrollView(
        padding: mePagePadding.copyWith(
          bottom: AppDimensions.spacingXL + context.bottomSafeArea,
        ),
        child: Column(
          children: [
            ChatDetailMembersCard(
              conversation: widget.conversation,
              displayName: _displayName,
              onPeerTap: _openContactDetail,
              onMemberTap: _onMemberTap,
              onAddMember: widget.onAddMember,
              onRemoveMember: isGroup && widget.canKickMembers
                  ? _removeMemberFromGroup
                  : null,
              onViewAll: _openGroupMemberList,
            ),
            if (isGroup) ...[
              gap,
              DetailGroup(
                children: [
                  DetailRow(
                    icon: Icons.edit_outlined,
                    title: l10n?.chatGroupName ?? 'Group Name',
                    value: _groupName,
                    onTap: _showEditGroupNameDialog,
                  ),
                  DetailRow(
                    icon: Icons.campaign_outlined,
                    title:
                        l10n?.commonGroupAnnouncement ?? 'Group Announcement',
                    value: _announcement,
                    onTap: _showGroupAnnouncementDialog,
                  ),
                  DetailRow(
                    icon: Icons.manage_accounts_outlined,
                    title: l10n?.chatGroupManagement ?? 'Group Management',
                    onTap: _openGroupSettings,
                  ),
                  DetailRow(
                    icon: Icons.badge_outlined,
                    title:
                        l10n?.chatMyNicknameInGroup ?? 'My Nickname in Group',
                    value: _myNickname,
                    onTap: _showEditNicknameDialog,
                  ),
                ],
              ),
            ],
            gap,
            DetailGroup(
              children: [
                DetailRow(
                  icon: AppIcons.search,
                  title: l10n?.commonSearchChatHistory ?? 'Search Chat History',
                  onTap: _searchChatHistory,
                ),
                DetailRow(
                  icon: Icons.perm_media_outlined,
                  title: l10n?.ui3FilesMediaLinks ?? 'Files, Media & Links',
                  onTap: _openFilesAndLinks,
                ),
                DetailRow(
                  icon: Icons.schedule_outlined,
                  title: l10n?.scheduledMessagesTitle ?? 'Scheduled messages',
                  onTap: _openScheduledMessages,
                ),
                DetailRow(
                  icon: Icons.wallpaper_outlined,
                  title: l10n?.chatSetChatBackground ?? 'Set Chat Background',
                  onTap: _openChatBackground,
                ),
              ],
            ),
            gap,
            DetailGroup(
              children: [
                DetailRow(
                  icon: Icons.notifications_none_rounded,
                  title:
                      l10n?.settingsMessageNotifications ??
                      'Message Notifications',
                  value: _notificationModeLabel(),
                  onTap: _showNotificationModeSheet,
                ),
                DetailSwitchRow(
                  icon: Icons.push_pin_outlined,
                  title: l10n?.chatPinChat ?? 'Pin Chat',
                  value: _isPinned,
                  onChanged: (value) {
                    setState(() => _isPinned = value);
                    _updatePinnedStatus(value);
                  },
                ),
                DetailSwitchRow(
                  icon: Icons.notification_important_outlined,
                  title: l10n?.chatStrongReminder ?? 'Strong Reminder',
                  value: _isStrongReminder,
                  onChanged: (value) {
                    setState(() => _isStrongReminder = value);
                    _updateStrongReminderStatus(value);
                  },
                ),
                DetailSwitchRow(
                  icon: Icons.lock_outline_rounded,
                  title: l10n?.chatLockTitle ?? 'Chat lock',
                  value: _isChatLocked,
                  onChanged: _toggleChatLock,
                ),
              ],
            ),
            gap,
            DetailGroup(
              children: [
                DetailRow(
                  icon: Icons.download_outlined,
                  title: l10n?.autoDownload ?? 'Auto-Download',
                  onTap: _openAutoDownloadSettings,
                ),
                DetailRow(
                  icon: Icons.storage_outlined,
                  title: l10n?.ui3ChatStorage ?? 'Chat Storage',
                  onTap: _openChatStorage,
                ),
                DetailRow(
                  icon: Icons.ios_share_rounded,
                  title: l10n?.chatExportHistory ?? 'Export Chat History',
                  onTap: _openChatExport,
                ),
                DetailRow(
                  icon: Icons.settings_backup_restore_rounded,
                  title: l10n?.backupRestore ?? 'Backup & Restore',
                  onTap: _openBackupRestore,
                ),
                DetailRow(
                  icon: Icons.key_outlined,
                  title:
                      l10n?.ui3EncryptionKeysDevices ??
                      'Encryption Keys & Devices',
                  onTap: _openSecuritySettings,
                ),
              ],
            ),
            gap,
            DetailGroup(
              children: [
                DetailRow(
                  icon: Icons.flag_outlined,
                  title: l10n?.commonReport ?? 'Report',
                  onTap: _showReportDialog,
                ),
                DetailRow(
                  icon: Icons.delete_outline_rounded,
                  title: l10n?.commonClearChatHistory ?? 'Clear Chat History',
                  destructive: true,
                  onTap: _showClearConfirm,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 点击成员头像
  void _onMemberTap(String userId, String displayName, String? avatarUrl) {
    if (userId.isEmpty) return;

    // 如果提供了回调，使用回调
    if (widget.onMemberTap != null) {
      widget.onMemberTap!(userId, displayName, avatarUrl);
      return;
    }

    // 默认行为：打开联系人详情页
    _openMemberDetail(userId, displayName, avatarUrl);
  }

  /// 打开成员详情页
  void _openMemberDetail(String userId, String displayName, String? avatarUrl) {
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
          final page = ContactDetailPage(
            userId: userId,
            displayName: displayName,
            avatarUrl: avatarUrl,
            onSendMessage: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
          );

          if (contactBloc != null) {
            return BlocProvider.value(value: contactBloc, child: page);
          }
          return page;
        },
      ),
    );
  }

  /// 打开群成员列表
  void _openGroupMemberList() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => GroupMemberListPage(
          roomId: widget.conversation.id,
          onMemberTap: _onMemberTap,
        ),
      ),
    );
  }

  /// 从群中移除成员
  void _removeMemberFromGroup() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (_) => GroupBloc(getIt<IGroupRepository>()),
          child: GroupMembersPage(roomId: widget.conversation.id),
        ),
      ),
    );
  }

  /// 显示群公告对话框
  void _showGroupAnnouncementDialog() async {
    try {
      final group = await getIt<IGroupRepository>().getGroup(
        widget.conversation.id,
      );
      if (!mounted) return;
      _announcement = group?.announcement ?? _announcement;
    } catch (_) {
      if (mounted) context.showErrorSnackBar(S.of(context)!.commonLoadFailed);
      return;
    }
    if (!mounted) return;
    final controller = TextEditingController(text: _announcement);
    final canEdit = widget.canChangeSettings;
    final navigator = Navigator.of(context, rootNavigator: true);
    final dialogRoute = DialogRoute<void>(
      context: context,
      barrierColor:
          DialogTheme.of(context).barrierColor ??
          Theme.of(context).dialogTheme.barrierColor ??
          Colors.black54,
      barrierDismissible: true,
      themes: InheritedTheme.capture(from: context, to: navigator.context),
      builder: (ctx) => AlertDialog(
        backgroundColor: context.surfaceColor,
        title: Text(
          S.of(context)?.commonGroupAnnouncement ?? 'Group Announcement',
          style: TextStyle(color: context.textPrimary),
        ),
        content: canEdit
            ? TextField(
                controller: controller,
                maxLines: 5,
                style: TextStyle(color: context.textPrimary),
                decoration: InputDecoration(
                  hintText:
                      S.of(context)?.chatGroupAnnouncementHint ??
                      'Enter group announcement',
                  hintStyle: TextStyle(color: context.textSecondary),
                  border: const OutlineInputBorder(),
                ),
              )
            : Text(
                _announcement?.isNotEmpty == true
                    ? _announcement!
                    : (S.of(context)?.chatGroupAnnouncementEmpty ??
                          'No announcement'),
                style: TextStyle(color: context.textPrimary),
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              canEdit
                  ? (S.of(context)?.commonCancel ?? 'Cancel')
                  : (S.of(context)?.commonConfirm ?? 'OK'),
            ),
          ),
          if (canEdit)
            TextButton(
              onPressed: () async {
                final announcement = controller.text.trim();
                Navigator.pop(ctx);
                try {
                  final groupRepository = getIt<IGroupRepository>();
                  await groupRepository.setGroupAnnouncement(
                    widget.conversation.id,
                    announcement,
                  );
                  if (mounted) {
                    setState(() => _announcement = announcement);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(S.of(context)?.commonSave ?? 'Saved'),
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          S.of(context)?.chatUpdateFailed ?? 'Update failed',
                        ),
                        backgroundColor: AppColors.error,
                      ),
                    );
                  }
                }
              },
              child: Text(S.of(context)?.commonSave ?? 'Save'),
            ),
        ],
      ),
    );

    try {
      await navigator.push<void>(dialogRoute);
      await dialogRoute.completed;
    } finally {
      controller.dispose();
    }
  }

  /// 打开群管理设置
  void _openGroupSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (_) => GroupBloc(getIt<IGroupRepository>()),
          child: GroupSettingsPage(roomId: widget.conversation.id),
        ),
      ),
    );
  }

  /// 显示编辑群昵称对话框
  void _showEditNicknameDialog() async {
    final controller = TextEditingController(text: _myNickname);

    String? newNickname;
    newNickname = await showDialog<String>(
      context: context,
      builder: (ctx) => DialogControllerScope(
        controllers: [controller],
        child: AlertDialog(
          backgroundColor: context.surfaceColor,
          title: Text(
            S.of(context)?.chatEditNickname ?? 'Edit Nickname',
            style: TextStyle(color: context.textPrimary),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 30,
            style: TextStyle(color: context.textPrimary),
            decoration: InputDecoration(
              hintText:
                  S.of(context)?.chatNicknameHint ??
                  'Enter your nickname in this group',
              hintStyle: TextStyle(color: context.textSecondary),
              counterStyle: TextStyle(color: context.textSecondary),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
            ),
            TextButton(
              onPressed: () {
                final text = controller.text.trim();
                Navigator.pop(ctx, text);
              },
              child: Text(S.of(context)?.commonSave ?? 'Save'),
            ),
          ],
        ),
      ),
    );

    if (newNickname != null && newNickname.isNotEmpty && mounted) {
      try {
        await getIt<IGroupRepository>().setMyGroupNickname(
          widget.conversation.id,
          newNickname,
        );
        if (!mounted) return;
        setState(() => _myNickname = newNickname);
      } catch (_) {
        if (mounted) context.showErrorSnackBar(S.of(context)!.chatUpdateFailed);
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(S.of(context)?.chatGroupNameUpdated ?? 'Updated'),
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  /// 搜索聊天记录
  void _searchChatHistory() {
    Navigator.of(context).pop({'action': 'search'});
  }

  void _showReportDialog() {
    final userId = widget.conversation.isGroup ? null : _getOtherUserId();
    if (userId != null) {
      showUserReportDialog(context, userId: userId);
    } else {
      showRoomReportDialog(context, roomId: widget.conversation.id);
    }
  }

  void _openContactDetail() {
    // 获取对方用户ID（私聊时需要真实的用户ID，而不是房间ID）
    final otherUserId = _getOtherUserId();
    if (otherUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(S.of(context)?.commonLoadFailed ?? 'Failed to load'),
        ),
      );
      return;
    }

    final userId = otherUserId;

    // 获取当前的 ContactBloc
    ContactBloc? contactBloc;
    try {
      contactBloc = context.read<ContactBloc>();
    } catch (e) {
      // ContactBloc 可能不可用
      debugLog('Error: $e');
    }

    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (ctx) {
              final page = ContactDetailPage(
                userId: userId,
                displayName: _displayName,
                avatarUrl: widget.conversation.avatarUrl,
                onSendMessage: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).pop();
                },
              );

              if (contactBloc != null) {
                return BlocProvider.value(value: contactBloc, child: page);
              }
              return page;
            },
          ),
        )
        .then((_) {
          // 返回时刷新显示名称
          if (mounted) _refreshDisplayName();
        });
  }

  /// 打开文件、媒体与链接中心
  void _openFilesAndLinks() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GroupMediaHubPage(
          roomId: widget.conversation.id,
          groupName: widget.conversation.name,
        ),
      ),
    );
  }

  void _openChatBackground() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatBackgroundPage(roomId: widget.conversation.id),
      ),
    );
  }

  void _openAutoDownloadSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AutoDownloadSettingsPage()),
    );
  }

  void _openChatStorage() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (_) => StorageManagementBloc(
            storageManager: getIt<StorageManagerService>(),
            lifecycleService: getIt<MediaLifecycleService>(),
            cleanupService: getIt<StorageCleanupService>(),
            monitorService: getIt<StorageMonitorService>(),
          ),
          child: RoomStorageDetailPage(
            roomId: widget.conversation.id,
            roomName: widget.conversation.name,
          ),
        ),
      ),
    );
  }

  /// 打开聊天记录导出
  void _openChatExport() {
    List<MessageEntity> initialMessages = const [];
    try {
      initialMessages = context
          .read<ChatBloc>()
          .state
          .messages
          .where((message) => message.scheduledAt == null)
          .toList(growable: false);
    } catch (e) {
      debugLog('ChatDetailPage: Failed to read ChatBloc for export: $e');
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatExportPage(
          roomId: widget.conversation.id,
          roomName: widget.conversation.name,
          messages: initialMessages,
        ),
      ),
    );
  }

  void _openScheduledMessages() async {
    final origin = ScheduledMessageOrigin.capture();
    final result = await Navigator.of(context).push<RecoveredComposerText>(
      MaterialPageRoute<RecoveredComposerText>(
        builder: (_) => ScheduledMessagesPage(
          roomId: widget.conversation.id,
          roomName: widget.conversation.name,
        ),
      ),
    );
    if (mounted &&
        origin?.isCurrent == true &&
        result != null &&
        result.roomId == widget.conversation.id) {
      Navigator.of(context).pop(result);
    }
  }

  void _openBackupRestore() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const BackupRestorePage()));
  }

  void _openSecuritySettings() {
    final client = MatrixClientManager.instance.client;
    if (client == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.ui3EncryptionServiceUnavailable ??
                'Encryption service is not available yet',
          ),
        ),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SecuritySettingsPage(
          e2eeManager: E2EEManager(client),
          keyBackupService: KeyBackupService(client),
        ),
      ),
    );
  }

  void _showClearConfirm() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          S.of(context)?.chatClearChatHistoryTitle ?? 'Clear Chat History',
        ),
        content: Text(
          S.of(context)?.chatClearHistoryConfirm ?? 'Are you sure you want to clear all chat history? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              if ((widget.onClearHistory == null &&
                      widget.onClearHistoryAsync == null) ||
                  (widget.canClearHistory != null &&
                      !widget.canClearHistory!())) {
                return;
              }
              var success = false;
              try {
                if (widget.onClearHistoryAsync != null) {
                  success = await widget.onClearHistoryAsync!();
                } else {
                  widget.onClearHistory!();
                  success = true;
                }
              } catch (_) {}
              if (!mounted ||
                  (widget.canClearHistory != null &&
                      !widget.canClearHistory!()))
                return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    success
                        ? (S.of(context)?.commonChatHistoryCleared ??
                              'Chat history cleared')
                        : (S.of(context)?.commonFailedToSave ??
                              'Failed to save'),
                  ),
                  duration: const Duration(seconds: 1),
                ),
              );
            },
            child: Text(
              S.of(context)?.chatClearAction ?? 'Clear',
              style: const TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}
