import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';

import '../../../core/extensions/context_extension.dart';
import '../../../core/services/remark_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/a11y_l10n.dart';
import '../../../core/utils/bridge_detection_utils.dart';
import '../../../core/utils/date_utils.dart';
import '../../../domain/entities/conversation_entity.dart';
import '../../../integration/bridge/bridge_platform.dart';
import '../../widgets/common/common_widgets.dart';

/// 会话列表项（仿微信）
class ConversationTile extends StatelessWidget {
  /// 会话数据
  final ConversationEntity conversation;

  /// 点击回调
  final VoidCallback? onTap;

  /// 长按回调
  final VoidCallback? onLongPress;

  /// 是否被选中（iPad 分屏模式下高亮当前会话）
  final bool isSelected;

  /// 是否已锁定（显示锁图标）
  final bool isLocked;

  /// Hairline under the row, off for the last one.
  final bool showDivider;

  const ConversationTile({
    super.key,
    required this.conversation,
    this.onTap,
    this.onLongPress,
    this.isSelected = false,
    this.isLocked = false,
    this.showDivider = true,
  });

  /// 获取显示名称（私聊时优先使用备注名）
  String _getDisplayName() {
    // 群聊直接使用会话名称
    if (conversation.type == ConversationType.group) {
      return conversation.name;
    }

    // 私聊：直接使用 conversation.directUserId 获取备注名
    final otherUserId = conversation.directUserId;
    if (otherUserId != null) {
      return RemarkService.instance.getDisplayName(
        otherUserId,
        conversation.name,
      );
    }

    return conversation.name;
  }

  /// 组合无障碍播报文案：名称 + 状态标识 + 最后消息 + 时间 + 未读数。
  /// 名称/消息/时间为已本地化的用户数据；状态描述词经 [A11yL10n] 本地化。
  String _semanticLabel(BuildContext context) {
    final a11y = A11yL10n.of(context);
    final parts = <String>[_getDisplayName()];
    if (isLocked) parts.add(a11y.locked);
    if (conversation.isEncrypted) parts.add(a11y.encrypted);
    final msg = _getLastMessageText();
    if (msg.isNotEmpty) parts.add(msg);
    if (conversation.lastMessageTime != null) {
      parts.add(
        N42DateUtils.formatConversationTime(conversation.lastMessageTime!),
      );
    }
    if (conversation.isMuted) parts.add(a11y.muted);
    final unread = conversation.unreadCount;
    if (unread > 0) parts.add(a11y.unreadCount(unread));
    return parts.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final Color bgColor;
    if (isSelected) {
      bgColor = Color.alphaBlend(
        Theme.of(context).colorScheme.primary.withValues(alpha: .12),
        context.surfaceColor,
      );
    } else if (conversation.isPinned) {
      bgColor = Color.alphaBlend(
        Theme.of(context).colorScheme.primary.withValues(alpha: .04),
        context.surfaceColor,
      );
    } else {
      bgColor = context.surfaceColor;
    }

    return Material(
      color: bgColor,
      // 整条会话作为单个可点按语义节点播报（名称+最后消息+时间+未读/锁/免打扰），
      // 避免屏幕阅读器把名称、图标、消息、时间拆成多段零碎播报。
      child: MergeSemantics(
        child: Semantics(
          key: ValueKey<String>('chat_conversation_${conversation.id}'),
          button: true,
          selected: isSelected,
          label: _semanticLabel(context),
          child: InkWell(
            onTap: onTap,
            onLongPress: onLongPress,
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: AppDimensions.spacing,
                ),
                child: Row(
                  children: [
                    _buildAvatar(),
                    const SizedBox(width: AppDimensions.spacingM),
                    Expanded(
                      child: Container(
                        constraints: const BoxConstraints(
                          minHeight: AppDimensions.conversationItemHeight,
                        ),
                        padding: const EdgeInsetsDirectional.only(
                          top: AppDimensions.spacingM,
                          end: AppDimensions.spacing,
                          bottom: AppDimensions.spacingM,
                        ),
                        // Hairline starts under the text, not the avatar.
                        decoration: showDivider
                            ? BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(
                                    color: context.dividerColor,
                                    width: AppDimensions.dividerThickness,
                                  ),
                                ),
                              )
                            : null,
                        child: _buildContent(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar() {
    Widget avatarWidget;

    // 三人及以上群聊：使用九宫格头像
    if (conversation.type == ConversationType.group &&
        conversation.memberAvatarUrls != null &&
        conversation.memberAvatarUrls!.length >= 3) {
      final avatarKey = conversation.memberAvatarUrls!
          .map((url) => url ?? 'null')
          .join('_');
      avatarWidget = N42GroupAvatar(
        key: ValueKey('group_${conversation.id}_$avatarKey'),
        memberAvatars: conversation.memberAvatarUrls!,
        memberNames: conversation.memberNames,
        size: AppDimensions.avatarSizeConversation,
        borderRadius: AppDimensions.radiusL,
      );
    } else {
      // 私聊或两人群聊：使用普通头像
      avatarWidget = N42Avatar(
        imageUrl: conversation.avatarUrl,
        name: conversation.name,
        size: AppDimensions.avatarSizeConversation,
        borderRadius: AppDimensions.radiusL,
      );
    }

    // 检测桥接平台
    final bridgePlatform = BridgeDetectionUtils.detectFromConversation(
      conversation,
    );

    if (bridgePlatform == null) return avatarWidget;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        avatarWidget,
        Positioned(
          bottom: -2,
          right: -2,
          child: _BridgeBadge(platform: bridgePlatform),
        ),
      ],
    );
  }

  /// Unread count. Muted chats keep the number on a quiet fill, so the state
  /// never depends on color alone.
  Widget _buildUnreadBadge(BuildContext context) {
    final count = conversation.unreadCount;
    final muted = conversation.isMuted;
    return Container(
      constraints: const BoxConstraints(
        minWidth: AppDimensions.badgeMinWidth,
        minHeight: AppDimensions.badgeHeight,
      ),
      margin: const EdgeInsetsDirectional.only(start: AppDimensions.spacingS),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: muted
            ? AppColors.disabledBgOf(context.isDarkMode)
            : AppColors.errorFill,
        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        maxLines: 1,
        textAlign: TextAlign.center,
        style: AppTextStyles.badge.copyWith(
          color: muted ? context.textSupporting : Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _statusIcon(BuildContext context, IconData icon) => Padding(
    padding: const EdgeInsetsDirectional.only(start: AppDimensions.spacingXS),
    child: Icon(icon, size: 14, color: context.textSecondary),
  );

  Widget _buildContent(BuildContext context) {
    final hasDraft = conversation.draft?.isNotEmpty ?? false;
    final hasUnread = conversation.unreadCount > 0;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      _getDisplayName(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.conversationName.copyWith(
                        fontWeight: hasUnread
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: context.textPrimary,
                      ),
                    ),
                  ),
                  if (conversation.isEncrypted)
                    _statusIcon(context, Icons.lock),
                  if (isLocked) _statusIcon(context, Icons.fingerprint),
                  if (conversation.isMuted)
                    _statusIcon(context, Icons.notifications_off),
                ],
              ),
            ),
            if (conversation.lastMessageTime != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: AppDimensions.spacingS,
                ),
                child: Text(
                  N42DateUtils.formatConversationTime(
                    conversation.lastMessageTime!,
                  ),
                  maxLines: 1,
                  style: AppTextStyles.conversationTime.copyWith(
                    color: context.textSecondary,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            if (hasDraft)
              Text(
                '${S.of(context)?.chatDraftLabel ?? 'Draft'} ',
                maxLines: 1,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.errorTextOf(context),
                ),
              ),
            Expanded(
              child: Text(
                _getLastMessageText(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: context.textSecondary,
                ),
              ),
            ),
            if (hasUnread)
              _buildUnreadBadge(context)
            else if (conversation.isPinned)
              _statusIcon(context, Icons.push_pin),
          ],
        ),
      ],
    );
  }

  String _getLastMessageText() {
    // 草稿
    if (conversation.draft != null && conversation.draft!.isNotEmpty) {
      return conversation.draft!;
    }

    // 最后消息
    if (conversation.lastMessage == null || conversation.lastMessage!.isEmpty) {
      return '';
    }

    // 群聊显示发送者名称
    if (conversation.type == ConversationType.group &&
        conversation.lastMessageSenderName != null) {
      return '${conversation.lastMessageSenderName}: ${conversation.lastMessage}';
    }

    return conversation.lastMessage!;
  }
}

/// 桥接平台小图标 badge（16x16 圆形，白底 + 平台 brand color 图标）
class _BridgeBadge extends StatelessWidget {
  final BridgePlatform platform;

  const _BridgeBadge({required this.platform});

  @override
  Widget build(BuildContext context) {
    final info = BridgePlatformRegistry.getInfo(platform);
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.divider, width: 0.5),
      ),
      child: Center(child: Icon(info.icon, size: 11, color: info.brandColor)),
    );
  }
}
