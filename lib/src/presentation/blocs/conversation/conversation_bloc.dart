import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/services/chat_lock_service.dart';
import '../../../data/datasources/local/preferences_datasource.dart';
import '../../../domain/entities/conversation_entity.dart';
import '../../../domain/repositories/conversation_repository.dart';
import 'conversation_event.dart';
import 'conversation_state.dart';
import '../../../core/utils/debug_log.dart';

class _StreamRooms extends ConversationsUpdated {
  final int subscription;

  const _StreamRooms(super.conversations, this.subscription);
}

/// 会话列表BLoC
class ConversationBloc extends Bloc<ConversationEvent, ConversationState> {
  final IConversationRepository _conversationRepository;
  final PreferencesDataSource _storageDataSource;

  StreamSubscription<List<ConversationEntity>>? _conversationsSubscription;

  int _snapshotRevision = 0;
  int _readId = 0;
  int _searchId = 0;
  int _subscriptionId = 0;

  ConversationBloc({
    required IConversationRepository conversationRepository,
    required PreferencesDataSource storageDataSource,
  }) : _conversationRepository = conversationRepository,
       _storageDataSource = storageDataSource,
       super(ConversationState.initial()) {
    on<LoadConversations>(_readConversations);
    on<RefreshConversations>(_readConversations);
    on<SubscribeConversations>(_onSubscribeConversations);
    on<UnsubscribeConversations>(_onUnsubscribeConversations);
    on<SearchConversations>(_onSearchConversations);
    on<ClearSearch>(_onClearSearch);
    on<SetConversationMuted>(_onSetMuted);
    on<SetConversationPinned>(_onSetPinned);
    on<MarkConversationAsRead>(_onMarkAsRead);
    on<DeleteConversation>(_onDeleteConversation);
    on<CreateDirectChat>(_onCreateDirectChat);
    on<CreateGroupChat>(_onCreateGroupChat);
    on<ConversationsUpdated>(_onConversationsUpdated);
    on<SetConversationHidden>(_onSetHidden);
    on<LoadHiddenConversations>(_readConversations);
    on<ClearNewConversationNavigation>(_onClearNewConversationNavigation);
  }

  @override
  Future<void> close() {
    _subscriptionId++;
    _conversationsSubscription?.cancel();
    return super.close();
  }

  /// 加载会话列表
  Future<void> _readConversations(
    ConversationEvent event,
    Emitter<ConversationState> emit,
  ) async {
    final request = ++_readId;
    final revision = _snapshotRevision;
    final refresh = event is RefreshConversations;
    final hidden = event is LoadHiddenConversations;
    emit(
      state.copyWith(
        isLoading: !refresh && !hidden,
        isLoadingHidden: hidden,
        isRefreshing: refresh,
        clearError: true,
      ),
    );

    try {
      final rooms = await _applyVisibility(
        await _conversationRepository.getConversations(),
      );
      if (request != _readId) return;
      final next = revision == _snapshotRevision ? _snapshot(rooms) : state;
      emit(
        next.copyWith(
          isLoading: false,
          isRefreshing: false,
          isLoadingHidden: false,
        ),
      );
    } catch (e) {
      if (request != _readId) return;
      final prefix = hidden
          ? 'Failed to load hidden conversations'
          : refresh
          ? 'Refresh failed'
          : 'Failed to load conversations';
      emit(
        state.copyWith(
          isLoading: false,
          isRefreshing: false,
          isLoadingHidden: false,
          error: revision == _snapshotRevision ? '$prefix: $e' : null,
        ),
      );
    }
  }

  Future<List<ConversationEntity>> _applyVisibility(
    List<ConversationEntity> rooms,
  ) async {
    final ids = await _storageDataSource.getHiddenChatIdsStrict();
    return [
      for (final room in rooms)
        if (ids.contains(room.id)) room.copyWith(isHidden: true) else room,
    ];
  }

  // Derive all list sections and the badge from the same room snapshot.
  ConversationState _snapshot(List<ConversationEntity> rooms) {
    _snapshotRevision++;
    final (pinned, normal) = _separateConversations(rooms);
    return state.copyWith(
      conversations: rooms,
      pinnedConversations: pinned,
      normalConversations: normal,
      hiddenConversations: rooms.where((c) => c.isHidden).toList(),
      totalUnreadCount: rooms.fold<int>(
        0,
        (sum, room) => sum + room.unreadCount,
      ),
    );
  }

  /// 订阅会话列表实时更新
  Future<void> _onSubscribeConversations(
    SubscribeConversations event,
    Emitter<ConversationState> emit,
  ) async {
    final subscription = ++_subscriptionId;
    await _conversationsSubscription?.cancel();
    if (subscription != _subscriptionId || isClosed) return;

    _conversationsSubscription = _conversationRepository
        .watchConversations()
        .listen(
          (conversations) {
            // 防止在 BLoC 关闭后添加事件
            if (!isClosed && subscription == _subscriptionId) {
              add(_StreamRooms(conversations, subscription));
            }
          },
          onError: (Object error) {
            debugLog('ConversationBloc: Conversations stream error: $error');
          },
        );
  }

  /// 取消订阅
  Future<void> _onUnsubscribeConversations(
    UnsubscribeConversations event,
    Emitter<ConversationState> emit,
  ) async {
    _subscriptionId++;
    _readId++;
    _searchId++;
    final previous = _conversationsSubscription;
    _conversationsSubscription = null;
    await previous?.cancel();
  }

  /// 会话列表更新
  Future<void> _onConversationsUpdated(
    ConversationsUpdated event,
    Emitter<ConversationState> emit,
  ) async {
    bool active() =>
        event is! _StreamRooms || event.subscription == _subscriptionId;
    if (!active()) return;
    final revision = ++_snapshotRevision;
    try {
      final rooms = await _applyVisibility(event.conversations);
      if (active() && revision == _snapshotRevision) {
        emit(_snapshot(rooms));
      }
    } catch (_) {
      if (active() && revision == _snapshotRevision) {
        emit(state.copyWith(error: 'Failed to load conversation visibility'));
      }
    }
  }

  /// 搜索会话
  Future<void> _onSearchConversations(
    SearchConversations event,
    Emitter<ConversationState> emit,
  ) async {
    final request = ++_searchId;
    final query = event.query.trim();

    if (query.isEmpty) {
      emit(
        state.copyWith(
          isSearching: false,
          searchQuery: null,
          clearFilteredConversations: true,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        isSearching: true,
        searchQuery: query,
        clearFilteredConversations: true,
      ),
    );

    try {
      final results = await _conversationRepository.searchConversations(query);
      final rooms = await _applyVisibility(results);
      if (request != _searchId) return;
      emit(
        state.copyWith(
          filteredConversations: rooms.where((c) => !c.isHidden).toList(),
        ),
      );
    } catch (e) {
      if (request != _searchId) return;
      emit(state.copyWith(error: 'Search failed: ${e.toString()}'));
    }
  }

  /// 清除搜索
  void _onClearSearch(ClearSearch event, Emitter<ConversationState> emit) {
    _searchId++;
    emit(
      state.copyWith(
        isSearching: false,
        searchQuery: null,
        clearFilteredConversations: true,
      ),
    );
  }

  /// 设置免打扰
  Future<void> _onSetMuted(
    SetConversationMuted event,
    Emitter<ConversationState> emit,
  ) async {
    try {
      await _conversationRepository.setMuted(event.conversationId, event.muted);

      // 乐观更新本地状态
      final updatedConversations = state.conversations.map((conv) {
        if (conv.id == event.conversationId) {
          return conv.copyWith(isMuted: event.muted);
        }
        return conv;
      }).toList();

      emit(_snapshot(updatedConversations));
    } catch (e) {
      emit(state.copyWith(error: 'Setting failed: ${e.toString()}'));
    }
  }

  /// 设置置顶
  Future<void> _onSetPinned(
    SetConversationPinned event,
    Emitter<ConversationState> emit,
  ) async {
    try {
      await _conversationRepository.setPinned(
        event.conversationId,
        event.pinned,
      );

      // 乐观更新本地状态
      final updatedConversations = state.conversations.map((conv) {
        if (conv.id == event.conversationId) {
          return conv.copyWith(isPinned: event.pinned);
        }
        return conv;
      }).toList();

      emit(_snapshot(updatedConversations));
    } catch (e) {
      emit(state.copyWith(error: 'Setting failed: ${e.toString()}'));
    }
  }

  /// 标记已读
  Future<void> _onMarkAsRead(
    MarkConversationAsRead event,
    Emitter<ConversationState> emit,
  ) async {
    try {
      final before = state.conversations
          .where((c) => c.id == event.conversationId)
          .firstOrNull;
      await _conversationRepository.markAsRead(event.conversationId);
      final current = state.conversations
          .where((c) => c.id == event.conversationId)
          .firstOrNull;
      if (current == null ||
          before == null ||
          current.lastMessageTime != before.lastMessageTime ||
          current.lastMessage != before.lastMessage ||
          current.unreadCount != before.unreadCount ||
          current.highlightCount != before.highlightCount) {
        return;
      }

      // 乐观更新本地状态
      final updatedConversations = state.conversations.map((conv) {
        if (conv.id == event.conversationId) {
          return conv.copyWith(unreadCount: 0, highlightCount: 0);
        }
        return conv;
      }).toList();

      emit(_snapshot(updatedConversations));
    } catch (e) {
      emit(state.copyWith(error: 'Mark as read failed: ${e.toString()}'));
    }
  }

  /// 删除会话
  Future<void> _onDeleteConversation(
    DeleteConversation event,
    Emitter<ConversationState> emit,
  ) async {
    try {
      await _conversationRepository.deleteConversation(event.conversationId);

      // 从本地状态移除
      final updatedConversations = state.conversations
          .where((conv) => conv.id != event.conversationId)
          .toList();

      emit(_snapshot(updatedConversations));
    } catch (e) {
      emit(state.copyWith(error: 'Delete failed: ${e.toString()}'));
    }
  }

  /// 创建私聊
  Future<void> _onCreateDirectChat(
    CreateDirectChat event,
    Emitter<ConversationState> emit,
  ) async {
    try {
      final conversation = await _conversationRepository.createDirectChat(
        event.userId,
      );

      final updatedConversations = _upsertConversation(
        state.conversations,
        conversation,
      );
      emit(
        _snapshot(updatedConversations)
            .copyWith(newConversationId: conversation.id),
      );

      // 触发刷新
      add(const RefreshConversations());
    } catch (e) {
      emit(state.copyWith(error: 'Failed to create chat: ${e.toString()}'));
    }
  }

  /// 创建群聊
  Future<void> _onCreateGroupChat(
    CreateGroupChat event,
    Emitter<ConversationState> emit,
  ) async {
    try {
      final conversation = await _conversationRepository.createGroupChat(
        name: event.name,
        topic: event.topic,
        memberIds: event.memberIds,
        encrypted: event.encrypted,
      );

      final updatedConversations = _upsertConversation(
        state.conversations,
        conversation,
      );
      emit(
        _snapshot(updatedConversations)
            .copyWith(newConversationId: conversation.id),
      );

      // 触发刷新
      add(const RefreshConversations());
    } catch (e) {
      emit(state.copyWith(error: 'Failed to create group: ${e.toString()}'));
    }
  }

  /// 分离置顶和普通会话（同时过滤隐藏的会话）
  (List<ConversationEntity>, List<ConversationEntity>) _separateConversations(
    List<ConversationEntity> conversations,
  ) {
    // 过滤掉隐藏的会话
    final visible = conversations.where((c) => !c.isHidden).toList();
    final pinned = visible.where((c) => c.isPinned).toList();
    final normal = visible.where((c) => !c.isPinned).toList();
    return (pinned, normal);
  }

  /// Applies (or lifts) the server-side push rule that backs chat hiding.
  ///
  /// Failures are logged but never rethrown: the local hide already succeeded
  /// and must not be rolled back just because the homeserver call failed.
  Future<void> _applyHiddenPushRule(
    String conversationId, {
    required bool hidden,
  }) async {
    try {
      if (hidden) {
        // Capture the genuine preference before overwriting it, otherwise
        // unhiding would read back this very mute and conclude the user had
        // silenced the room themselves - leaving it muted forever.
        final currentlyMuted = state.conversations
            .where((c) => c.id == conversationId)
            .map((c) => c.isMuted)
            .firstOrNull;
        await _storageDataSource.rememberPrivacyMuteOrigin(
          conversationId,
          currentlyMuted == true,
        );
        await _conversationRepository.setMuted(conversationId, true);
        return;
      }

      // Hiding and locking share one room-level push rule. If the chat is
      // still locked, unhiding must not lift the mute and re-expose it.
      final stillLocked = await _isChatStillLocked(conversationId);
      if (stillLocked) return;

      final wasMutedBefore = await _storageDataSource.takePrivacyMuteOrigin(
        conversationId,
      );
      if (wasMutedBefore == false) {
        await _conversationRepository.setMuted(conversationId, false);
      }
      // wasMutedBefore == true  -> the user had muted it themselves; keep it.
      // wasMutedBefore == null  -> nothing recorded; leave the setting alone.
    } catch (e) {
      debugLog('Failed to sync hidden push rule for $conversationId: $e');
    }
  }

  Future<bool> _isChatStillLocked(String conversationId) async {
    try {
      return await ChatLockService().isChatLocked(conversationId);
    } catch (e) {
      // Unknown lock state must not lift a privacy mute.
      debugLog('Failed to read lock state for $conversationId: $e');
      return true;
    }
  }

  /// 设置会话隐藏状态
  Future<void> _onSetHidden(
    SetConversationHidden event,
    Emitter<ConversationState> emit,
  ) async {
    try {
      if (event.hidden) {
        await _storageDataSource.hideChat(event.conversationId);
      } else {
        await _storageDataSource.unhideChat(event.conversationId);
      }

      // 更新会话的隐藏状态
      final updatedConversations = state.conversations.map((conv) {
        if (conv.id == event.conversationId) {
          return conv.copyWith(isHidden: event.hidden);
        }
        return conv;
      }).toList();

      final filtered = state.filteredConversations;
      emit(
        _snapshot(updatedConversations).copyWith(
          filteredConversations: event.hidden
              ? filtered?.where((c) => c.id != event.conversationId).toList()
              : filtered,
        ),
      );
      // Mute the room server-side as well, not just in local preferences.
      // The client-side notification filter only runs when Dart is awake; on
      // iOS the pusher is registered without event_id_only so the push gateway
      // delivers a full APNs alert that the OS renders without waking the app,
      // which no local filter can suppress. A server push rule stops the
      // notification at the source, so hiding holds on every platform.
      // Unhiding restores the room's own mute preference rather than blindly
      // unmuting a conversation the user had muted themselves.
      await _applyHiddenPushRule(event.conversationId, hidden: event.hidden);
    } catch (e) {
      emit(state.copyWith(error: 'Hide failed: ${e.toString()}'));
    }
  }

  void _onClearNewConversationNavigation(
    ClearNewConversationNavigation event,
    Emitter<ConversationState> emit,
  ) {
    if (state.newConversationId == null) {
      return;
    }
    emit(state.copyWith(clearNewConversationId: true));
  }

  List<ConversationEntity> _upsertConversation(
    List<ConversationEntity> conversations,
    ConversationEntity conversation,
  ) {
    return <ConversationEntity>[
      conversation,
      ...conversations.where((item) => item.id != conversation.id),
    ];
  }
}
