import '../../core/services/chat_quality.dart';

import 'package:matrix/matrix.dart' as matrix;

import '../datasources/local/chat_history_clear_store.dart';

import '../../domain/entities/contact_entity.dart';
import '../../domain/entities/conversation_entity.dart';
import '../../domain/entities/message_entity.dart';
import '../../domain/entities/search_result_entity.dart';
import '../../domain/repositories/search_repository.dart';
import '../../core/services/archive_search_service.dart';
import '../../core/services/chat_lock_service.dart';
import '../../core/services/ens_cache_service.dart';
import '../../core/services/username_service.dart';
import '../datasources/local/preferences_datasource.dart';
import '../datasources/matrix/matrix_search_datasource.dart';
import '../datasources/matrix/matrix_client_manager.dart';
import '../../core/utils/debug_log.dart';
import '../../core/utils/matrix_utils.dart';

/// 搜索仓库实现
class SearchRepositoryImpl implements ISearchRepository {
  final MatrixSearchDataSource _searchDataSource;
  final MatrixClientManager _clientManager;
  final EnsCacheService? _ensCacheService;
  final UsernameService? _usernameService;
  final ArchiveSearchService? _archiveSearch;
  final PreferencesDataSource? _preferences;
  final ChatLockService _chatLockService;
  final ChatHistoryClearStore? _historyClearStore;

  SearchRepositoryImpl(
    this._searchDataSource,
    this._clientManager, {
    EnsCacheService? ensCacheService,
    UsernameService? usernameService,
    ArchiveSearchService? archiveSearch,
    PreferencesDataSource? preferences,
    ChatLockService? chatLockService,
    ChatHistoryClearStore? historyClearStore,
  }) : _ensCacheService = ensCacheService,
       _usernameService = usernameService,
       _archiveSearch = archiveSearch,
       _preferences = preferences,
       _historyClearStore = historyClearStore,
       _chatLockService = chatLockService ?? ChatLockService();

  ({String? owner, bool Function() isCurrent}) _historyOrigin() {
    final client = _clientManager.client;
    final owner = client?.userID;
    final token = client?.accessToken;
    final device = client?.deviceID;
    final homeserver = client?.homeserver;
    return (
      owner: owner,
      isCurrent: () =>
          identical(_clientManager.client, client) &&
          client?.userID == owner &&
          client?.accessToken == token &&
          client?.deviceID == device &&
          client?.homeserver == homeserver,
    );
  }

  Future<List<T>> _visibleHistory<T>(
    List<T> items,
    ({String? owner, bool Function() isCurrent}) origin, {
    required String? Function(T) roomOf,
    required DateTime? Function(T) timeOf,
  }) async {
    if (!origin.isCurrent()) return [];
    final store = _historyClearStore;
    if (store == null) return items;
    final owner = origin.owner;
    if (owner == null || owner.isEmpty || !origin.isCurrent()) return [];
    try {
      final boundaries = <String, DateTime?>{};
      for (final room in items.map(roomOf).whereType<String>().toSet()) {
        boundaries[room] = await store.read(
          ownerUserId: owner,
          roomId: room,
          isCurrent: origin.isCurrent,
        );
      }
      if (!origin.isCurrent()) return [];
      return items.where((item) {
        final room = roomOf(item);
        if (room == null || !boundaries.containsKey(room)) return false;
        final boundary = boundaries[room];
        final timestamp = timeOf(item);
        return boundary == null ||
            (timestamp != null && timestamp.isAfter(boundary));
      }).toList();
    } catch (error) {
      debugLog('SearchRepository: history visibility unavailable: $error');
      return [];
    }
  }

  /// Returns hidden and locked room IDs for global-search filtering.
  ///
  /// `null` means the privacy state could not be loaded. Global search must
  /// then fail closed instead of exposing a protected room. Search within an
  /// explicitly opened room remains unaffected.
  Future<Set<String>?> _excludedRoomIds() async {
    final origin = _historyOrigin();
    final excluded = <String>{};
    try {
      final hidden = await _preferences?.getHiddenChatIdsStrict();
      if (!origin.isCurrent()) return null;
      if (hidden != null) excluded.addAll(hidden);
    } catch (e) {
      debugLog('SearchRepository: load hidden chats failed: $e');
      return null;
    }
    try {
      excluded.addAll(await _chatLockService.getLockedChatIdsStrict());
    } catch (e) {
      debugLog('SearchRepository: load locked chats failed: $e');
      return null;
    }
    return origin.isCurrent() ? excluded : null;
  }

  @override
  Future<SearchResults> searchGlobal(
    String query, {
    SearchResultType? type,
    MessageSearchFilter? filter,
    int limit = 50,
  }) {
    if (query.trim().isEmpty) return Future.value(const SearchResults());
    return ChatQuality.measure(
      ChatMetric.search,
      () => _measuredSearchGlobal(
        query,
        type: type,
        filter: filter,
        limit: limit,
      ),
      outcome: (value) =>
          value.isEmpty ? ChatOutcome.empty : ChatOutcome.success,
    );
  }

  Future<SearchResults> _measuredSearchGlobal(
    String query, {
    SearchResultType? type,
    MessageSearchFilter? filter,
    int limit = 50,
  }) async {
    final origin = _historyOrigin();

    // 保存搜索记录
    await saveSearchQuery(query);
    if (!origin.isCurrent()) return const SearchResults();

    List<SearchResultItem> contacts = [];
    List<SearchResultItem> groups = [];
    List<SearchResultItem> conversations = [];
    List<SearchResultItem> messages = [];

    // 根据类型搜索
    if (type == null || type == SearchResultType.all) {
      contacts = await searchContacts(query, limit: limit ~/ 4);
      if (!origin.isCurrent()) return const SearchResults();
      groups = await searchGroups(query, limit: limit ~/ 4);
      if (!origin.isCurrent()) return const SearchResults();
      conversations = await searchConversations(query, limit: limit ~/ 4);
      if (!origin.isCurrent()) return const SearchResults();
      messages = await searchMessages(query, limit: limit ~/ 4, filter: filter);
      if (!origin.isCurrent()) return const SearchResults();
    } else {
      switch (type) {
        case SearchResultType.contact:
          contacts = await searchContacts(query, limit: limit);
          if (!origin.isCurrent()) return const SearchResults();
          break;
        case SearchResultType.group:
          groups = await searchGroups(query, limit: limit);
          if (!origin.isCurrent()) return const SearchResults();
          break;
        case SearchResultType.conversation:
          conversations = await searchConversations(query, limit: limit);
          if (!origin.isCurrent()) return const SearchResults();
          break;
        case SearchResultType.message:
          messages = await searchMessages(query, limit: limit, filter: filter);
          if (!origin.isCurrent()) return const SearchResults();
          break;
        case SearchResultType.all:
          break;
      }
    }

    return SearchResults(
      contacts: contacts,
      groups: groups,
      conversations: conversations,
      messages: messages,
      query: query,
      messageFilter: filter == null || filter.isEmpty ? null : filter,
    );
  }

  @override
  Future<List<SearchResultItem>> searchContacts(
    String query, {
    int limit = 20,
  }) async {
    final origin = _historyOrigin();
    final results = <SearchResultItem>[];

    // @username 搜索
    if (query.startsWith('@') && _usernameService != null) {
      final usernameQuery = query.substring(1);
      if (usernameQuery.isNotEmpty) {
        try {
          final usernameResults = await _usernameService.searchUsernames(
            usernameQuery,
          );
          if (!origin.isCurrent()) return [];
          for (final usernameResult in usernameResults) {
            results.add(
              SearchResultItem(
                type: SearchResultType.contact,
                id: usernameResult.userId,
                title: '@${usernameResult.username}',
                subtitle: usernameResult.userId,
                matchedKeyword: query,
              ),
            );
          }
        } catch (e) {
          debugLog('SearchRepository: Username search failed: $e');
        }
      }
    }

    if (!origin.isCurrent()) return [];

    // .eth/.n42 ENS 域名搜索
    if (_isEnsQuery(query) && _ensCacheService != null) {
      try {
        final address = await _ensCacheService.resolveEnsName(query);
        if (!origin.isCurrent()) return [];
        if (address != null) {
          results.add(
            SearchResultItem(
              type: SearchResultType.contact,
              id: 'ens:$query',
              title: query,
              subtitle:
                  '${address.substring(0, 6)}...${address.substring(address.length - 4)}',
              matchedKeyword: query,
            ),
          );
        }
      } catch (e) {
        debugLog('SearchRepository: ENS search failed: $e');
      }
    }

    if (!origin.isCurrent()) return [];

    // 常规本地联系人搜索
    final users = _searchDataSource.searchLocalContacts(query);
    results.addAll(
      users.take(limit).map((user) {
        final contact = _mapUserToContact(user);
        return SearchResultItem.fromContact(contact, matchedKeyword: query);
      }),
    );

    return results.take(limit).toList();
  }

  /// 检查查询是否为 ENS 域名格式
  bool _isEnsQuery(String query) {
    final lower = query.toLowerCase().trim();
    const ensSuffixes = [
      '.eth',
      '.n42',
      '.xyz',
      '.app',
      '.luxe',
      '.kred',
      '.art',
    ];
    return ensSuffixes.any((suffix) => lower.endsWith(suffix));
  }

  @override
  Future<List<SearchResultItem>> searchGroups(
    String query, {
    int limit = 20,
  }) async {
    final origin = _historyOrigin();
    final excluded = await _excludedRoomIds();
    if (!origin.isCurrent() || excluded == null) return const [];
    final rooms = _searchDataSource
        .searchLocalGroups(query)
        .where((room) => !excluded.contains(room.id));

    return rooms.take(limit).map((room) {
      final conversation = _mapRoomToConversation(room);
      return SearchResultItem.fromConversation(
        conversation,
        matchedKeyword: query,
      );
    }).toList();
  }

  @override
  Future<List<SearchResultItem>> searchConversations(
    String query, {
    int limit = 20,
  }) async {
    final origin = _historyOrigin();
    final excluded = await _excludedRoomIds();
    if (!origin.isCurrent() || excluded == null) return const [];
    final rooms = _searchDataSource
        .searchLocalConversations(query)
        .where((room) => !excluded.contains(room.id));

    return rooms.take(limit).map((room) {
      final conversation = _mapRoomToConversation(room);
      return SearchResultItem.fromConversation(
        conversation,
        matchedKeyword: query,
      );
    }).toList();
  }

  @override
  Future<List<SearchResultItem>> searchMessages(
    String query, {
    int limit = 50,
    String? roomId,
    MessageSearchFilter? filter,
  }) async {
    final origin = _historyOrigin();
    if (roomId != null) {
      // 在指定房间搜索
      final events = filter == null || filter.isEmpty
          ? await _searchDataSource.searchMessagesInRoom(
              roomId,
              query,
              limit: limit,
            )
          : await _searchDataSource.searchMessagesInRoom(
              roomId,
              query,
              filter: filter,
              limit: limit,
            );

      if (!origin.isCurrent()) return [];
      final room = _clientManager.client?.getRoomById(roomId);
      final roomName = room?.getLocalizedDisplayname() ?? '未知会话';
      final roomAvatar = _getRoomAvatarUrl(room);

      final items = events.map((event) {
        final message = _mapEventToMessage(event);
        return SearchResultItem.fromMessage(
          message,
          roomId: roomId,
          roomName: roomName,
          roomAvatarUrl: roomAvatar,
          matchedKeyword: query,
        );
      }).toList();
      return _visibleHistory(
        items,
        origin,
        roomOf: (item) => item.roomId,
        timeOf: (item) => item.timestamp,
      );
    } else {
      // 全局搜索消息
      final results = filter == null || filter.isEmpty
          ? await _searchDataSource.searchMessagesGlobally(query, limit: limit)
          : await _searchDataSource.searchMessagesGlobally(
              query,
              filter: filter,
              limit: limit,
            );

      if (!origin.isCurrent()) return [];
      // Filter both live and archived results for hidden or locked rooms.
      final excluded = await _excludedRoomIds();
      if (!origin.isCurrent() || excluded == null) return const [];
      final liveItems = results
          .where((result) => !excluded.contains(result.room.id))
          .map((result) {
            final message = _mapEventToMessage(result.event);
            final roomAvatar = _getRoomAvatarUrl(result.room);

            return SearchResultItem.fromMessage(
              message,
              roomId: result.room.id,
              roomName: result.room.getLocalizedDisplayname(),
              roomAvatarUrl: roomAvatar,
              matchedKeyword: query,
            );
          })
          .toList();

      // 合并 FTS5 归档搜索：内存 timeline 扫描只覆盖已加载消息，归档库
      // 覆盖完整历史。按消息 id 去重（live 优先），失败静默降级为纯 live。
      final archiveItems = await _searchArchive(
        query,
        excludeIds: liveItems.map((e) => e.id).toSet(),
        excludeRoomIds: excluded,
        limit: limit,
        filter: filter,
      );

      // 合并后按时间倒序重排——否则 live 全部排在 archive 之前,时间顺序错乱
      // (复审 P2)。无 timestamp 的排最后。
      final merged = [...liveItems, ...archiveItems]
        ..sort((a, b) {
          final ta = a.timestamp;
          final tb = b.timestamp;
          if (ta == null && tb == null) return 0;
          if (ta == null) return 1;
          if (tb == null) return -1;
          return tb.compareTo(ta);
        });
      final visible = await _visibleHistory(
        merged,
        origin,
        roomOf: (item) => item.roomId,
        timeOf: (item) => item.timestamp,
      );
      return visible.take(limit).toList();
    }
  }

  /// FTS5 归档全文搜索，映射为 [SearchResultItem]（房间名从当前客户端解析）。
  Future<List<SearchResultItem>> _searchArchive(
    String query, {
    required Set<String> excludeIds,
    Set<String> excludeRoomIds = const {},
    int limit = 50,
    MessageSearchFilter? filter,
  }) async {
    final origin = _historyOrigin();
    final archive = _archiveSearch;
    if (archive == null) return const [];
    try {
      final hits = await archive.search(
        query,
        excludeRoomIds: excludeRoomIds,
        limit: limit,
        filter: filter == null || filter.isEmpty ? null : filter,
        currentUserId: filter?.onlyFromMe == true
            ? _clientManager.client?.userID
            : null,
      );
      if (!origin.isCurrent()) return [];
      final items = <SearchResultItem>[];
      for (final hit in hits) {
        final msg = hit.message;
        if (excludeIds.contains(msg.id)) continue;
        // Defense in depth: the exclusion is already applied in SQL above.
        if (excludeRoomIds.contains(msg.roomId)) continue;
        final room = _clientManager.client?.getRoomById(msg.roomId);
        items.add(
          SearchResultItem.fromMessage(
            msg,
            roomId: msg.roomId,
            roomName: room?.getLocalizedDisplayname() ?? '归档会话',
            roomAvatarUrl: _getRoomAvatarUrl(room),
            matchedKeyword: query,
          ),
        );
      }
      return items;
    } catch (e) {
      debugLog('SearchRepository: archive FTS search failed: $e');
      return const [];
    }
  }

  @override
  Future<ChatSearchResults> searchInChat(
    String roomId,
    String query, {
    MessageSearchFilter? filter,
    int limit = 50,
  }) {
    if (query.trim().isEmpty)
      return Future.value(ChatSearchResults(roomId: roomId));
    return ChatQuality.measure(
      ChatMetric.search,
      () => _measuredSearchInChat(roomId, query, filter: filter, limit: limit),
      outcome: (value) =>
          value.isEmpty ? ChatOutcome.empty : ChatOutcome.success,
    );
  }

  Future<ChatSearchResults> _measuredSearchInChat(
    String roomId,
    String query, {
    MessageSearchFilter? filter,
    int limit = 50,
  }) async {
    final origin = _historyOrigin();
    final events = filter == null || filter.isEmpty
        ? await _searchDataSource.searchMessagesInRoom(
            roomId,
            query,
            limit: limit,
          )
        : await _searchDataSource.searchMessagesInRoom(
            roomId,
            query,
            filter: filter,
            limit: limit,
          );

    final messages = await _visibleHistory(
      events.map(_mapEventToMessage).toList(),
      origin,
      roomOf: (message) => message.roomId,
      timeOf: (message) => message.timestamp,
    );

    return ChatSearchResults(
      messages: messages,
      query: query,
      roomId: roomId,
      currentIndex: messages.isNotEmpty ? 0 : -1,
      hasMore: messages.length >= limit,
      filter: filter == null || filter.isEmpty ? null : filter,
    );
  }

  @override
  Future<ChatSearchResults> loadMoreChatSearchResults(
    ChatSearchResults currentResults, {
    int limit = 50,
  }) async {
    final origin = _historyOrigin();
    // 加载更多结果
    final filter = currentResults.filter;
    final events = filter == null || filter.isEmpty
        ? await _searchDataSource.searchMessagesInRoom(
            currentResults.roomId,
            currentResults.query,
            limit: currentResults.messages.length + limit,
          )
        : await _searchDataSource.searchMessagesInRoom(
            currentResults.roomId,
            currentResults.query,
            filter: filter,
            limit: currentResults.messages.length + limit,
          );

    final messages = await _visibleHistory(
      events.map(_mapEventToMessage).toList(),
      origin,
      roomOf: (message) => message.roomId,
      timeOf: (message) => message.timestamp,
    );

    // A refreshed timeline may insert or remove results before the selected
    // message. Preserve its identity, then fall back to a valid nearby index.
    final selectedId = currentResults.currentMessage?.id;
    var selectedIndex = messages.indexWhere(
      (message) => message.id == selectedId,
    );
    if (selectedIndex < 0) {
      selectedIndex = messages.isEmpty
          ? -1
          : currentResults.currentIndex.clamp(0, messages.length - 1);
    }

    return currentResults.copyWith(
      messages: messages,
      currentIndex: selectedIndex,
      hasMore: messages.length >= currentResults.messages.length + limit,
    );
  }

  @override
  Future<List<String>> getRecentSearches({int limit = 10}) async {
    return _searchDataSource.getRecentSearches(limit: limit);
  }

  @override
  Future<void> saveSearchQuery(String query) async {
    await _searchDataSource.saveSearchQuery(query.trim());
  }

  @override
  Future<void> deleteSearchQuery(String query) async {
    await _searchDataSource.deleteSearchQuery(query);
  }

  @override
  Future<void> clearSearchHistory() async {
    await _searchDataSource.clearSearchHistory();
  }

  // ============================================
  // 辅助方法
  // ============================================

  ContactEntity _mapUserToContact(matrix.User user) {
    String? avatarUrl;
    final client = _clientManager.client;
    if (user.avatarUrl != null && client != null) {
      avatarUrl = MatrixUtils.getAvatarUrl(
        user.avatarUrl,
        client: client,
        size: 96,
      );
    }

    return ContactEntity(
      userId: user.id,
      displayName: user.calcDisplayname(),
      avatarUrl: avatarUrl,
    );
  }

  ConversationEntity _mapRoomToConversation(matrix.Room room) {
    final avatarUrl = _getRoomAvatarUrl(room);
    final lastEvent = room.lastEvent;

    return ConversationEntity(
      id: room.id,
      name: room.getLocalizedDisplayname(),
      avatarUrl: avatarUrl,
      lastMessage:
          lastEvent == null ||
              MatrixSearchDataSource.isSelfDestructing(lastEvent)
          ? null
          : lastEvent.body,
      lastMessageTime: lastEvent?.originServerTs,
      unreadCount: room.notificationCount,
      type: room.isDirectChat
          ? ConversationType.direct
          : ConversationType.group,
      memberCount: room.summary.mJoinedMemberCount ?? 0,
    );
  }

  MessageEntity _mapEventToMessage(matrix.Event event) {
    return MessageEntity(
      id: event.eventId,
      roomId: event.roomId ?? '',
      senderId: event.senderId,
      senderName: event.senderFromMemoryOrFallback.calcDisplayname(),
      content: event.body,
      timestamp: event.originServerTs,
      type: _mapMessageType(event.messageType),
      status: MessageStatus.sent,
    );
  }

  MessageType _mapMessageType(String? msgType) {
    switch (msgType) {
      case matrix.MessageTypes.Text:
        return MessageType.text;
      case matrix.MessageTypes.Image:
        return MessageType.image;
      case matrix.MessageTypes.Video:
        return MessageType.video;
      case matrix.MessageTypes.Audio:
        return MessageType.audio;
      case matrix.MessageTypes.File:
        return MessageType.file;
      case matrix.MessageTypes.Location:
        return MessageType.location;
      default:
        return MessageType.text;
    }
  }

  String? _getRoomAvatarUrl(matrix.Room? room) {
    if (room == null) return null;
    final client = _clientManager.client;
    return MatrixUtils.getAvatarUrl(room.avatar, client: client, size: 96);
  }
}

/// 消息搜索结果
class MessageSearchResult {
  final matrix.Event event;
  final matrix.Room room;

  MessageSearchResult({required this.event, required this.room});
}
