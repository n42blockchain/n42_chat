import 'package:flutter/material.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';

import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/chat_colors.dart';
import '../../../core/utils/a11y_l10n.dart';
import '../common/n42_avatar.dart';
import 'message_status_indicator.dart';

/// 消息气泡组件
///
/// 支持：
/// - 左侧（接收）/ 右侧（发送）气泡
/// - 多种消息类型（文本、图片、语音、视频、文件、转账等）
/// - 消息状态指示器
/// - 长按菜单
class MessageBubble extends StatelessWidget {
  /// 消息内容Widget
  final Widget child;

  /// 是否是自己发送的消息
  final bool isSelf;

  /// 消息状态
  final MessageStatus status;

  /// 发送时间
  final DateTime? timestamp;

  /// 是否显示时间
  final bool showTimestamp;

  /// 点击回调
  final VoidCallback? onTap;

  /// 长按回调
  final VoidCallback? onLongPress;

  /// 头像URL
  final String? avatarUrl;

  /// 头像名称（用于默认头像）
  final String? avatarName;

  /// 是否显示头像
  final bool showAvatar;

  /// 头像点击回调
  final VoidCallback? onAvatarTap;

  /// 头像双击回调（拍一拍）
  final VoidCallback? onAvatarDoubleTap;

  /// 最大宽度占比
  final double maxWidthFactor;

  /// 气泡颜色
  final Color? bubbleColor;

  /// 重发回调
  final VoidCallback? onResend;

  /// 是否不显示气泡背景（用于图片/视频消息）
  final bool noBubble;

  /// Follows a message of the same sender: sits closer to it and leaves the
  /// avatar column empty.
  final bool isGrouped;

  const MessageBubble({
    super.key,
    required this.child,
    required this.isSelf,
    this.status = MessageStatus.sent,
    this.timestamp,
    this.showTimestamp = false,
    this.onTap,
    this.onLongPress,
    this.avatarUrl,
    this.avatarName,
    this.showAvatar = true,
    this.onAvatarTap,
    this.onAvatarDoubleTap,
    this.maxWidthFactor = 0.7,
    this.bubbleColor,
    this.onResend,
    this.noBubble = false,
    this.isGrouped = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    return LayoutBuilder(
      builder: (context, constraints) {
        // 使用实际可用宽度而非屏幕宽度，以正确处理多选模式
        final availableWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.of(context).size.width;
        // 限制气泡绝对最大宽度为 400px，避免在 iPad 上过宽
        final double maxWidth;
        final calculated = availableWidth * maxWidthFactor;
        maxWidth = calculated > 400 ? 400 : calculated;

        return Padding(
          padding: EdgeInsets.only(
            left: 12,
            right: 12,
            top: isGrouped ? 0 : 6,
            bottom: 3,
          ),
          child: Row(
            mainAxisAlignment: isSelf
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 左侧头像（对方消息）
              if (!isSelf && showAvatar) _avatarSlot(),
              // 4pt of the 8pt gap is the avatar's hit-area padding.
              if (!isSelf && showAvatar) const SizedBox(width: 4),

              // 消息内容
              Flexible(
                child: Column(
                  crossAxisAlignment: isSelf
                      ? CrossAxisAlignment.end
                      : CrossAxisAlignment.start,
                  children: [
                    // 时间戳
                    if (showTimestamp && timestamp != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          _formatTime(timestamp!),
                          style: AppTextStyles.captionSmall.copyWith(
                            color: context.textSupporting,
                          ),
                        ),
                      ),

                    // 气泡 + 状态
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // 发送失败图标（自己的消息，在气泡左侧）
                        if (isSelf && status == MessageStatus.failed) ...[
                          _buildFailedIndicator(context),
                          const SizedBox(width: 4),
                        ],

                        // 发送中指示器（自己的消息，在气泡左侧）
                        if (isSelf && status == MessageStatus.sending) ...[
                          _buildSendingIndicator(context),
                          const SizedBox(width: 4),
                        ],

                        // 气泡或无气泡内容 - 使用 Flexible 防止溢出
                        Flexible(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: maxWidth),
                            child: noBubble
                                ? _buildNoBubbleContent()
                                : _buildBubble(context, isDark),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // 右侧头像（自己的消息）
              if (isSelf && showAvatar) const SizedBox(width: 4),
              if (isSelf && showAvatar) _avatarSlot(),
            ],
          ),
        );
      },
    );
  }

  Widget _avatarSlot() => isGrouped
      ? const SizedBox(width: AppDimensions.avatarSizeChat + 4)
      : _buildAvatar();

  Widget _buildAvatar() {
    return Semantics(
      label: avatarName?.isNotEmpty == true ? avatarName : null,
      image: true,
      button: onAvatarTap != null,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onAvatarTap,
        onDoubleTap: onAvatarDoubleTap,
        behavior: HitTestBehavior.opaque,
        // 40pt avatar inside a 44x44pt hit area (HIG accessibility); the
        // padding faces the bubble gap and the row bottom.
        child: Padding(
          padding: EdgeInsets.only(
            left: isSelf ? 4 : 0,
            right: isSelf ? 0 : 4,
            bottom: 4,
          ),
          // The avatar swallows no gestures: it has no onTap of its own.
          child: IgnorePointer(
            child: N42Avatar(
              imageUrl: avatarUrl,
              name: avatarName?.isNotEmpty == true ? avatarName : '?',
              size: AppDimensions.avatarSizeChat,
              borderRadius: AppDimensions.radiusL,
            ),
          ),
        ),
      ),
    );
  }

  /// 无气泡内容（用于图片/视频消息）
  Widget _buildNoBubbleContent() {
    // 如果外部没有设置 onTap 和 onLongPress，直接返回 child
    // 这样让 child 内部的手势可以正常响应（如红包、转账消息）
    if (onTap == null && onLongPress == null) {
      return child;
    }

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      onSecondaryTap: onLongPress,
      behavior: HitTestBehavior.translucent, // 允许子组件也响应点击
      child: child,
    );
  }

  Widget _buildBubble(BuildContext context, bool isDark) {
    final bgColor =
        bubbleColor ??
        (isSelf
            ? AppColors.selfBubble(isDark)
            : ChatColors.of(context).bubbleOther);

    // The corner next to the avatar is tight only on the first bubble.
    const round = Radius.circular(AppDimensions.radiusL);
    const tight = Radius.circular(AppDimensions.radiusS);
    final borderRadius = BorderRadius.only(
      topLeft: !isSelf && !isGrouped ? tight : round,
      topRight: isSelf && !isGrouped ? tight : round,
      bottomLeft: round,
      bottomRight: round,
    );

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      onSecondaryTap: onLongPress,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: bgColor, borderRadius: borderRadius),
        child: child,
      ),
    );
  }

  Widget _buildSendingIndicator(BuildContext context) {
    return Semantics(
      label: A11yL10n.of(context).sending,
      child: SizedBox(
        width: 14,
        height: 14,
        child: CircularProgressIndicator(
          strokeWidth: 1.5,
          valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryOf(context)),
        ),
      ),
    );
  }

  Widget _buildFailedIndicator(BuildContext context) {
    return Semantics(
      button: true,
      label: A11yL10n.of(context).failedToSendTapResend,
      excludeSemantics: true,
      child: IconButton(
        tooltip: S.of(context)?.chatMessageFailed ?? 'Not sent. Tap to retry.',
        onPressed: onResend,
        constraints: const BoxConstraints(
          minWidth: AppDimensions.buttonHeight,
          minHeight: AppDimensions.buttonHeight,
        ),
        icon: Icon(
          Icons.error_outline,
          color: Theme.of(context).colorScheme.error,
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
