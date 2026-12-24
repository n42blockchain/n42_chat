import '../../widgets/common/contact_index_bar.dart';
import '../../../data/datasources/matrix/message/encrypted_send_guard.dart';
import '../../widgets/common/friend_request_card.dart';
import '../../../core/theme/app_dimensions.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../domain/entities/contact_entity.dart';
import '../../../domain/entities/conversation_entity.dart';
import '../../../domain/entities/group_entity.dart';
import '../../../domain/repositories/contact_repository.dart';
import '../../../domain/repositories/message_repository.dart';
import '../../blocs/chat/chat_bloc.dart';
import '../../blocs/contact/contact_bloc.dart';
import '../../blocs/contact/contact_event.dart';
import '../../blocs/contact/contact_state.dart';
import '../../blocs/group/group_bloc.dart';
import '../../blocs/group/group_event.dart';
import '../../blocs/group/group_state.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/detail_group.dart';
import '../../widgets/common/me_style_widgets.dart';
import '../chat/chat_page.dart';
import '../contact/chat_only_friends_page.dart';
import '../contact/enterprise_contacts_page.dart';
import '../contact/official_accounts_page.dart';
import '../contact/service_accounts_page.dart';
import '../contact/tags_management_page.dart';
import '../group/create_group_page.dart';
import '../qrcode/scan_qr_page.dart';
import '../../../n42_chat.dart';
import 'contact_tile.dart';
import 'contact_detail_page.dart';
import '../../../core/utils/debug_log.dart';

/// 通讯录页面（仿微信）
class ContactListPage extends StatefulWidget {
  /// 是否显示 AppBar（嵌入到主框架时可设为 false）
  final bool showAppBar;

  final GroupBloc? groupBloc;

  const ContactListPage({super.key, this.showAppBar = true, this.groupBloc});

  @override
  State<ContactListPage> createState() => _ContactListPageState();
}

const _searchPause = Duration(milliseconds: 300);

class _ContactListPageState extends State<ContactListPage> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final Map<String, GlobalKey> _letterKeys = {};
  Timer? _searchDebounce;

  late final GroupBloc _groupBloc;

  @override
  void initState() {
    super.initState();
    context.read<ContactBloc>().add(const LoadContacts());
    _groupBloc = widget.groupBloc ?? getIt<GroupBloc>();
    if (widget.groupBloc == null) _groupBloc.add(const LoadGroups());
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _scrollController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    if (widget.groupBloc == null) _groupBloc.close();
    super.dispose();
  }

  void _onLetterTap(String letter) {
    final key = _letterKeys[letter];
    if (key?.currentContext != null) {
      Scrollable.ensureVisible(
        key!.currentContext!,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }

  /// The first keystroke searches at once; the ones that follow quickly are
  /// merged into a single search when typing pauses.
  void _onSearchChanged(String query) {
    final typing = _searchDebounce?.isActive ?? false;
    _searchDebounce?.cancel();
    if (query.isEmpty) {
      context.read<ContactBloc>().add(const ClearSearch());
      return;
    }
    if (!typing) _search(query);
    _searchDebounce = Timer(_searchPause, () {
      if (typing) _search(query);
    });
  }

  void _search(String query) =>
      context.read<ContactBloc>().add(SearchContacts(query));

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final bgColor = context.pageBackground;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: widget.showAppBar
          ? N42AppBar(
              title: S.of(context)?.commonContacts ?? 'Contacts',
              showBackButton: false,
              actions: [
                IconButton(
                  icon: Icon(
                    Icons.person_add_outlined,
                    color: AppColors.primaryOf(context),
                  ),
                  tooltip: S.of(context)?.commonAddFriend ?? 'Add Friend',
                  onPressed: _showAddContactDialog,
                ),
              ],
            )
          : null,
      body: Column(
        children: [
          // 搜索栏（始终显示）
          _buildSearchBar(isDark),

          // 联系人列表
          Expanded(
            child: BlocConsumer<ContactBloc, ContactState>(
              listener: (context, state) {
                if (ModalRoute.of(context)?.isCurrent != true) {
                  return;
                }
                if (state.status == ContactStatus.chatStarted) {
                  final roomId = state.startedChatRoomId;
                  if (roomId == null || roomId.isEmpty) {
                    return;
                  }
                  unawaited(N42Chat.openConversation(roomId, context: context));
                } else if (state.status == ContactStatus.error) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(state.errorMessage ?? '')),
                  );
                }
              },
              builder: (context, state) {
                if (state.searchQuery.isNotEmpty) {
                  return _buildSearchResults(state, isDark);
                }
                if (state.isLoading &&
                    state.contacts.isEmpty &&
                    state.friendRequests.isEmpty) {
                  return const PeopleListSkeleton();
                }

                if (state.status == ContactStatus.error &&
                    state.contacts.isEmpty &&
                    state.friendRequests.isEmpty) {
                  return N42EmptyState(
                    icon: Icons.error_outline,
                    title: S.of(context)?.commonLoadFailed ?? 'Load failed',
                    description: state.errorMessage,
                    buttonText: S.of(context)?.commonRetry ?? 'Retry',
                    onButtonPressed: () {
                      context.read<ContactBloc>().add(const LoadContacts());
                    },
                  );
                }

                if (state.isLoaded ||
                    state.contacts.isNotEmpty ||
                    state.friendRequests.isNotEmpty) {
                  return _buildContactList(state, isDark);
                }

                return N42EmptyState(
                  icon: Icons.contacts_outlined,
                  title: S.of(context)?.commonNoContacts ?? 'No contacts',
                  description:
                      S.of(context)?.contactAddFriendsToChat ??
                      'Add friends to start chatting',
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spacing,
        vertical: AppDimensions.spacingS,
      ),
      child: N42SearchBar(
        controller: _searchController,
        focusNode: _searchFocusNode,
        showCancelButton: false,
        onChanged: _onSearchChanged,
      ),
    );
  }

  Widget _buildContactList(ContactState state, bool isDark) {
    // 搜索模式
    if (state.searchQuery.isNotEmpty) {
      return _buildSearchResults(state, isDark);
    }

    // Keep the keys: new ones would rebuild every heading on each update.
    _letterKeys.removeWhere(
      (letter, _) => !state.indexLetters.contains(letter),
    );
    for (final letter in state.indexLetters) {
      _letterKeys.putIfAbsent(letter, GlobalKey.new);
    }

    // 完整的索引字母列表
    const fullIndexLetters = [
      '🔍',
      '☆',
      'A',
      'B',
      'C',
      'D',
      'E',
      'F',
      'G',
      'H',
      'I',
      'J',
      'K',
      'L',
      'M',
      'N',
      'O',
      'P',
      'Q',
      'R',
      'S',
      'T',
      'U',
      'V',
      'W',
      'X',
      'Y',
      'Z',
      '#',
    ];

    return Stack(
      children: [
        // 联系人列表
        RefreshIndicator(
          onRefresh: () async {
            final completion = Completer<void>();
            context.read<ContactBloc>().add(
              RefreshContacts(completion: completion),
            );
            try {
              await completion.future.timeout(const Duration(seconds: 30));
            } on TimeoutException {
              // Preserve the list while the outstanding request finishes.
            }
          },
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              // 功能入口
              SliverToBoxAdapter(child: _buildFunctionEntries(state)),

              // 按字母分组的联系人
              for (final letter in state.indexLetters) ...[
                // 字母标题
                SliverToBoxAdapter(
                  key: _letterKeys[letter],
                  child: _ListHeading(
                    letter == '☆'
                        ? S.of(context)!.contactStarredFriends
                        : letter,
                  ),
                ),
                // 该字母下的联系人
                SliverPadding(
                  padding: _listInset,
                  sliver: SliverList.builder(
                    itemCount: state.groupedContacts[letter]?.length ?? 0,
                    itemBuilder: (context, index) {
                      final contacts = state.groupedContacts[letter]!;
                      final contact = contacts[index];
                      return LazyCardRow(
                        isFirst: index == 0,
                        isLast: index == contacts.length - 1,
                        child: ContactTile(
                          contact: contact,
                          onTap: () => _onContactTap(contact),
                          onLongPress: () => _showContactMenu(contact),
                        ),
                      );
                    },
                  ),
                ),
              ],

              // 底部统计
              SliverToBoxAdapter(
                child: _buildFooter(state.contacts.length, isDark),
              ),
            ],
          ),
        ),

        // 右侧字母索引条
        Positioned(
          right: 0,
          width: AppDimensions.buttonHeight,
          top: 0,
          bottom: AppDimensions.spacingXL,
          child: Center(
            child: SizedBox.expand(
              child: ContactIndexBar(
                letters: fullIndexLetters,
                onLetterTap: (letter) {
                  if (letter == '🔍') {
                    _searchController.clear();
                    _searchFocusNode.requestFocus();
                  } else if (letter == '☆' && !_letterKeys.containsKey('☆')) {
                    // 滚动到顶部
                    _scrollController.animateTo(
                      0,
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOut,
                    );
                  } else {
                    _onLetterTap(letter);
                  }
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchResults(ContactState state, bool isDark) {
    final localResults = state.filteredContacts;
    final globalResults = state.searchResults;

    if (state.searchFailed) {
      return N42EmptyState.error(
        title: S.of(context)!.commonLoadFailed,
        buttonText: S.of(context)!.commonRetry,
        description: S.of(context)!.ui3CheckNetworkRetry,
        onButtonPressed: () => _search(_searchController.text),
      );
    }

    if (localResults.isEmpty &&
        globalResults.isEmpty &&
        !state.isSearching &&
        !state.isGlobalSearching) {
      return N42EmptyState(
        icon: Icons.search_off,
        title: S.of(context)?.contactNotFound ?? 'Contact not found',
        description:
            S.of(context)?.contactTryOtherKeywords ??
            'Try other keywords or global search',
        buttonText: S.of(context)!.commonClear,
        onButtonPressed: () {
          final searchWasAlreadyEmpty = _searchController.text.isEmpty;
          _searchController.clear();
          if (searchWasAlreadyEmpty) {
            context.read<ContactBloc>().add(const ClearSearch());
          }
          setState(() {});
        },
      );
    }

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        if (localResults.isNotEmpty)
          ..._resultSection(
            S.of(context)?.commonContacts ?? 'Contacts',
            localResults,
          ),
        if (state.isSearching || state.isGlobalSearching)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(AppDimensions.spacing),
              child: Center(child: CircularProgressIndicator()),
            ),
          ),
        if (globalResults.isNotEmpty)
          ..._resultSection(
            S.of(context)?.contactSearchResults ?? 'Search Results',
            globalResults,
            showOnlineStatus: false,
          ),
        const SliverToBoxAdapter(
          child: SizedBox(height: AppDimensions.spacingXL),
        ),
      ],
    );
  }

  List<Widget> _resultSection(
    String title,
    List<ContactEntity> contacts, {
    bool showOnlineStatus = true,
  }) => [
    SliverToBoxAdapter(child: _ListHeading(title)),
    SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.spacing),
      sliver: SliverList.builder(
        itemCount: contacts.length,
        itemBuilder: (context, index) => LazyCardRow(
          isFirst: index == 0,
          isLast: index == contacts.length - 1,
          child: ContactTile(
            contact: contacts[index],
            showOnlineStatus: showOnlineStatus,
            onTap: () => _onContactTap(contacts[index]),
          ),
        ),
      ),
    ),
  ];

  Widget _buildFunctionEntries(ContactState state) {
    final l10n = S.of(context);
    return Padding(
      padding: _listInset.copyWith(top: AppDimensions.spacingS),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppDimensions.radiusXL),
        child: Column(
          children: [
            _buildFunctionItem(
              icon: Icons.person_add_alt_1_outlined,
              title: l10n?.contactNewFriends ?? 'New Friends',
              badgeCount: state.friendRequests
                  .where((r) => !r.isOutgoing)
                  .length,
              onTap: _showFriendRequestsPage,
            ),
            _buildItemDivider(),
            _buildFunctionItem(
              icon: Icons.chat_bubble_outline,
              title: l10n?.contactChatOnlyFriends ?? 'Chat-only Friends',
              onTap: _openChatOnlyFriendsPage,
            ),
            _buildItemDivider(),
            BlocSelector<GroupBloc, GroupState, int>(
              bloc: _groupBloc,
              selector: (groupState) => groupState.invites.length,
              builder: (context, inviteCount) => _buildFunctionItem(
                icon: Icons.groups_outlined,
                title: l10n?.commonGroupChat ?? 'Group Chat',
                badgeCount: inviteCount,
                onTap: _showGroupsPage,
              ),
            ),
            _buildItemDivider(),
            _buildFunctionItem(
              icon: Icons.sell_outlined,
              title: l10n?.contactTags ?? 'Tags',
              onTap: _openTagsManagementPage,
            ),
            _buildItemDivider(),
            _buildFunctionItem(
              icon: Icons.campaign_outlined,
              title: l10n?.contactOfficialAccounts ?? 'Official Accounts',
              onTap: _openOfficialAccountsPage,
            ),
            _buildItemDivider(),
            _buildFunctionItem(
              icon: Icons.support_agent_outlined,
              title: l10n?.contactServiceAccounts ?? 'Service Accounts',
              onTap: _openServiceAccountsPage,
            ),
            _buildItemDivider(),
            _buildFunctionItem(
              icon: Icons.business_outlined,
              title: l10n?.contactEnterpriseContacts ?? 'Enterprise Contacts',
              onTap: _openEnterpriseContactsPage,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFunctionItem({
    required IconData icon,
    required String title,
    int badgeCount = 0,
    VoidCallback? onTap,
  }) {
    return Material(
      color: context.surfaceColor,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spacing,
            vertical: AppDimensions.spacingS,
          ),
          child: Row(
            children: [
              meIconBox(context, icon),
              const SizedBox(width: AppDimensions.spacingM),
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.listTitle.copyWith(
                    color: context.textPrimary,
                  ),
                ),
              ),
              if (badgeCount > 0)
                Container(
                  constraints: const BoxConstraints(minWidth: 20),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.errorFill,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$badgeCount',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              const SizedBox(width: AppDimensions.spacingXS),
              Icon(AppIcons.chevron, color: context.textSecondary, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildItemDivider() => Divider(
    height: 1,
    indent: 68,
    endIndent: AppDimensions.spacing,
    color: context.dividerThin,
  );

  Widget _buildFooter(int count, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      alignment: Alignment.center,
      child: Text(
        S.of(context)?.contactCount(count) ?? '$count contacts',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 14,
          height: 1.3,
          color: context.textSecondary,
        ),
      ),
    );
  }

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          S.of(context)?.commonFeatureComingSoon(feature) ??
              '$feature coming soon',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _onContactTap(ContactEntity contact) {
    final bloc = context.read<ContactBloc>();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: bloc,
          child: ContactDetailPage(
            userId: contact.userId,
            displayName: contact.effectiveDisplayName,
            avatarUrl: contact.avatarUrl,
            onSendMessage: () => _startChatWithContact(contact),
          ),
        ),
      ),
    );
  }

  void _openChatOnlyFriendsPage() {
    final bloc = context.read<ContactBloc>();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            BlocProvider.value(value: bloc, child: const ChatOnlyFriendsPage()),
      ),
    );
  }

  void _openTagsManagementPage() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const TagsManagementPage()));
  }

  void _openOfficialAccountsPage() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const OfficialAccountsPage()),
    );
  }

  void _openServiceAccountsPage() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ServiceAccountsPage()),
    );
  }

  void _openEnterpriseContactsPage() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const EnterpriseContactsPage()),
    );
  }

  /// 显示联系人操作菜单
  void _showContactMenu(ContactEntity contact) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Material(
        color: context.surfaceColor,
        clipBehavior: Clip.antiAlias,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusXL),
        ),
        child: SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              // 联系人信息头部
              Container(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    N42Avatar(
                      imageUrl: contact.avatarUrl,
                      name: contact.effectiveDisplayName,
                      size: 48,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            contact.effectiveDisplayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              height: 1.3,
                              color: context.textPrimary,
                            ),
                          ),
                          Text(
                            contact.userId,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.3,
                              color: context.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              // 发消息
              ListTile(
                leading: const Icon(Icons.chat_bubble_outline),
                title: Text(S.of(context)?.commonSendMessage ?? 'Message'),
                onTap: () {
                  Navigator.pop(context);
                  _startChatWithContact(contact);
                },
              ),
              // 推荐给朋友
              ListTile(
                leading: const Icon(Icons.person_add_alt_1_outlined),
                title: Text(
                  S.of(context)?.contactRecommendToFriend ?? 'Share contact',
                ),
                onTap: () {
                  Navigator.pop(context);
                  _recommendToFriend(contact);
                },
              ),
              // 添加到桌面
              ListTile(
                leading: const Icon(Icons.add_to_home_screen),
                title: Text(
                  S.of(context)?.contactAddToHomeScreen ?? 'Add to home screen',
                ),
                onTap: () {
                  Navigator.pop(context);
                  _showComingSoon(
                    S.of(context)?.contactAddToHomeScreen ??
                        'Add to home screen',
                  );
                },
              ),
              // 设置备注
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: Text(S.of(context)?.commonSetRemark ?? 'Set remark'),
                onTap: () {
                  Navigator.pop(context);
                  _setContactRemark(contact);
                },
              ),
              const SizedBox(height: 8),
              // 取消按钮
              ListTile(
                leading: const Icon(Icons.close),
                title: Text(S.of(context)?.commonCancel ?? 'Cancel'),
                onTap: () => Navigator.pop(context),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  /// 推荐给朋友
  Future<void> _recommendToFriend(ContactEntity contact) async {
    final isDark = context.isDarkMode;

    final selectedContact = await showModalBottomSheet<ContactEntity>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          _RecommendContactSheet(excludeUserId: contact.userId, isDark: isDark),
    );

    if (selectedContact == null || !mounted) return;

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
              Text(S.of(context)?.contactSendingCard ?? 'Sending card...'),
            ],
          ),
          duration: const Duration(seconds: 2),
        ),
      );

      final contactRepository = getIt<IContactRepository>();
      final messageRepository = getIt<IMessageRepository>();
      final roomId = await contactRepository.startDirectChat(
        selectedContact.userId,
      );

      final eventId = await messageRepository.sendContactCard(
        roomId,
        userId: contact.userId,
        displayName: contact.effectiveDisplayName,
        avatarUrl: contact.avatarUrl,
      );
      if (eventId == null || eventId.isEmpty) {
        throw StateError('Failed to send contact card');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              S
                      .of(context)
                      ?.contactRecommendedCardTo(
                        contact.effectiveDisplayName,
                        selectedContact.effectiveDisplayName,
                      ) ??
                  'Recommended ${contact.effectiveDisplayName}\'s card to ${selectedContact.effectiveDisplayName}',
            ),
            backgroundColor: ChatContrast.fillForWhiteText(AppColors.success),
          ),
        );
      }
    } catch (e) {
      debugLog('Recommend to friend error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is EncryptedSendNotReady
                  ? (S.of(context)?.chatEncryptionNotReady ??
                        'Secure connection is not ready. Please retry.')
                  : (S.of(context)?.contactRecommendFailed(e.toString()) ??
                        'Recommend failed: $e'),
            ),
            backgroundColor: AppColors.errorFill,
          ),
        );
      }
    }
  }

  /// 设置联系人备注
  void _setContactRemark(ContactEntity contact) {
    final controller = TextEditingController(text: contact.remark);
    final navigator = Navigator.of(context, rootNavigator: true);

    final route = DialogRoute<void>(
      context: context,
      themes: InheritedTheme.capture(from: context, to: navigator.context),
      builder: (dialogContext) => AlertDialog(
        title: Text(S.of(context)?.commonSetRemark ?? 'Set remark'),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText:
                S.of(context)?.contactEnterRemarkName ?? 'Enter remark name',
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              icon: const Icon(Icons.clear),
              tooltip: S.of(context)?.commonClear ?? 'Clear',
              onPressed: () => controller.clear(),
            ),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final remark = controller.text.trim();
              Navigator.pop(dialogContext);
              context.read<ContactBloc>().add(
                SetContactRemark(
                  contact.userId,
                  remark.isEmpty ? null : remark,
                ),
              );
            },
            child: Text(S.of(context)?.commonConfirm ?? 'OK'),
          ),
        ],
      ),
    );
    navigator.push(route);
    unawaited(route.completed.whenComplete(controller.dispose));
  }

  Future<void> _startChatWithContact(ContactEntity contact) async {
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
              Text(S.of(context)?.contactOpeningChat ?? 'Opening chat...'),
            ],
          ),
          duration: const Duration(seconds: 2),
        ),
      );

      final contactRepository = getIt<IContactRepository>();
      final roomId = await contactRepository.startDirectChat(contact.userId);

      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();

      final conversation = ConversationEntity(
        id: roomId,
        name: contact.effectiveDisplayName,
        avatarUrl: contact.avatarUrl,
        type: ConversationType.direct,
        directUserId: contact.userId,
        lastMessage: null,
        lastMessageTime: null,
        unreadCount: 0,
      );

      final contactBloc = context.read<ContactBloc>();

      unawaited(
        Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (ctx) => MultiBlocProvider(
              providers: [
                BlocProvider(create: (_) => getIt<ChatBloc>()),
                BlocProvider.value(value: contactBloc),
              ],
              child: ChatPage(
                conversation: conversation,
                onBack: () => Navigator.of(ctx).pop(),
              ),
            ),
          ),
        ),
      );
    } catch (e) {
      debugLog('Start chat error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              S.of(context)?.contactOpenChatFailed(e.toString()) ??
                  'Open chat failed: $e',
            ),
            backgroundColor: AppColors.errorFill,
          ),
        );
      }
    }
  }

  void _showAddContactDialog() {
    var userId = '';
    void submit(BuildContext dialogContext) {
      if (userId.trim().isEmpty) return;
      Navigator.pop(dialogContext);
      context.read<ContactBloc>().add(StartChat(userId.trim()));
    }

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.of(context)?.contactAddContact ?? 'Add Contact'),
        content: TextField(
          decoration: InputDecoration(
            hintText: S.of(context)?.contactEnterUserId ?? 'Enter user ID',
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              icon: const Icon(Icons.qr_code_scanner),
              tooltip: S.of(context)?.commonScan ?? 'Scan',
              onPressed: () {
                Navigator.pop(dialogContext);
                Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const ScanQRPage()),
                );
              },
            ),
          ),
          onChanged: (value) => userId = value,
          onSubmitted: (_) => submit(dialogContext),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () => submit(dialogContext),
            child: Text(S.of(context)?.commonConfirm ?? 'Confirm'),
          ),
        ],
      ),
    );
  }

  void _showFriendRequestsPage() {
    final contactBloc = context.read<ContactBloc>();
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (ctx) => BlocProvider.value(
          value: contactBloc,
          child: const FriendRequestsPage(),
        ),
      ),
    );
  }

  void _showGroupsPage() {
    final contactBloc = context.read<ContactBloc>();
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (ctx) => BlocProvider.value(
          value: contactBloc,
          child: const _GroupListPage(),
        ),
      ),
    );
  }
}

/// Space the letter index takes on the right of the list.
const EdgeInsets _listInset = EdgeInsets.only(
  left: AppDimensions.spacing,
  right: AppDimensions.buttonHeight,
);

class _ListHeading extends StatelessWidget {
  const _ListHeading(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppDimensions.spacingXL,
      AppDimensions.spacing,
      AppDimensions.spacing,
      AppDimensions.spacingS,
    ),
    child: Semantics(
      header: true,
      child: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.listSubtitle.copyWith(
          fontWeight: FontWeight.w600,
          color: context.textSecondary,
        ),
      ),
    ),
  );
}

// ==================== 子页面组件 ====================

/// 新的朋友（好友请求）页面
class FriendRequestsPage extends StatefulWidget {
  const FriendRequestsPage();

  @override
  State<FriendRequestsPage> createState() => FriendRequestsPageState();
}

class FriendRequestsPageState extends State<FriendRequestsPage> {
  final Set<String> _pendingActions = {};
  final Set<String> _completedActions = {};

  @override
  void initState() {
    super.initState();
    context.read<ContactBloc>().add(const LoadFriendRequests());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: S.of(context)?.contactNewFriends ?? 'New Friends',
      ),
      body: BlocBuilder<ContactBloc, ContactState>(
        builder: (context, state) {
          if (state.hasError && state.friendRequests.isEmpty) {
            return N42EmptyState.error(
              title: S.of(context)!.commonLoadFailed,
              description: S.of(context)!.ui3CheckNetworkRetry,
              buttonText: S.of(context)!.commonRetry,
              onButtonPressed: () =>
                  context.read<ContactBloc>().add(const LoadFriendRequests()),
            );
          }
          if (!state.isLoaded && state.friendRequests.isEmpty) {
            return const PeopleListSkeleton();
          }

          final requests = state.friendRequests
              .where((r) => !_completedActions.contains(r.id))
              .toList();

          if (requests.isEmpty) {
            return N42EmptyState(
              icon: Icons.person_add_disabled_rounded,
              title:
                  S.of(context)?.contactNoFriendRequests ??
                  'No friend requests',
            );
          }

          final incoming = requests.where((r) => !r.isOutgoing).toList();
          final outgoing = requests.where((r) => r.isOutgoing).toList();
          return CustomScrollView(
            slivers: [
              if (incoming.isNotEmpty)
                ..._requestSection(
                  S.of(context)!.contactRequestsIncoming,
                  incoming,
                ),
              if (outgoing.isNotEmpty)
                ..._requestSection(
                  S.of(context)!.contactRequestsOutgoing,
                  outgoing,
                ),
              const SliverToBoxAdapter(
                child: SizedBox(height: AppDimensions.spacingXL),
              ),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _requestSection(String title, List<FriendRequest> requests) => [
    SliverToBoxAdapter(child: _ListHeading(title)),
    SliverList.builder(
      itemCount: requests.length,
      itemBuilder: (context, index) => _buildRequestItem(requests[index]),
    ),
  ];

  Widget _buildRequestItem(FriendRequest request) => FriendRequestCard(
    request: request,
    busy: _pendingActions.contains(request.id),
    onAccept: () => _respondToRequest(request, accept: true),
    onReject: () => _respondToRequest(request, accept: false),
    onProfile: () => Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: context.read<ContactBloc>(),
          child: ContactDetailPage(
            userId: request.userId,
            displayName: request.userName,
            avatarUrl: request.userAvatarUrl,
          ),
        ),
      ),
    ),
  );

  Future<void> _respondToRequest(
    FriendRequest request, {
    required bool accept,
  }) async {
    if (!_pendingActions.add(request.id)) return;
    setState(() {});
    try {
      final repository = getIt<IContactRepository>();
      if (accept) {
        await repository.acceptFriendRequest(request.id);
      } else {
        await repository.rejectFriendRequest(request.id);
      }
      if (!mounted) return;
      setState(() => _completedActions.add(request.id));
      context.read<ContactBloc>().add(const RefreshContacts());
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            accept
                ? S
                          .of(context)
                          ?.contactAcceptedFriendRequest(request.userName) ??
                      'Friend request accepted'
                : S
                          .of(context)
                          ?.contactRejectedFriendRequest(request.userName) ??
                      'Friend request rejected',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(S.of(context)?.commonSaveFailed ?? 'Operation failed'),
          backgroundColor: AppColors.errorFill,
        ),
      );
    } finally {
      if (mounted) setState(() => _pendingActions.remove(request.id));
    }
  }
}

/// 群聊列表页面
class _GroupListPage extends StatefulWidget {
  const _GroupListPage();

  @override
  State<_GroupListPage> createState() => _GroupListPageState();
}

class _GroupListPageState extends State<_GroupListPage> {
  late final GroupBloc _groupBloc;

  @override
  void initState() {
    super.initState();
    _groupBloc = getIt<GroupBloc>();
    _groupBloc.add(const LoadGroups());
  }

  @override
  void dispose() {
    _groupBloc.close();
    super.dispose();
  }

  void _navigateToCreateGroup() async {
    final contactBloc = context.read<ContactBloc>();

    final roomId = await Navigator.push<String>(
      context,
      MaterialPageRoute<String>(
        builder: (ctx) => MultiBlocProvider(
          providers: [
            BlocProvider.value(value: _groupBloc),
            BlocProvider.value(value: contactBloc),
          ],
          child: const CreateGroupPage(),
        ),
      ),
    );

    if (roomId != null && roomId.isNotEmpty && mounted) {
      // 创建成功后，跳转到聊天页面
      _navigateToChat(roomId);
    }
  }

  void _navigateToChat(String roomId) {
    // 获取 ChatBloc
    ChatBloc? chatBloc;
    try {
      chatBloc = context.read<ChatBloc>();
    } catch (e) {
      chatBloc = getIt<ChatBloc>();
    }

    final group = _groupBloc.state.groups
        .where((g) => g.roomId == roomId)
        .firstOrNull;
    final conversation = ConversationEntity(
      id: roomId,
      name: group?.name ?? '',
      avatarUrl: group?.avatarUrl,
      memberCount: group?.memberCount ?? 0,
      type: ConversationType.group,
    );

    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (ctx) => BlocProvider.value(
          value: chatBloc!,
          child: ChatPage(conversation: conversation),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: S.of(context)?.commonGroupChat ?? 'Group Chat',
        actions: [
          IconButton(
            icon: Icon(Icons.add, color: AppColors.primaryOf(context)),
            tooltip: S.of(context)?.commonCreateGroup ?? 'Create Group',
            onPressed: _navigateToCreateGroup,
          ),
        ],
      ),
      body: BlocConsumer<GroupBloc, GroupState>(
        bloc: _groupBloc,
        listener: (context, state) {
          if (state.status == GroupStatus.error) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(state.errorMessage!)));
          } else if (state.status == GroupStatus.success) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(state.successMessage!)));
          }
        },
        builder: (context, state) {
          // Actions on one group report through the same state; keep the list
          // on screen while they run or fail.
          if (state.groups.isNotEmpty || state.invites.isNotEmpty) {
            return _buildGroupList(state);
          }
          if (state.isLoading) return const PeopleListSkeleton();
          if (state.status == GroupStatus.error) {
            return N42EmptyState.error(
              title: S.of(context)!.commonLoadFailed,
              description: S.of(context)!.ui3CheckNetworkRetry,
              buttonText: S.of(context)!.commonRetry,
              onButtonPressed: () => _groupBloc.add(const LoadGroups()),
            );
          }
          return N42EmptyState(
            icon: Icons.group_outlined,
            title: S.of(context)?.commonNoGroups ?? 'No groups',
            buttonText: S.of(context)?.commonCreateGroup ?? 'Create Group',
            onButtonPressed: _navigateToCreateGroup,
          );
        },
      ),
    );
  }

  Widget _buildGroupList(GroupState state) {
    return RefreshIndicator(
      onRefresh: () async {
        _groupBloc.add(const RefreshGroups());
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (state.invites.isNotEmpty)
            ..._groupSection(
              S.of(context)?.commonGroupInvites ?? 'Group Invites',
              state.invites,
              _buildInviteTile,
            ),
          if (state.groups.isNotEmpty)
            ..._groupSection(
              S.of(context)?.commonMyGroups(state.groups.length) ??
                  'My Groups (${state.groups.length})',
              state.groups,
              _buildGroupTile,
            ),
          const SliverToBoxAdapter(
            child: SizedBox(height: AppDimensions.spacingXL),
          ),
        ],
      ),
    );
  }

  List<Widget> _groupSection(
    String title,
    List<GroupEntity> groups,
    Widget Function(GroupEntity) tile,
  ) => [
    SliverToBoxAdapter(child: _ListHeading(title)),
    SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.spacing),
      sliver: SliverList.builder(
        itemCount: groups.length,
        itemBuilder: (context, index) => LazyCardRow(
          isFirst: index == 0,
          isLast: index == groups.length - 1,
          child: tile(groups[index]),
        ),
      ),
    ),
  ];

  Widget _buildGroupTile(GroupEntity group) {
    return Material(
      color: context.surfaceColor,
      child: ListTile(
        leading: N42Avatar(
          imageUrl: group.avatarUrl,
          name: group.name,
          size: 48,
        ),
        title: Text(
          group.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 16,
            height: 1.3,
            fontWeight: FontWeight.w500,
            color: context.textPrimary,
          ),
        ),
        subtitle: Text(
          S.of(context)?.commonMemberCount(group.memberCount) ??
              '${group.memberCount} members',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            height: 1.3,
            color: context.textSecondary,
          ),
        ),
        trailing: group.isEncrypted
            ? Icon(Icons.lock, size: 16, color: context.textSecondary)
            : null,
        onTap: () => _navigateToChat(group.roomId),
        onLongPress: () => _showGroupOptions(group),
      ),
    );
  }

  Widget _buildInviteTile(GroupEntity group) {
    return Material(
      color: context.surfaceColor,
      child: ListTile(
        leading: N42Avatar(
          imageUrl: group.avatarUrl,
          name: group.name,
          size: 48,
        ),
        title: Text(
          group.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 16,
            height: 1.3,
            fontWeight: FontWeight.w500,
            color: context.textPrimary,
          ),
        ),
        subtitle: Text(
          S.of(context)?.commonInvitedToJoinGroup ?? 'Invited to join group',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            height: 1.3,
            color: AppColors.primaryOnTintOf(context),
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextButton(
              onPressed: () {
                _groupBloc.add(RejectGroupInvite(group.roomId));
              },
              child: Text(S.of(context)?.commonReject ?? 'Reject'),
            ),
            TextButton(
              onPressed: () {
                _groupBloc.add(AcceptGroupInvite(group.roomId));
              },
              child: Text(S.of(context)?.commonAccept ?? 'Accept'),
            ),
          ],
        ),
      ),
    );
  }

  void _showGroupOptions(GroupEntity group) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.surfaceColor,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.chat_bubble_outline),
              title: Text(S.of(context)?.commonSendMessage ?? 'Send Message'),
              onTap: () {
                Navigator.pop(ctx);
                _navigateToChat(group.roomId);
              },
            ),
            if (group.isOwner)
              ListTile(
                leading: const Icon(
                  Icons.delete_outline,
                  color: AppColors.error,
                ),
                title: Text(
                  S.of(context)?.commonDissolveGroup ?? 'Dissolve Group',
                  style: TextStyle(color: AppColors.errorTextOf(context)),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _confirmDeleteGroup(group);
                },
              )
            else
              ListTile(
                leading: const Icon(Icons.exit_to_app, color: AppColors.error),
                title: Text(
                  S.of(context)?.commonLeaveGroup ?? 'Leave Group',
                  style: TextStyle(color: AppColors.errorTextOf(context)),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _confirmLeaveGroup(group);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _confirmLeaveGroup(GroupEntity group) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.of(context)?.commonLeaveGroup ?? 'Leave Group'),
        content: Text(
          S.of(context)?.commonConfirmLeaveGroup(group.name) ??
              'Are you sure you want to leave "${group.name}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _groupBloc.add(LeaveGroup(group.roomId));
            },
            child: Text(
              S.of(context)?.commonLeave ?? 'Leave',
              style: TextStyle(color: AppColors.errorTextOf(context)),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteGroup(GroupEntity group) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.of(context)?.commonDissolveGroup ?? 'Dissolve Group'),
        content: Text(
          S.of(context)?.commonConfirmDissolveGroup(group.name) ??
              'Are you sure you want to dissolve "${group.name}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _groupBloc.add(DeleteGroup(group.roomId));
            },
            child: Text(
              S.of(context)?.commonDissolve ?? 'Dissolve',
              style: TextStyle(color: AppColors.errorTextOf(context)),
            ),
          ),
        ],
      ),
    );
  }
}

/// 推荐联系人选择弹窗
class _RecommendContactSheet extends StatefulWidget {
  final String excludeUserId;
  final bool isDark;

  const _RecommendContactSheet({
    required this.excludeUserId,
    required this.isDark,
  });

  @override
  State<_RecommendContactSheet> createState() => _RecommendContactSheetState();
}

class _RecommendContactSheetState extends State<_RecommendContactSheet> {
  String _searchQuery = '';
  List<ContactEntity> _contacts = [];
  bool _isLoading = true;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _loadContacts();
  }

  Future<void> _loadContacts() async {
    try {
      final contactRepository = getIt<IContactRepository>();
      final contacts = await contactRepository.getContacts();
      if (mounted) {
        setState(() {
          _loadFailed = false;
          _contacts = contacts
              .where((c) => c.userId != widget.excludeUserId)
              .toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      debugLog('Failed to load contacts: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadFailed = true;
        });
      }
    }
  }

  List<ContactEntity> get _filteredContacts {
    if (_searchQuery.isEmpty) return _contacts;
    return _contacts
        .where(
          (c) =>
              c.effectiveDisplayName.toLowerCase().contains(
                _searchQuery.toLowerCase(),
              ) ||
              c.userId.toLowerCase().contains(_searchQuery.toLowerCase()),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final contacts = _filteredContacts;
    return Container(
      height: MediaQuery.sizeOf(context).height * 0.75,
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        children: [
          // 顶部标题栏
          Container(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    S.of(context)?.contactSelectFriendToRecommend ??
                        'Select friend to recommend',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                      color: context.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(
                    AppIcons.close,
                    size: 22,
                    color: context.textPrimary,
                  ),
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          // 搜索框
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              cursorColor: AppColors.primaryOf(context),
              decoration: InputDecoration(
                hintText:
                    S.of(context)?.commonSearchContacts ?? 'Search contacts',
                prefixIcon: const Icon(AppIcons.search),
                filled: true,
                fillColor: AppColors.inputBgOf(widget.isDark),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),
          ),
          // 联系人列表
          Expanded(
            child: _isLoading
                ? const PeopleListSkeleton()
                : _loadFailed
                ? N42EmptyState.error(
                    title: S.of(context)!.commonLoadFailed,
                    description: S.of(context)!.ui3CheckNetworkRetry,
                    buttonText: S.of(context)!.commonRetry,
                    onButtonPressed: () {
                      setState(() => _isLoading = true);
                      _loadContacts();
                    },
                  )
                : contacts.isEmpty
                ? Center(
                    child: Text(
                      S.of(context)?.contactNoContactsFound ??
                          'No contacts found',
                      style: TextStyle(color: context.textSecondary),
                    ),
                  )
                : ListView.builder(
                    itemCount: contacts.length,
                    itemBuilder: (context, index) {
                      final contact = contacts[index];
                      return ListTile(
                        leading: N42Avatar(
                          imageUrl: contact.avatarUrl,
                          name: contact.effectiveDisplayName,
                          size: 44,
                        ),
                        title: Text(
                          contact.effectiveDisplayName,
                          style: TextStyle(color: context.textPrimary),
                        ),
                        subtitle: Text(
                          contact.userId,
                          style: TextStyle(
                            fontSize: 12,
                            color: context.textSupporting,
                          ),
                        ),
                        onTap: () => Navigator.pop(context, contact),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
