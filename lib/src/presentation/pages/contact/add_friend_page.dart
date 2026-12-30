import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matrix/matrix.dart' show MatrixException;

import '../../blocs/contact/contact_bloc.dart';
import '../../blocs/contact/contact_event.dart';
import 'contact_detail_page.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../../integration/wallet_bridge.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/detail_group.dart';
import '../../widgets/common/me_style_widgets.dart';
import 'phone_contacts_page.dart';
import '../../../core/theme/app_dimensions.dart';

// ─── Input type detection ─────────────────────────────────────────────────────

enum _InputType {
  matrixId, // @user:server.com
  walletAddress, // 0x...
  ensName, // xxx.eth / xxx.lens / xxx.cb.id
  username, // anything else
}

final _walletAddressRegExp = RegExp(r'^0x[0-9a-fA-F]{40}$');

_InputType _detectInputType(String input) {
  final q = input.trim();
  if (q.startsWith('@') && q.contains(':')) return _InputType.matrixId;
  if (_walletAddressRegExp.hasMatch(q)) {
    return _InputType.walletAddress;
  }
  // ENS: requires at least 1 label char before the TLD dot (e.g. "a.eth")
  if ((q.endsWith('.eth') && q.length > 4) ||
      (q.endsWith('.lens') && q.length > 5) ||
      (q.endsWith('.cb.id') && q.length > 6) ||
      (q.endsWith('.bnb') && q.length > 4) ||
      (q.endsWith('.bit') && q.length > 4)) {
    return _InputType.ensName;
  }
  return _InputType.username;
}

// ─── Resolved Web3 identity ───────────────────────────────────────────────────

class _Web3Identity {
  final String address;
  final String? ensName;
  final String? avatarUrl;
  final String? matrixUserId;
  final String? displayName;
  final bool isNftAvatar;

  const _Web3Identity({
    required this.address,
    this.ensName,
    this.avatarUrl,
    this.matrixUserId,
    this.displayName,
    this.isNftAvatar = false,
  });

  bool get isN42User => matrixUserId != null;
}

// ─── Page ─────────────────────────────────────────────────────────────────────

/// 添加好友页面
///
/// Supports three input types:
/// - Matrix ID  (@user:server) — existing search
/// - Wallet address (0x...) — resolves via IWalletBridge
/// - ENS name (xxx.eth) — resolves via IWalletBridge.resolveEnsName
class AddFriendPage extends StatefulWidget {
  /// Search text to fill in and look up right away.
  final String? initialQuery;

  const AddFriendPage({super.key, this.initialQuery});

  @override
  State<AddFriendPage> createState() => _AddFriendPageState();
}

class _AddFriendPageState extends State<AddFriendPage> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  bool _isSearching = false;
  bool _isLoading = false;
  bool _searchFailed = false;
  int _searchVersion = 0;
  List<Map<String, dynamic>> _searchResults = [];
  String? _errorMessage;

  // Web3 identity resolved from wallet address / ENS
  _Web3Identity? _web3Identity;

  @override
  void initState() {
    super.initState();
    final query = widget.initialQuery;
    if (query == null) {
      _focusNode.requestFocus();
    } else {
      _searchController.text = query;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _searchUser();
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  // ─── Search ────────────────────────────────────────────────────────────

  Future<void> _searchUser() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    // Submitting again starts over; answers to older searches are dropped.
    final version = ++_searchVersion;
    setState(() {
      _isLoading = true;
      _searchFailed = false;
      _errorMessage = null;
      _searchResults = [];
      _web3Identity = null;
    });

    final type = _detectInputType(query);

    switch (type) {
      case _InputType.walletAddress:
        await _resolveByWallet(query, version);
      case _InputType.ensName:
        await _resolveByEns(query, version);
      case _InputType.matrixId:
      case _InputType.username:
        await _searchByMatrixId(query, version);
    }
  }

  bool _isCurrent(int version) => mounted && version == _searchVersion;

  // ─── Web3 resolution: wallet address ─────────────────────────────────

  Future<void> _resolveByWallet(String address, int version) async {
    try {
      final walletBridge = getIt<IWalletBridge>();

      // Parallel: ENS reverse lookup + N42 user lookup
      final results = await Future.wait([
        walletBridge.lookupEnsName(address).catchError((_) => null),
        walletBridge.getUserInfoByAddress(address).catchError((_) => null),
      ]);

      final ensName = results[0] as String?;
      final userInfo = results[1] as WalletUserInfo?;

      // Fetch ENS avatar if ENS name resolved
      String? avatarUrl;
      if (ensName != null) {
        avatarUrl = await walletBridge
            .getEnsAvatar(ensName)
            .catchError((_) => null);
      }

      if (_isCurrent(version)) {
        setState(() {
          _isLoading = false;
          _isSearching = true;
          _web3Identity = _Web3Identity(
            address: address,
            ensName: ensName,
            avatarUrl: avatarUrl,
            matrixUserId: userInfo?.matrixUserId,
            displayName: userInfo?.displayName ?? ensName,
          );
        });
      }
    } catch (e) {
      if (_isCurrent(version)) {
        setState(() {
          _isLoading = false;
          _searchFailed = true;
          _errorMessage =
              S.of(context)?.web3ResolveFailed ??
              'Failed to resolve wallet identity';
        });
      }
    }
  }

  // ─── Web3 resolution: ENS name ────────────────────────────────────────

  Future<void> _resolveByEns(String ensName, int version) async {
    try {
      final walletBridge = getIt<IWalletBridge>();

      final address = await walletBridge.resolveEnsName(ensName);
      if (address == null) {
        if (_isCurrent(version)) {
          setState(() {
            _isLoading = false;
            _isSearching = true;
            _errorMessage =
                S.of(context)?.web3EnsNotFound(ensName) ??
                'ENS name "$ensName" not found';
          });
        }
        return;
      }

      // Parallel: ENS avatar + N42 user lookup
      final results = await Future.wait([
        walletBridge.getEnsAvatar(ensName).catchError((_) => null),
        walletBridge.getUserInfoByAddress(address).catchError((_) => null),
      ]);

      final avatarUrl = results[0] as String?;
      final userInfo = results[1] as WalletUserInfo?;

      if (_isCurrent(version)) {
        setState(() {
          _isLoading = false;
          _isSearching = true;
          _web3Identity = _Web3Identity(
            address: address,
            ensName: ensName,
            avatarUrl: avatarUrl,
            matrixUserId: userInfo?.matrixUserId,
            displayName: userInfo?.displayName ?? ensName,
            isNftAvatar: false, // ENS avatar may or may not be NFT
          );
        });
      }
    } catch (e) {
      if (_isCurrent(version)) {
        setState(() {
          _isLoading = false;
          _searchFailed = true;
          _errorMessage =
              S.of(context)?.web3ResolveFailed ?? 'Failed to resolve ENS';
        });
      }
    }
  }

  // ─── Matrix user search (existing) ───────────────────────────────────

  Future<void> _searchByMatrixId(String query, int version) async {
    try {
      final clientManager = getIt<MatrixClientManager>();
      final client = clientManager.client;

      if (client == null) {
        setState(() {
          _searchFailed = true;
          _errorMessage =
              S.of(context)?.commonChatServiceNotConnected ??
              'Chat service not connected';
          _isLoading = false;
        });
        return;
      }

      final List<Map<String, dynamic>> results = [];
      // Only an answer from the server may be reported as "not found".
      Object? failure;

      // Direct Matrix ID
      if (query.startsWith('@') && query.contains(':')) {
        try {
          final profile = await client.getProfileFromUserId(query);
          final localpart = query.split(':').first.replaceFirst('@', '');
          results.add({
            'userId': query,
            'displayName': profile.displayName ?? localpart,
            'avatarUrl': profile.avatarUrl?.toString(),
          });
        } on MatrixException catch (_) {
        } catch (e) {
          failure = e;
        }
      } else {
        // Build full Matrix ID
        final homeserver = client.homeserver?.host ?? '';
        var fullUserId = query.startsWith('@') ? query : '@$query';
        if (!fullUserId.contains(':') && homeserver.isNotEmpty) {
          fullUserId = '$fullUserId:$homeserver';
        }

        if (fullUserId.contains(':')) {
          try {
            final profile = await client.getProfileFromUserId(fullUserId);
            final localpart = fullUserId.split(':').first.replaceFirst('@', '');
            results.add({
              'userId': fullUserId,
              'displayName': profile.displayName ?? localpart,
              'avatarUrl': profile.avatarUrl?.toString(),
            });
          } on MatrixException catch (_) {
          } catch (e) {
            failure = e;
          }
        }

        // Directory search
        try {
          final response = await client.searchUserDirectory(query, limit: 20);
          for (final user in response.results) {
            if (!results.any((r) => r['userId'] == user.userId)) {
              final localpart = user.userId
                  .split(':')
                  .first
                  .replaceFirst('@', '');
              results.add({
                'userId': user.userId,
                'displayName': user.displayName ?? localpart,
                'avatarUrl': user.avatarUrl?.toString(),
              });
            }
          }
        } on MatrixException catch (_) {
        } catch (e) {
          failure = e;
        }
      }

      if (results.isEmpty && failure != null) throw failure;
      if (!_isCurrent(version)) return;
      setState(() {
        _searchResults = results;
        _isLoading = false;
        _isSearching = true;
        if (results.isEmpty) {
          _errorMessage =
              S.of(context)?.contactUserNotFoundHint(query) ??
              'User "$query" not found';
        }
      });
    } catch (e) {
      if (!_isCurrent(version)) return;
      setState(() {
        _searchFailed = true;
        _errorMessage =
            S.of(context)?.ui3CheckNetworkRetry ??
            'Check your network and try again';
        _isLoading = false;
      });
    }
  }

  // ─── Identity preview ──────────────────────────────────────────────────────

  Future<void> _openUserProfile(String userId) async {
    // Preview identity and relationship before sending a request or opening chat.
    if (_isLoading) return;
    final result = _searchResults
        .where((item) => item['userId'] == userId)
        .firstOrNull;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) {
          final page = ContactDetailPage(
            userId: userId,
            displayName:
                result?['displayName'] as String? ??
                _web3Identity?.displayName ??
                userId,
            avatarUrl:
                result?['avatarUrl'] as String? ?? _web3Identity?.avatarUrl,
          );
          final bloc = context.read<ContactBloc?>();
          if (bloc != null) return BlocProvider.value(value: bloc, child: page);
          if (getIt.isRegistered<ContactBloc>()) {
            return BlocProvider(
              create: (_) => getIt<ContactBloc>()..add(const LoadContacts()),
              child: page,
            );
          }
          return page;
        },
      ),
    );
  }

  Future<void> _openPhoneContacts() async {
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const PhoneContactsPage()),
    );
    if (result != null && mounted) Navigator.of(context).pop(result);
  }

  // ─── Build ────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: S.of(context)?.commonAddFriend ?? 'Add Friend',
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          _buildSearchField(),
          Expanded(child: _buildContent(isDark)),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    final l10n = S.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.spacing,
        AppDimensions.spacingS,
        AppDimensions.spacing,
        AppDimensions.spacingM,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: N42SearchBar(
                  controller: _searchController,
                  focusNode: _focusNode,
                  hintText:
                      l10n?.web3SearchPlaceholder ??
                      'Search by ID, wallet, or ENS...',
                  showCancelButton: false,
                  onSubmitted: (_) => _searchUser(),
                ),
              ),
              const SizedBox(width: AppDimensions.spacingS),
              FilledButton(
                onPressed: _isLoading ? null : _searchUser,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryFillOf(context),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(72, AppDimensions.buttonHeight),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                  ),
                ),
                child: Text(l10n?.commonSearch ?? 'Search'),
              ),
            ],
          ),
          ValueListenableBuilder(
            valueListenable: _searchController,
            builder: (context, input, _) => input.text.trim().isEmpty
                ? const SizedBox.shrink()
                : _InputTypeHint(query: input.text),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(bool isDark) {
    final l10n = S.of(context);
    if (_isLoading) return const PeopleListSkeleton(rows: 3);

    if (_searchFailed) {
      return N42EmptyState.error(
        title: l10n?.commonLoadFailed,
        description: _errorMessage,
        buttonText: l10n?.commonRetry,
        onButtonPressed: _searchUser,
      );
    }

    if (_errorMessage case final message?) {
      return N42EmptyState(
        icon: Icons.search_off,
        title: l10n?.contactNotFound ?? 'Contact not found',
        description: message,
      );
    }

    if (!_isSearching)
      return _SearchMethods(onPhoneContacts: _openPhoneContacts);

    // Web3 identity card result
    if (_web3Identity != null) {
      return SingleChildScrollView(
        child: Web3IdentityCard(
          walletAddress: _web3Identity!.address,
          ensName: _web3Identity!.ensName,
          avatarUrl: _web3Identity!.avatarUrl,
          displayName: _web3Identity!.displayName,
          isN42User: _web3Identity!.isN42User,
          isEnsVerified: _web3Identity!.ensName != null,
          isNftAvatar: _web3Identity!.isNftAvatar,
          isDark: isDark,
          onMessage: () {
            if (_web3Identity!.matrixUserId != null) {
              _openUserProfile(_web3Identity!.matrixUserId!);
            } else {
              // No N42 account: show info dialog
              _showWalletOnlyDialog();
            }
          },
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: AppDimensions.spacingXL),
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        final user = _searchResults[index];
        return _buildUserTile(user);
      },
    );
  }

  Widget _buildUserTile(Map<String, dynamic> user) {
    final displayName = user['displayName'] as String? ?? '';
    final userId = user['userId'] as String;
    final avatarUrl = user['avatarUrl'] as String?;

    return ListTile(
      tileColor: context.surfaceColor,
      onTap: () => _openUserProfile(userId),
      leading: N42Avatar(
        imageUrl: avatarUrl,
        name: displayName.isNotEmpty ? displayName : userId,
        size: 48,
      ),
      title: Text(
        displayName.isNotEmpty
            ? displayName
            : userId.split(':').first.replaceFirst('@', ''),
        style: AppTextStyles.listTitle.copyWith(color: context.textPrimary),
      ),
      subtitle: Text(
        userId,
        style: AppTextStyles.listSubtitle.copyWith(
          color: context.textSupporting,
        ),
      ),
      trailing: OutlinedButton(
        onPressed: () => _openUserProfile(userId),
        style: OutlinedButton.styleFrom(
          foregroundColor: context.textPrimary,
          side: BorderSide(color: context.dividerColor),
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spacing,
          ),
        ),
        child: Text(S.of(context)?.addressViewProfile ?? 'Profile'),
      ),
    );
  }

  void _showWalletOnlyDialog() {
    final l10n = S.of(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n?.web3NoN42AccountTitle ?? 'No N42 Account'),
        content: Text(
          l10n?.web3NoN42AccountDesc ?? 'This wallet address has no N42 account yet. You can share your N42 invite link with them to get started.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n?.commonClose ?? 'Close'),
          ),
        ],
      ),
    );
  }
}

// ─── Input type hint ─────────────────────────────────────────────────────────

class _InputTypeHint extends StatelessWidget {
  final String query;

  const _InputTypeHint({required this.query});

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    final (icon, label) = switch (_detectInputType(query)) {
      _InputType.walletAddress => (
        Icons.account_balance_wallet_outlined,
        l10n?.web3WalletAddress ?? 'Wallet Address',
      ),
      _InputType.ensName => (
        Icons.verified_outlined,
        l10n?.ui3EnsOrDomain ?? 'ENS / Domain',
      ),
      _InputType.matrixId => (Icons.person_outline, 'Matrix ID'),
      _InputType.username => (
        Icons.alternate_email,
        l10n?.authUsername ?? 'Username',
      ),
    };

    return Padding(
      padding: const EdgeInsets.only(top: AppDimensions.spacingS),
      child: Row(
        children: [
          Icon(icon, size: 16, color: context.textSupporting),
          const SizedBox(width: AppDimensions.spacingXS),
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: context.textSupporting,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Before the first search ─────────────────────────────────────────────────

class _SearchMethods extends StatelessWidget {
  final VoidCallback onPhoneContacts;

  const _SearchMethods({required this.onPhoneContacts});

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    return ListView(
      padding: mePagePadding,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        DetailGroup(
          children: [
            DetailRow(
              icon: Icons.contacts_outlined,
              title: l10n?.ui3FromContacts ?? 'From Contacts',
              subtitle:
                  l10n?.ui3FindFriendsFromContacts ??
                  'Find friends from your phone contacts',
              onTap: onPhoneContacts,
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.spacing),
        meSectionTitle(
          context,
          l10n?.contactSearchUserToChat ?? 'Search user to start chatting',
        ),
        DetailGroup(
          children: [
            const DetailRow(
              icon: Icons.person_outline,
              title: 'Matrix ID',
              subtitle: '@user:server.com',
              onTap: null,
            ),
            DetailRow(
              icon: Icons.account_balance_wallet_outlined,
              title: l10n?.web3WalletAddress ?? 'Wallet Address',
              subtitle: '0x71C7...6b6e',
              onTap: null,
            ),
            DetailRow(
              icon: Icons.verified_outlined,
              title: l10n?.ui3EnsOrDomain ?? 'ENS / Domain',
              subtitle: 'vitalik.eth • alice.lens',
              onTap: null,
            ),
          ],
        ),
      ],
    );
  }
}
