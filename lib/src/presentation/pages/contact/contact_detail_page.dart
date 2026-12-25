import 'dart:async';
import 'dart:io';

import '../../../core/di/injection.dart';
import '../../../core/services/contact_call_service.dart';
import '../../../domain/repositories/contact_repository.dart';
import '../../../n42_chat.dart';

import '../../../core/services/friend_details_store.dart';
import '../../../data/datasources/local/secure_storage_datasource.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/services/remark_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/chat_colors.dart';
import '../../../domain/entities/contact_entity.dart';
import '../../blocs/contact/contact_bloc.dart';
import '../../blocs/contact/contact_event.dart';
import '../../blocs/contact/contact_state.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/me_style_widgets.dart';
import '../../widgets/common/n42_avatar.dart';
import '../../widgets/common/n42_tap_area.dart';
import '../moment/moment_list_page.dart';
import '../moment/video_feed_page.dart';
import 'common_groups_page.dart';
import 'contact_permissions_page.dart';
import 'contact_settings_page.dart';
import 'tags_management_page.dart';
import 'friend_details_summary.dart';
import 'friend_photos_page.dart';
import 'contact_list_page.dart' show FriendRequestsPage;
import '../../../core/theme/app_dimensions.dart';
import '../../../core/utils/a11y_l10n.dart';
import '../../../core/utils/debug_log.dart';

/// 联系人详情页面（仿微信）
class ContactDetailPage extends StatefulWidget {
  /// 联系人用户ID
  final String userId;

  /// 联系人显示名称
  final String displayName;

  /// 联系人头像URL
  final String? avatarUrl;

  /// 发消息回调
  final VoidCallback? onSendMessage;

  /// 音视频通话回调
  final VoidCallback? onVideoCall;
  final ContactCallService? callService;

  const ContactDetailPage({
    super.key,
    required this.userId,
    required this.displayName,
    this.avatarUrl,
    this.onSendMessage,
    this.onVideoCall,
    this.callService,
  });

  @override
  State<ContactDetailPage> createState() => _ContactDetailPageState();
}

class _ContactDetailPageState extends State<ContactDetailPage> {
  ContactEntity? _contact;
  bool _isStarred = false;
  bool _isFriend = false;
  bool _isAddingFriend = false;
  bool _requestConfirmationOpen = false;
  bool _requestSent = false;
  bool _loadingRelationship = false;
  bool _relationshipFailed = false;
  FriendRequest? _standaloneRequest;
  int _detailsRevision = 0;
  StreamSubscription<RemarkUpdateEvent>? _remarkSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadContact();
    });
    _remarkSubscription = RemarkService.instance.onRemarkUpdated.listen(
      _handleRemarkUpdate,
    );
  }

  bool _openingConversation = false;
  Future<void> _openConversation() async {
    if (_openingConversation) return;
    _openingConversation = true;
    try {
      final roomId =
          _contact?.directRoomId ??
          await getIt<IContactRepository>().startDirectChat(widget.userId);
      if (!mounted) return;
      await N42Chat.openConversation(roomId, context: context);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(S.of(context)?.commonLoadFailed ?? 'Failed to load'),
          ),
        );
      }
    } finally {
      _openingConversation = false;
    }
  }

  bool _startingCall = false;

  Future<void> _showCallOptions() async {
    if (_startingCall) return;
    _startingCall = true;
    try {
      final video = await showModalBottomSheet<bool>(
        context: context,
        backgroundColor: Colors.transparent,
        showDragHandle: false,
        builder: (ctx) => Material(
          color: ctx.surfaceColor,
          clipBehavior: Clip.antiAlias,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppDimensions.dialogRadius),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(top: 8, bottom: 4),
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: ctx.dividerThin,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                ListTile(
                  leading: Icon(Icons.call, color: AppColors.primaryOf(ctx)),
                  title: Text(S.of(ctx)?.commonVoiceCall ?? 'Voice Call'),
                  onTap: () => Navigator.pop(ctx, false),
                ),
                Divider(height: 1, indent: 56, color: ctx.dividerThin),
                ListTile(
                  leading: Icon(
                    Icons.videocam,
                    color: AppColors.primaryOf(ctx),
                  ),
                  title: Text(S.of(ctx)?.chatVideoCall ?? 'Video Call'),
                  onTap: () => Navigator.pop(ctx, true),
                ),
                const SizedBox(height: 8),
                Divider(height: 1, color: ctx.dividerThin),
                ListTile(
                  title: Text(S.of(ctx)?.commonCancel ?? 'Cancel'),
                  onTap: () => Navigator.pop(ctx),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      );
      if (video == null || !mounted) return;
      final service =
          widget.callService ??
          ContactCallService(getIt<IContactRepository>(), () async {
            if (N42Chat.callManager?.isInitialized != true) {
              await N42Chat.initializeCallManager();
            }
            return N42Chat.callManager;
          });
      final started = await service.start(
        userId: widget.userId,
        name: _contact?.effectiveDisplayName ?? widget.displayName,
        avatarUrl: widget.avatarUrl,
        video: video,
      );
      if (!started) throw StateError('Call was not started');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(S.of(context)?.callFailed ?? 'Call failed')),
        );
      }
    } finally {
      _startingCall = false;
    }
  }

  void _loadContact() {
    if (!mounted) return;
    final contactBloc = _maybeContactBloc();
    if (contactBloc == null) {
      unawaited(_loadStandaloneRelationship());
      return;
    }

    final contactState = contactBloc.state;
    if (contactState.deletedUserId != widget.userId &&
        !contactState.contacts.any((c) => c.userId == widget.userId)) {
      unawaited(_loadStandaloneRelationship());
      return;
    }
    if (contactState.status != ContactStatus.initial ||
        contactState.contacts.isNotEmpty) {
      final contact = contactState.contacts
          .where((ContactEntity c) => c.userId == widget.userId)
          .firstOrNull;
      if (mounted) {
        final nextContact = _mergeRemarkIntoContact(contact);
        final nextIsFriend = nextContact?.isFriend == true;
        if (_contact != nextContact || _isFriend != nextIsFriend) {
          setState(() {
            _contact = nextContact;
            _isStarred = nextContact?.isStarred ?? false;
            _isFriend = nextIsFriend;
          });
        }
      }
    }
  }

  Future<void> _loadStandaloneRelationship() async {
    if (_loadingRelationship || !getIt.isRegistered<IContactRepository>()) {
      return;
    }
    setState(() {
      _loadingRelationship = true;
      _relationshipFailed = false;
    });
    try {
      final repository = getIt<IContactRepository>();
      final contact = await repository.getContactById(widget.userId);
      final requests = contact?.isFriend == true
          ? <FriendRequest>[]
          : await repository.getPendingFriendRequests();
      if (!mounted) return;
      final latestState = _maybeContactBloc()?.state;
      if (latestState?.deletedUserId == widget.userId) return;
      // A sync update may have resolved the relationship while this lookup
      // was in flight. Prefer that current contact over the older response.
      final latestContact = latestState?.contacts
          .where((c) => c.userId == widget.userId)
          .firstOrNull;
      final resolvedContact = latestContact ?? contact;
      setState(() {
        _contact = _mergeRemarkIntoContact(resolvedContact);
        _isFriend = resolvedContact?.isFriend == true;
        _isStarred = resolvedContact?.isStarred ?? false;
        _standaloneRequest = (_isFriend ? <FriendRequest>[] : requests)
            .where((r) => r.userId == widget.userId)
            .firstOrNull;
      });
    } catch (_) {
      if (mounted) setState(() => _relationshipFailed = true);
    } finally {
      if (mounted) setState(() => _loadingRelationship = false);
    }
  }

  ContactBloc? _maybeContactBloc() {
    return context.read<ContactBloc?>();
  }

  ContactEntity? _mergeRemarkIntoContact(ContactEntity? contact) {
    if (contact == null) return null;
    final cachedRemark = RemarkService.instance.getRemark(widget.userId);
    if (cachedRemark == contact.remark) {
      return contact;
    }
    return _copyContactWithRemark(contact, cachedRemark);
  }

  ContactEntity _copyContactWithRemark(ContactEntity contact, String? remark) {
    return ContactEntity(
      userId: contact.userId,
      displayName: contact.displayName,
      avatarUrl: contact.avatarUrl,
      presence: contact.presence,
      lastActiveTime: contact.lastActiveTime,
      statusMessage: contact.statusMessage,
      remark: remark,
      isBlocked: contact.isBlocked,
      isFriend: contact.isFriend,
      directRoomId: contact.directRoomId,
      tags: contact.tags,
      isStarred: contact.isStarred,
      n42Username: contact.n42Username,
      walletAddress: contact.walletAddress,
      ensName: contact.ensName,
    );
  }

  void _handleRemarkUpdate(RemarkUpdateEvent event) {
    if (!mounted || event.userId != widget.userId) return;
    setState(() {
      final baseContact =
          _contact ??
          ContactEntity(
            userId: widget.userId,
            displayName: widget.displayName,
            avatarUrl: widget.avatarUrl,
          );
      _contact = _copyContactWithRemark(baseContact, event.remark);
    });
  }

  @override
  void dispose() {
    _remarkSubscription?.cancel();
    super.dispose();
  }

  String get _effectiveDisplayName {
    // 优先从 RemarkService 获取
    final remark = RemarkService.instance.getRemark(widget.userId);
    if (remark != null && remark.isNotEmpty) {
      return remark;
    }
    // 其次从 _contact 获取
    if (_contact?.remark != null && _contact!.remark!.isNotEmpty) {
      return _contact!.remark!;
    }
    return widget.displayName;
  }

  String get _n42Id {
    // 从 userId 提取 N42 ID
    if (widget.userId.startsWith('@')) {
      final colonIndex = widget.userId.indexOf(':');
      if (colonIndex > 1) {
        return widget.userId.substring(1, colonIndex);
      }
      return widget.userId.substring(1);
    }
    return widget.userId;
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = context.pageBackground;
    final textColor = context.textPrimary;
    final secondaryTextColor = context.textSecondary;
    final primaryColor = AppColors.primaryOf(context);

    // 检查 ContactBloc 是否可用
    final hasContactBloc = _maybeContactBloc() != null;

    final Widget scaffold = Scaffold(
      backgroundColor: bgColor,
      appBar: N42AppBar(
        title: _effectiveDisplayName,
        actions: [
          IconButton(
            icon: Icon(Icons.more_horiz, color: primaryColor),
            tooltip: S.of(context)?.commonMore ?? 'More',
            onPressed: () => _openSettings(),
          ),
        ],
      ),
      body: ListView(
        padding: mePagePadding,
        children: [
          // 个人资料卡片（Me 模板）
          meGroupCard(
            context,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.spacing,
                  AppDimensions.spacingL,
                  AppDimensions.spacing,
                  AppDimensions.spacingL,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    N42Avatar(
                      imageUrl: widget.avatarUrl,
                      name: _effectiveDisplayName,
                      size: 64,
                      borderRadius: AppDimensions.cardRadius,
                    ),
                    const SizedBox(width: AppDimensions.spacing),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _effectiveDisplayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 20,
                              height: 1.3,
                              fontWeight: FontWeight.w600,
                              color: textColor,
                            ),
                          ),
                          const SizedBox(height: AppDimensions.spacingXS),
                          Text(
                            S.of(context)?.contactN42Id(_n42Id) ??
                                'N42 ID: $_n42Id',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.3,
                              color: secondaryTextColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_isStarred)
                      Icon(Icons.star, color: primaryColor, size: 22),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: AppDimensions.spacingM),

          // 朋友资料与摘要
          meGroupCard(
            context,
            children: [
              meMenuItem(
                context,
                icon: Icons.badge_outlined,
                title: S.of(context)?.contactFriendInfo ?? 'Friend Info',
                subtitle: S.of(context)?.contactFriendInfoDesc ?? 'Add friend\'s remark, phone, tags, notes, photos and set permissions.',
                onTap: _openFriendInfo,
              ),
              meDivider(context),
              FriendDetailsSummary(
                userId: widget.userId,
                revision: _detailsRevision,
                onEdit: _openFriendInfo,
              ),
            ],
          ),

          const SizedBox(height: AppDimensions.spacingM),

          // 朋友圈
          meGroupCard(
            context,
            children: [
              meMenuItem(
                context,
                icon: Icons.photo_library_outlined,
                title: S.of(context)?.commonMoments ?? 'Moments',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => MomentListPage(
                        userId: widget.userId,
                        userName: _effectiveDisplayName,
                        userAvatarUrl: widget.avatarUrl,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),

          const SizedBox(height: AppDimensions.spacingM),

          // 视频号
          meGroupCard(
            context,
            children: [
              meMenuItem(
                context,
                icon: Icons.play_circle_outlined,
                title: S.of(context)?.contactVideoChannel ?? 'Video Channel',
                subtitle: _effectiveDisplayName,
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => VideoFeedPage(userId: widget.userId),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: AppDimensions.spacingL),

          // 根据是否是好友显示不同按钮
          if (_isFriend) ...[
            N42Button.primary(
              icon: Icons.chat_bubble_outline,
              text: S.of(context)?.commonSendMessage ?? 'Message',
              onPressed: widget.onSendMessage ?? _openConversation,
            ),
            const SizedBox(height: AppDimensions.spacingM),
            N42Button.secondary(
              icon: Icons.phone_outlined,
              text: S.of(context)?.contactAudioVideoCall ?? 'Audio/Video Call',
              onPressed: widget.onVideoCall ?? _showCallOptions,
            ),
          ] else ...[
            _buildAddFriendButton(),
          ],
        ],
      ),
    );

    // 如果有 ContactBloc，用 BlocListener 包装
    if (hasContactBloc) {
      return BlocListener<ContactBloc, ContactState>(
        listener: (context, state) {
          _loadContact();
          setState(
            () {},
          ); // Request changes also update the relationship action.
          if (state.status == ContactStatus.remarkUpdated &&
              state.updatedRemarkUserId == widget.userId) {
            _handleRemarkUpdate(
              RemarkUpdateEvent(
                userId: widget.userId,
                remark: state.updatedRemark,
              ),
            );
          }
        },
        child: scaffold,
      );
    }

    return scaffold;
  }

  /// 构建添加好友按钮
  Widget _buildAddFriendButton() {
    final l10n = S.of(context)!;
    final requests =
        _maybeContactBloc()?.state.friendRequests ?? <FriendRequest>[];
    final request =
        requests.where((item) => item.userId == widget.userId).firstOrNull ??
        _standaloneRequest;
    final waiting = _requestSent || request?.isOutgoing == true;
    final blocked = _contact?.isBlocked == true;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.spacing),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            key: const ValueKey('contact_relationship_action'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryFillOf(context),
              foregroundColor: Colors.white,
            ),
            onPressed:
                _isAddingFriend || _loadingRelationship || waiting || blocked
                ? null
                : _relationshipFailed
                ? _loadContact
                : request != null
                ? () async {
                    final bloc = _maybeContactBloc();
                    await Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => bloc != null
                            ? BlocProvider.value(
                                value: bloc,
                                child: const FriendRequestsPage(),
                              )
                            : BlocProvider(
                                create: (_) =>
                                    ContactBloc(getIt<IContactRepository>()),
                                child: const FriendRequestsPage(),
                              ),
                      ),
                    );
                    if (mounted) _loadContact();
                  }
                : _addFriend,
            icon: _isAddingFriend || _loadingRelationship
                ? const SizedBox.square(
                    dimension: AppDimensions.iconSizeSmall,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(waiting ? Icons.schedule : Icons.person_add_outlined),
            label: Text(
              _relationshipFailed
                  ? l10n.commonRetry
                  : waiting
                  ? l10n.contactRequestSent
                  : request != null
                  ? l10n.contactNewFriends
                  : l10n.contactAddToContacts,
            ),
          ),
          if (waiting || request != null)
            Padding(
              padding: const EdgeInsets.only(top: AppDimensions.spacingS),
              child: Text(
                l10n.contactRequestHint,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: context.textSecondary),
              ),
            ),
        ],
      ),
    );
  }

  /// 添加好友
  Future<void> _addFriend() async {
    if (_isAddingFriend || _requestSent || _requestConfirmationOpen) return;
    _requestConfirmationOpen = true;

    try {
      final l10n = S.of(context)!;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: ctx.surfaceColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
          ),
          title: Text(l10n.contactAddToContacts),
          content: Text(
            '${widget.displayName}\n${widget.userId}\n\n${l10n.contactRequestHint}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryFillOf(ctx),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.commonSend),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      setState(() => _isAddingFriend = true);
      final repository = getIt<IContactRepository>();
      await repository.startDirectChat(widget.userId);
      final contact = await repository.getContactById(widget.userId);
      if (!mounted) return;
      setState(() {
        _requestSent = contact?.isFriend != true;
        if (contact?.isFriend == true) {
          _contact = _mergeRemarkIntoContact(contact);
          _isFriend = true;
        }
      });
      final bloc = _maybeContactBloc();
      if (bloc != null) {
        bloc.add(const RefreshContacts());
      } else {
        _loadContact();
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            contact?.isFriend == true
                ? (S.of(context)?.contactAddedToContacts ?? 'Added to contacts')
                : (S.of(context)?.contactRequestPending ??
                      'Awaiting acceptance'),
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              S.of(context)?.contactAddFailedWithError(e.toString()) ??
                  'Add failed: $e',
            ),
          ),
        );
      }
    } finally {
      _requestConfirmationOpen = false;
      if (mounted) {
        setState(() {
          _isAddingFriend = false;
        });
      }
    }
  }

  void _openSettings() {
    // 获取当前的 ContactBloc
    final contactBloc = _maybeContactBloc();

    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (ctx) {
              final page = ContactSettingsPage(
                userId: widget.userId,
                displayName: _effectiveDisplayName,
                isStarred: _isStarred,
                onStarChanged: (starred) {
                  setState(() {
                    _isStarred = starred;
                  });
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
          // 返回时刷新联系人信息
          if (!mounted) return;
          _loadContact();
        });
  }

  void _openFriendInfo() {
    // 获取当前的 ContactBloc
    final contactBloc = _maybeContactBloc();

    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (ctx) {
              final page = FriendInfoPage(
                userId: widget.userId,
                displayName: widget.displayName,
                avatarUrl: widget.avatarUrl,
                remark:
                    RemarkService.instance.getRemark(widget.userId) ??
                    _contact?.remark,
              );

              if (contactBloc != null) {
                return BlocProvider.value(value: contactBloc, child: page);
              }
              return page;
            },
          ),
        )
        .then((_) {
          if (!mounted) return;
          _loadContact();
          setState(() => _detailsRevision++);
        });
  }
}

/// 朋友资料页面（图三）
class FriendInfoPage extends StatefulWidget {
  final String userId;
  final String displayName;
  final String? avatarUrl;
  final String? remark;

  const FriendInfoPage({
    super.key,
    required this.userId,
    required this.displayName,
    this.avatarUrl,
    this.remark,
  });

  @override
  State<FriendInfoPage> createState() => _FriendInfoPageState();
}

class _FriendInfoPageState extends State<FriendInfoPage> {
  String? _currentRemark;
  FriendDetailsStore? _detailsStore;
  Map<String, dynamic> _details = {};
  bool _detailsBusy = true;
  bool _pickingPhoto = false;
  String? _accountId;
  String? _homeserver;

  Future<void> _loadDetails() async {
    try {
      final session = await SecureStorageDataSource().getSession();
      if (session == null) throw StateError('No active account');
      final store = FriendDetailsStore(
        session['homeserver']!,
        session['userId']!,
        widget.userId,
      );
      final details = await store.load();
      final current = await SecureStorageDataSource().getSession();
      if (!mounted) return;
      if (current?['userId'] != session['userId'] ||
          current?['homeserver'] != session['homeserver']) {
        throw StateError('Account changed');
      }
      setState(() {
        _accountId = session['userId'];
        _homeserver = session['homeserver'];
        _detailsStore = store;
        _details = details;
        _detailsBusy = false;
      });
    } catch (_) {
      if (mounted) _showDetailsError();
    }
  }

  void _showDetailsError() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(S.of(context)?.commonSaveFailed ?? 'Save failed')),
    );
  }

  Future<bool> _saveDetails(String field, Object value) async {
    if (_detailsBusy || _detailsStore == null) return false;
    setState(() => _detailsBusy = true);
    try {
      final session = await SecureStorageDataSource().getSession();
      if (session?['userId'] != _accountId ||
          session?['homeserver'] != _homeserver) {
        throw StateError('Account changed');
      }
      final next = {..._details, field: value};
      await _detailsStore!.save(next);
      if (mounted) setState(() => _details = next);
      return true;
    } catch (_) {
      if (mounted) _showDetailsError();
      return false;
    } finally {
      if (mounted) setState(() => _detailsBusy = false);
    }
  }

  Future<void> _editText(
    String field,
    String title, {
    bool phone = false,
  }) async {
    if (_detailsBusy) return;
    final value = await showDialog<String>(
      context: context,
      builder: (_) => _FriendTextDialog(
        title: title,
        initialValue: _details[field] as String? ?? '',
        phone: phone,
      ),
    );
    if (mounted && value != null) await _saveDetails(field, value);
  }

  List<String> get _photos =>
      List<String>.from(_details['photos'] as List? ?? const []);

  Widget _photoThumbnail(String name) => FutureBuilder<File>(
    future: _detailsStore!.photo(name),
    builder: (context, snapshot) => SizedBox(
      width: 80,
      height: 80,
      child: snapshot.hasData
          ? InkWell(
              onTap: () => showDialog<void>(
                context: context,
                builder: (ctx) => Dialog(
                  backgroundColor: ctx.surfaceColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppDimensions.dialogRadius,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: InteractiveViewer(
                          child: Image.file(
                            snapshot.data!,
                            errorBuilder: (_, _, _) =>
                                const Icon(Icons.broken_image),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(
                          MaterialLocalizations.of(ctx).closeButtonLabel,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              child: Image.file(
                snapshot.data!,
                fit: BoxFit.cover,
                semanticLabel: A11yL10n.of(context).image,
                errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
              ),
            )
          : const Center(child: CircularProgressIndicator()),
    ),
  );

  StreamSubscription<RemarkUpdateEvent>? _remarkSubscription;

  @override
  void initState() {
    super.initState();
    _currentRemark = widget.remark;
    _loadRemark();
    _loadDetails();
    _remarkSubscription = RemarkService.instance.onRemarkUpdated.listen(
      _handleRemarkUpdate,
    );
  }

  @override
  void dispose() {
    _remarkSubscription?.cancel();
    super.dispose();
  }

  void _loadRemark() {
    // 优先从 RemarkService 获取（全局本地缓存）
    final remark = RemarkService.instance.getRemark(widget.userId);
    if (remark != null && remark.isNotEmpty && mounted) {
      setState(() {
        _currentRemark = remark;
      });
      return;
    }

    // 备用：从 ContactBloc 获取
    final contactBloc = _maybeContactBloc();
    if (contactBloc == null) return;

    final contactState = contactBloc.state;
    if (contactState.isLoaded) {
      final contact = contactState.contacts
          .where((ContactEntity c) => c.userId == widget.userId)
          .firstOrNull;
      if (contact != null && mounted) {
        setState(() {
          _currentRemark = contact.remark;
        });
      }
    }
  }

  ContactBloc? _maybeContactBloc() {
    return context.read<ContactBloc?>();
  }

  void _handleRemarkUpdate(RemarkUpdateEvent event) {
    if (!mounted || event.userId != widget.userId) return;
    setState(() {
      _currentRemark = event.remark;
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasContactBloc = _maybeContactBloc() != null;

    final Widget scaffold = Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: S.of(context)?.contactFriendInfo ?? 'Friend Info',
      ),
      body: ListView(
        padding: mePagePadding,
        children: [
          meSectionTitle(context, S.of(context)?.contactRemark ?? 'Remark'),
          meGroupCard(
            context,
            children: [
              _infoItem(
                icon: Icons.edit_outlined,
                title: S.of(context)?.contactRemarkName ?? 'Remark Name',
                value: _currentRemark ?? widget.displayName,
                onTap: _openEditRemark,
              ),
              meDivider(context),
              _infoItem(
                icon: Icons.phone_outlined,
                title: S.of(context)?.contactPhone ?? 'Phone',
                value: _details['phone'] as String?,
                onTap: () => _editText(
                  'phone',
                  S.of(context)?.contactPhone ?? 'Phone',
                  phone: true,
                ),
              ),
              meDivider(context),
              _infoItem(
                icon: Icons.label_outline,
                title: S.of(context)?.contactTags ?? 'Tags',
                value: List<String>.from(_details['tags'] as List? ?? const [])
                    .join(', '),
                onTap: _openTagsManagement,
              ),
              meDivider(context),
              _infoItem(
                icon: Icons.notes,
                title: S.of(context)?.contactNotes ?? 'Notes',
                value: _details['notes'] as String?,
                onTap: () =>
                    _editText('notes', S.of(context)?.contactNotes ?? 'Notes'),
              ),
              meDivider(context),
              _infoItem(
                icon: Icons.photo_library_outlined,
                title: S.of(context)?.contactPhotos ?? 'Photos',
                value:
                    S.of(context)?.contactPhotoCount(_photos.length) ??
                    '${_photos.length} photos',
                onTap: _showPhotosDialog,
              ),
            ],
          ),

          if (_detailsStore != null && _photos.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.spacing,
                AppDimensions.spacingM,
                AppDimensions.spacing,
                0,
              ),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [for (final name in _photos) _photoThumbnail(name)],
              ),
            ),

          const SizedBox(height: AppDimensions.spacingM),
          meSectionTitle(
            context,
            S.of(context)?.contactPermissions ?? 'Permissions',
          ),
          meGroupCard(
            context,
            children: [
              _infoItem(
                icon: Icons.admin_panel_settings_outlined,
                title: S.of(context)?.contactPermissions ?? 'Permissions',
                value:
                    S.of(context)?.contactChatMomentsEtc ??
                    'Chat, Moments, Sports, etc.',
                onTap: _openPermissions,
              ),
            ],
          ),

          const SizedBox(height: AppDimensions.spacingM),
          meSectionTitle(
            context,
            S.of(context)?.contactMoreInfo ?? 'More Info',
          ),
          meGroupCard(
            context,
            children: [
              _infoItem(
                icon: Icons.groups_outlined,
                title: S.of(context)?.contactCommonGroups ?? 'Groups in common',
                value: S.of(context)?.contactGroupCountLabel(0) ?? '0 groups',
                onTap: _openCommonGroups,
              ),
              meDivider(context),
              _infoItem(
                icon: Icons.source,
                title: S.of(context)?.contactSource ?? 'Source',
                value:
                    S.of(context)?.contactAddedViaSearch ?? 'Added via search',
                onTap: () {},
                showChevron: false,
              ),
              meDivider(context),
              _infoItem(
                icon: Icons.schedule_outlined,
                title: S.of(context)?.contactAddTime ?? 'Add time',
                value: S.of(context)?.commonUnknownMember ?? 'Unknown',
                onTap: () {},
                showChevron: false,
              ),
            ],
          ),
        ],
      ),
    );

    // 如果有 ContactBloc，用 BlocListener 包装
    if (hasContactBloc) {
      return BlocListener<ContactBloc, ContactState>(
        listener: (context, state) {
          if (state.status == ContactStatus.remarkUpdated &&
              state.updatedRemarkUserId == widget.userId) {
            _handleRemarkUpdate(
              RemarkUpdateEvent(
                userId: widget.userId,
                remark: state.updatedRemark,
              ),
            );
          } else if (state.status == ContactStatus.loaded) {
            _loadRemark();
          }
        },
        child: scaffold,
      );
    }

    return scaffold;
  }

  Widget _infoItem({
    required IconData icon,
    required String title,
    String? value,
    required VoidCallback onTap,
    bool showChevron = true,
  }) {
    return meMenuItem(
      context,
      icon: icon,
      title: title,
      trailing: value != null && value.isNotEmpty
          ? ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 140),
              child: Text(
                value,
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.3,
                  color: context.textSecondary,
                ),
              ),
            )
          : null,
      showChevron: showChevron,
      onTap: showChevron ? onTap : null,
    );
  }

  Future<void> _openTagsManagement() async {
    if (_detailsBusy) return;
    final tags = await Navigator.of(context).push<List<String>>(
      MaterialPageRoute(
        builder: (_) => TagsManagementPage(
          selectMode: true,
          selectedTags: List<String>.from(
            _details['tags'] as List? ?? const [],
          ),
        ),
      ),
    );
    if (mounted && tags != null) await _saveDetails('tags', tags);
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

  void _openCommonGroups() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CommonGroupsPage(
          userId: widget.userId,
          displayName: widget.displayName,
        ),
      ),
    );
  }

  Future<void> _showPhotosDialog() async {
    if (_detailsBusy || _pickingPhoto || _detailsStore == null) return;
    _pickingPhoto = true;
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => FriendPhotosPage(
            store: _detailsStore!,
            photos: _photos,
            onSave: (photos) async =>
                mounted && await _saveDetails('photos', photos),
          ),
        ),
      );
    } finally {
      _pickingPhoto = false;
    }
  }

  void _openEditRemark() {
    Navigator.of(context)
        .push<String?>(
          MaterialPageRoute<String?>(
            builder: (ctx) {
              // 传递 ContactBloc
              ContactBloc? contactBloc;
              try {
                contactBloc = context.read<ContactBloc>();
              } catch (e) {
                // ContactBloc 可能不可用
                debugLog('Error: $e');
              }

              final page = EditRemarkPage(
                userId: widget.userId,
                currentRemark: _currentRemark,
                displayName: widget.displayName,
              );

              if (contactBloc != null) {
                return BlocProvider.value(value: contactBloc, child: page);
              }
              return page;
            },
          ),
        )
        .then((newRemark) {
          if (!mounted) return;
          // 如果有返回值，直接更新显示
          if (newRemark != null || newRemark == '') {
            setState(() {
              _currentRemark = newRemark?.isEmpty == true ? null : newRemark;
            });
          }
          // 同时尝试从 ContactBloc 刷新
          _loadRemark();
        });
  }
}

/// 编辑备注页面（图四）
class EditRemarkPage extends StatefulWidget {
  final String userId;
  final String? currentRemark;
  final String displayName;

  const EditRemarkPage({
    super.key,
    required this.userId,
    this.currentRemark,
    required this.displayName,
  });

  @override
  State<EditRemarkPage> createState() => _EditRemarkPageState();
}

class _EditRemarkPageState extends State<EditRemarkPage> {
  late TextEditingController _remarkController;
  bool _isSaving = false;
  String? _pendingRemarkToSave;

  @override
  void initState() {
    super.initState();
    _remarkController = TextEditingController(
      text: widget.currentRemark ?? widget.displayName,
    );
  }

  @override
  void dispose() {
    _remarkController.dispose();
    super.dispose();
  }

  void _save() async {
    if (_isSaving) return;

    final remark = _remarkController.text.trim();
    final remarkToSave = remark.isEmpty ? null : remark;

    if (!mounted) return;
    try {
      setState(() {
        _isSaving = true;
        _pendingRemarkToSave = remarkToSave;
      });
      context.read<ContactBloc>().add(
        SetContactRemark(widget.userId, remarkToSave),
      );
      debugLog('EditRemarkPage: ContactBloc notified');
    } catch (e) {
      debugLog('EditRemarkPage: ContactBloc not available: $e');
      await RemarkService.instance.setRemark(widget.userId, remarkToSave);
      debugLog('EditRemarkPage: Remark saved to RemarkService fallback');
      if (mounted) {
        setState(() {
          _isSaving = false;
          _pendingRemarkToSave = null;
        });
        Navigator.of(context).pop(remarkToSave);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final bgColor = context.pageBackground;
    final cardColor = AppColors.inputBgOf(isDark);
    final textColor = context.textPrimary;
    final hintColor = context.textSupporting;

    final scaffold = Scaffold(
      backgroundColor: bgColor,
      appBar: N42AppBar(
        title: S.of(context)?.contactEditRemark ?? 'Edit Remark',
        centerTitle: true,
        leadingWidth: 70,
        leading: Center(
          child: N42TapArea(
            onTap: () => Navigator.of(context).pop(),
            child: Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Text(
                S.of(context)?.commonCancel ?? 'Cancel',
                style: TextStyle(fontSize: 16, color: textColor),
              ),
            ),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: N42TapArea(
              onTap: _isSaving ? null : _save,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryFillOf(context),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        S.of(context)?.contactDoneButton ?? 'Done',
                        style: const TextStyle(
                          fontSize: 15,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: mePagePadding,
        children: [
          meSectionTitle(
            context,
            S.of(context)?.contactRemarkName ?? 'Remark Name',
          ),
          meGroupCard(
            context,
            children: [
              TextField(
                controller: _remarkController,
                style: TextStyle(fontSize: 16, color: textColor),
                decoration: InputDecoration(
                  hintText: widget.displayName,
                  hintStyle: TextStyle(color: hintColor),
                  filled: true,
                  fillColor: cardColor,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.spacing,
                    vertical: AppDimensions.spacingM,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (context.read<ContactBloc?>() == null) {
      return scaffold;
    }

    return BlocListener<ContactBloc, ContactState>(
      listenWhen: (previous, current) =>
          _isSaving &&
          (previous.status != current.status ||
              previous.updatedRemarkUserId != current.updatedRemarkUserId ||
              previous.errorMessage != current.errorMessage),
      listener: (context, state) {
        if (state.status == ContactStatus.remarkUpdated &&
            state.updatedRemarkUserId == widget.userId) {
          final savedRemark = _pendingRemarkToSave;
          setState(() {
            _isSaving = false;
            _pendingRemarkToSave = null;
          });
          Navigator.of(context).pop(savedRemark);
        } else if (state.status == ContactStatus.error) {
          final errorMessage =
              state.errorMessage ??
              S.of(context)?.ui3SaveRemarkFailed ??
              'Failed to save remark';
          setState(() {
            _isSaving = false;
            _pendingRemarkToSave = null;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              backgroundColor: AppColors.errorFill,
            ),
          );
        }
      },
      child: scaffold,
    );
  }
}

class _FriendTextDialog extends StatefulWidget {
  final String title;
  final String initialValue;
  final bool phone;
  const _FriendTextDialog({
    required this.title,
    required this.initialValue,
    required this.phone,
  });
  @override
  State<_FriendTextDialog> createState() => _FriendTextDialogState();
}

class _FriendTextDialogState extends State<_FriendTextDialog> {
  late final _controller = TextEditingController(text: widget.initialValue);
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: context.surfaceColor,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
    ),
    title: Text(widget.title),
    content: TextField(
      controller: _controller,
      keyboardType: widget.phone
          ? TextInputType.phone
          : TextInputType.multiline,
      maxLines: widget.phone ? 1 : 4,
      decoration: InputDecoration(
        filled: true,
        fillColor: ChatColors.of(context).recessedFill,
        border: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spacing,
          vertical: AppDimensions.spacingM,
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
      ),
      N42Button.primary(
        expanded: false,
        onPressed: () => Navigator.pop(context, _controller.text.trim()),
        text: S.of(context)?.commonSave ?? 'Save',
      ),
    ],
  );
}
