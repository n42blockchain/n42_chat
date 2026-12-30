import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/red_packet_service.dart';
import '../../../domain/entities/red_packet_entity.dart';
import '../../../domain/repositories/message_repository.dart';
import '../../../domain/repositories/contact_repository.dart';
import '../../../integration/wallet_bridge.dart';
import '../../../n42_chat.dart';
import '../../blocs/transfer/transfer_bloc.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/chat/contact_card_select_sheet.dart';
import '../transfer/receive_page.dart';
import '../transfer/transfer_page.dart';
import '../red_packet/send_red_packet_page.dart';
import 'n42_bean_page.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_colors.dart';
import '../../widgets/common/me_style_widgets.dart';

/// 服务页面
class ServicesPage extends StatelessWidget {
  const ServicesPage({super.key});

  Future<void> _openTransfer(BuildContext context) async {
    final l10n = S.of(context);
    final isDark = context.isDarkMode;
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ContactCardSelectSheet(
        isDark: isDark,
        selectContactText: l10n?.chatSelectContact ?? 'Select Contact',
        searchContactHintText: l10n?.chatSearchContactHint ?? 'Search contacts',
        noContactsFoundText:
            l10n?.contactNoContactsFound ?? 'No contacts found',
      ),
    );

    if (result == null || !context.mounted) {
      return;
    }

    final targetUserId = result['id'] as String?;
    final fallbackName = result['name'] as String?;
    if (targetUserId == null || targetUserId.isEmpty) {
      return;
    }

    try {
      final contactRepository = getIt<IContactRepository>();
      final roomId = await contactRepository.startDirectChat(targetUserId);
      final contact = await contactRepository.getContactById(targetUserId);

      if (!context.mounted) {
        return;
      }

      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => BlocProvider(
            create: (_) => getIt<TransferBloc>(),
            child: TransferPage(
              roomId: roomId,
              recipientAddress: contact?.walletAddress,
              recipientName:
                  contact?.effectiveDisplayName ?? fallbackName ?? targetUserId,
            ),
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n?.blocTransferFailed ?? 'Transfer failed')),
      );
    }
  }

  Future<void> _openRedPacket(BuildContext context) async {
    final l10n = S.of(context);
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ContactCardSelectSheet(
        isDark: context.isDarkMode,
        selectContactText: l10n?.chatSelectContact ?? 'Select Contact',
        searchContactHintText: l10n?.chatSearchContactHint ?? 'Search contacts',
        noContactsFoundText:
            l10n?.contactNoContactsFound ?? 'No contacts found',
      ),
    );
    if (result == null || !context.mounted) return;

    final userId = result['id'] as String?;
    final receiverName = result['name'] as String? ?? userId ?? '';
    if (userId == null || userId.isEmpty) return;

    try {
      final contactRepository = getIt<IContactRepository>();
      final roomId = await contactRepository.startDirectChat(userId);
      if (!context.mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => SendRedPacketPage(
            receiverName: receiverName,
            onSend: (amount, token, greeting, count, isLucky) => _sendRedPacket(
              roomId: roomId,
              amount: amount,
              token: token,
              greeting: greeting,
              count: count,
              isLucky: isLucky,
            ),
          ),
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n?.ui3UnableToOpenChat ??
                'Unable to open a chat for this contact',
          ),
        ),
      );
    }
  }

  Future<bool> _sendRedPacket({
    required String roomId,
    required String amount,
    required String token,
    required String greeting,
    required int count,
    required bool isLucky,
  }) async {
    final amountValue = double.tryParse(amount) ?? 0;
    if (amountValue <= 0) return false;

    final wallet = getIt<IWalletBridge>();
    try {
      final balance = double.tryParse(await wallet.getBalance(token)) ?? 0;
      if (balance < amountValue) return false;
    } catch (_) {
      // Some host bridges cannot expose a read balance. Creation/send still
      // uses the same local red-packet service as the in-chat flow.
    }

    final messages = getIt<IMessageRepository>();
    final senderId = await messages.getCurrentUserId() ?? '';
    final senderName = N42Chat.currentUser?.displayName ?? senderId;
    final packet = await getIt<IRedPacketService>().createRedPacket(
      roomId: roomId,
      totalAmount: amountValue,
      totalCount: count,
      token: token,
      type: isLucky ? RedPacketType.lucky : RedPacketType.normal,
      greeting: greeting,
      senderId: senderId,
      senderName: senderName,
    );
    final eventId = await messages.sendCustomMessage(
      roomId,
      msgType: 'n42.red_packet',
      content: greeting,
      additionalData: {
        'amount': amount,
        'token': token,
        'status': 'pending',
        'red_packet_id': packet.id,
      },
    );
    return eventId != null;
  }

  @override
  Widget build(BuildContext context) {
    final primary = AppColors.primaryOf(context);
    final textColor = context.textPrimary;

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(title: S.of(context)?.profileServices ?? 'Services'),
      body: ListView(
        padding: mePagePadding,
        children: [
          meGroupCard(
            context,
            children: [
              GridView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  vertical: AppDimensions.spacingM,
                ),
                // Row height follows the text scale; a fixed aspect ratio
                // overflowed the label at 320pt width and 130% text size.
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: AppDimensions.spacingS,
                  crossAxisSpacing: AppDimensions.spacingS,
                  mainAxisExtent:
                      76 + MediaQuery.textScalerOf(context).scale(18) * 2,
                ),
                children: [
                  _buildServiceItem(
                    context,
                    icon: Icons.monetization_on_outlined,
                    color: primary,
                    label: S.of(context)?.profileN42Bean ?? 'N42 Bean',
                    textColor: textColor,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const N42BeanPage(),
                        ),
                      );
                    },
                  ),
                  _buildServiceItem(
                    context,
                    icon: Icons.swap_horiz,
                    color: primary,
                    label: S.of(context)?.commonTransfer ?? 'Transfer',
                    textColor: textColor,
                    onTap: () => _openTransfer(context),
                  ),
                  _buildServiceItem(
                    context,
                    icon: Icons.card_giftcard,
                    color: primary,
                    label: S.of(context)?.profileRedPacket ?? 'Red Packet',
                    textColor: textColor,
                    onTap: () => _openRedPacket(context),
                  ),
                  _buildServiceItem(
                    context,
                    icon: Icons.qr_code,
                    color: primary,
                    label: S.of(context)?.commonPayment ?? 'Payment',
                    textColor: textColor,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => BlocProvider(
                            create: (_) => getIt<TransferBloc>(),
                            child: const ReceivePage(),
                          ),
                        ),
                      );
                    },
                  ),
                  _buildServiceItem(
                    context,
                    icon: Icons.account_balance_wallet_outlined,
                    color: primary,
                    label: S.of(context)?.profileWallet ?? 'Wallet',
                    textColor: textColor,
                    onTap: () {
                      if (N42Chat.invokeOpenWallet()) return;
                      // 宿主未注册 handler（例如 chat 独立运行时），降级为信息提示
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            S.of(context)?.ui3WalletManagedInMainApp ??
                                'Wallet is managed in the main app',
                          ),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                  ),
                  _buildServiceItem(
                    context,
                    icon: Icons.credit_card,
                    color: primary,
                    label: S.of(context)?.profileCardPack ?? 'Card Pack',
                    textColor: textColor,
                    onTap: () {
                      if (N42Chat.invokeOpenCardPack()) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            S.of(context)?.ui3CardPackRequiresMainApp ??
                                'Card Pack is managed in the main app',
                          ),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildServiceItem(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String label,
    required Color textColor,
    VoidCallback? onTap,
  }) {
    // InkWell (not GestureDetector): whole cell is the hit area and the
    // press shows a ripple.
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppDimensions.radiusL),
      child: Column(
        children: [
          const SizedBox(height: AppDimensions.spacingS),
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: ChatColors.of(context).brandTintSoft(color),
              borderRadius: BorderRadius.circular(AppDimensions.radiusL),
            ),
            child: Icon(icon, color: color, size: AppDimensions.iconSize),
          ),
          const SizedBox(height: AppDimensions.spacingS),
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(color: textColor),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
