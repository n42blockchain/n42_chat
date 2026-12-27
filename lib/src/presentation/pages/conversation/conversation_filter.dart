import '../../../domain/entities/conversation_entity.dart';

enum ConversationFilter {
  all,
  unread,
  groups,
  mentions;

  bool matches(ConversationEntity conversation) =>
      !conversation.isHidden &&
      switch (this) {
        all => true,
        unread => conversation.unreadCount > 0,
        groups => conversation.isGroup,
        mentions =>
          conversation.isGroup &&
              !conversation.isInvite &&
              conversation.highlightCount > 0,
      };
}
