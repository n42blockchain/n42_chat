import 'package:flutter/material.dart';
import 'package:matrix/matrix.dart' as matrix;

import '../../../core/di/injection.dart';
import '../../../domain/repositories/group_repository.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../../n42_chat.dart';
import '../../widgets/common/common_widgets.dart';
import 'directory_list.dart';

enum ChannelCategory { all, tech, defi, nft, social }

class _PublicChannel {
  final String roomId;
  final String name;
  final String description;
  final String? avatarUrl;
  final int subscriberCount;
  final ChannelCategory category;

  const _PublicChannel({
    required this.roomId,
    required this.name,
    required this.description,
    this.avatarUrl,
    required this.subscriberCount,
    required this.category,
  });
}

/// Live Matrix room-directory browser. It intentionally contains no hardcoded
/// rooms: every visible channel can be joined and opened.
class ChannelDiscoverPage extends StatefulWidget {
  const ChannelDiscoverPage({super.key});

  @override
  State<ChannelDiscoverPage> createState() => _ChannelDiscoverPageState();
}

class _ChannelDiscoverPageState extends State<ChannelDiscoverPage> {
  ChannelCategory _selectedCategory = ChannelCategory.all;
  final _searchController = TextEditingController();
  List<_PublicChannel> _channels = const [];
  final Set<String> _joining = <String>{};
  bool _loading = true;
  bool _failed = false;
  // Drops the answer of a search that a newer one has replaced.
  int _request = 0;
  // Resolved in build: _loadChannels runs from initState, where S.of is not allowed.
  bool _signInRequired = false;

  @override
  void initState() {
    super.initState();
    _loadChannels();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<_PublicChannel> get _filteredChannels =>
      _selectedCategory == ChannelCategory.all
      ? _channels
      : _channels
            .where((channel) => channel.category == _selectedCategory)
            .toList();

  Future<void> _loadChannels() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _failed = false;
      _signInRequired = false;
    });
    final client = MatrixClientManager.instance.client;
    if (client == null || !client.isLogged()) {
      setState(() {
        _loading = false;
        _signInRequired = true;
      });
      return;
    }

    try {
      final query = _searchController.text.trim();
      final response = await client.queryPublicRooms(
        limit: 50,
        filter: query.isEmpty
            ? null
            : matrix.PublicRoomQueryFilter(genericSearchTerm: query),
      );
      final channels =
          response.chunk
              .where(
                (room) =>
                    room.roomType != 'm.space' &&
                    !(room.topic ?? '').startsWith('n42.live.directory:'),
              )
              .map(_mapChannel)
              .toList()
            ..sort((a, b) => b.subscriberCount.compareTo(a.subscriberCount));
      if (!mounted || request != _request) return;
      setState(() {
        _channels = channels;
        _loading = false;
      });
    } catch (error) {
      debugPrint('ChannelDiscoverPage: directory query failed: $error');
      if (!mounted || request != _request) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  _PublicChannel _mapChannel(matrix.PublishedRoomsChunk room) {
    final name = room.name?.trim().isNotEmpty == true
        ? room.name!
        : room.roomId;
    final topic = room.topic?.trim() ?? '';
    return _PublicChannel(
      roomId: room.roomId,
      name: name,
      description: topic,
      avatarUrl: room.avatarUrl?.toString(),
      subscriberCount: room.numJoinedMembers,
      category: _inferCategory('$name $topic'),
    );
  }

  ChannelCategory _inferCategory(String value) {
    final text = value.toLowerCase();
    if (text.contains('nft') || text.contains('collectible')) {
      return ChannelCategory.nft;
    }
    if (text.contains('defi') ||
        text.contains('yield') ||
        text.contains('token')) {
      return ChannelCategory.defi;
    }
    if (text.contains('tech') ||
        text.contains('develop') ||
        text.contains('security')) {
      return ChannelCategory.tech;
    }
    return ChannelCategory.social;
  }

  Future<void> _joinChannel(_PublicChannel channel) async {
    if (_joining.contains(channel.roomId)) return;
    setState(() => _joining.add(channel.roomId));
    final l10n = S.of(context);
    try {
      final client = MatrixClientManager.instance.client;
      if (client == null || !client.isLogged()) {
        throw Exception(
          l10n?.ui3SignInToDiscoverChannels ??
              'Sign in to discover public channels',
        );
      }
      await getIt<IGroupRepository>().joinGroup(channel.roomId);
      if (!mounted) return;
      await N42Chat.openConversation(channel.roomId, context: context);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            S.of(context)?.ui3UnableToJoinChannel(channel.name, '$error') ??
                'Unable to join ${channel.name}: $error',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _joining.remove(channel.roomId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: l10n?.channelDiscoverTitle ?? 'Discover Channels',
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spacing,
              vertical: AppDimensions.spacingS,
            ),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _loadChannels(),
              decoration: InputDecoration(
                hintText: l10n?.channelDiscoverSearch ?? 'Search channels...',
                hintStyle: TextStyle(color: context.textSecondary),
                prefixIcon: const Icon(AppIcons.search, size: 20),
                suffixIcon: IconButton(
                  tooltip: l10n?.commonSearch ?? 'Search',
                  onPressed: _loadChannels,
                  icon: const Icon(Icons.arrow_forward),
                ),
                filled: true,
                fillColor: context.surfaceColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          _buildCategoryTabs(context),
          Expanded(child: _buildChannelList(context, l10n)),
        ],
      ),
    );
  }

  Widget _buildCategoryTabs(BuildContext context) {
    final l10n = S.of(context);
    final labels = {
      ChannelCategory.all: l10n?.commonAll ?? 'All',
      ChannelCategory.tech: l10n?.ui3CategoryTech ?? 'Tech',
      ChannelCategory.defi: 'DeFi',
      ChannelCategory.nft: 'NFT',
      ChannelCategory.social: l10n?.ui3CategorySocial ?? 'Social',
    };
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppDimensions.spacing),
        children: labels.entries.map((entry) {
          final selected = _selectedCategory == entry.key;
          return Padding(
            padding: const EdgeInsets.only(right: AppDimensions.spacingS),
            child: ChatFilterChip(
              label: entry.value,
              selected: selected,
              onSelected: (_) => setState(() => _selectedCategory = entry.key),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildChannelList(BuildContext context, S? l10n) {
    if (_loading && _channels.isEmpty) return const DirectorySkeleton();
    if (_signInRequired) {
      return N42EmptyState(
        icon: Icons.lock_outline,
        iconSize: 56,
        title:
            l10n?.ui3SignInToDiscoverChannels ??
            'Sign in to discover public channels',
        buttonText: l10n?.commonRetry ?? 'Retry',
        onButtonPressed: _loadChannels,
      );
    }
    if (_failed) {
      return N42EmptyState.error(
        title: l10n?.commonLoadFailed ?? 'Failed to load',
        description:
            l10n?.ui3CheckNetworkRetry ?? 'Check your network and try again',
        buttonText: l10n?.commonRetry ?? 'Retry',
        onButtonPressed: _loadChannels,
      );
    }
    final channels = _filteredChannels;
    if (channels.isEmpty) {
      return N42EmptyState(
        icon: Icons.campaign_outlined,
        iconSize: 56,
        title: l10n?.ui3NoPublicChannels ?? 'No public channels found',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadChannels,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: AppDimensions.spacingS),
        itemCount: channels.length,
        itemBuilder: (context, index) => DirectoryRow(
          index: index,
          count: channels.length,
          child: _buildChannel(context, l10n, channels[index]),
        ),
      ),
    );
  }

  Widget _buildChannel(BuildContext context, S? l10n, _PublicChannel channel) {
    final joining = _joining.contains(channel.roomId);
    final secondary = AppTextStyles.bodySmall.copyWith(
      color: context.textSecondary,
    );
    return Row(
      children: [
        N42Avatar(
          name: channel.name,
          imageUrl: channel.avatarUrl,
          size: 48,
          borderRadius: AppDimensions.radiusL,
        ),
        const SizedBox(width: AppDimensions.spacingM),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                channel.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.headlineSmall.copyWith(
                  color: context.textPrimary,
                ),
              ),
              if (channel.description.isNotEmpty)
                Text(
                  channel.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: secondary,
                ),
              Text(
                '${_formatCount(channel.subscriberCount)} '
                '${l10n?.channelSubscribers ?? 'subscribers'}',
                style: secondary,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppDimensions.spacingS),
        TextButton(
          onPressed: joining ? null : () => _joinChannel(channel),
          style: TextButton.styleFrom(
            backgroundColor: AppColors.primaryOf(context)
                .withValues(alpha: 0.1),
            foregroundColor: AppColors.primaryOnTintOf(context),
            tapTargetSize: MaterialTapTargetSize.padded,
            shape: const StadiumBorder(),
          ),
          child: joining
              ? const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(l10n?.channelJoin ?? 'Join'),
        ),
      ],
    );
  }

  String _formatCount(int count) => count >= 1000
      ? '${(count / 1000).toStringAsFixed(1)}K'
      : count.toString();
}
