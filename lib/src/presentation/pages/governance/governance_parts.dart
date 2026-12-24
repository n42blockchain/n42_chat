import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/theme/chat_colors.dart';
import '../../../domain/entities/governance/proposal_entity.dart';

/// State of a proposal as an icon and a word.
class ProposalStateTag extends StatelessWidget {
  const ProposalStateTag(this.state, {super.key});

  final ProposalState state;

  @override
  Widget build(BuildContext context) {
    final active = state == ProposalState.active;
    final (icon, label) = switch (state) {
      ProposalState.active => (
        Icons.how_to_vote_outlined,
        S.of(context)?.ui3RedPacketActive ?? 'Active',
      ),
      ProposalState.pending => (Icons.schedule, 'Pending'),
      ProposalState.closed => (Icons.lock_outline, 'Closed'),
      ProposalState.executed => (Icons.check_circle_outline, 'Executed'),
    };
    final color = active
        ? AppColors.primaryOnTintOf(context)
        : context.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spacingS,
        vertical: AppDimensions.spacingXS,
      ),
      decoration: BoxDecoration(
        color: active
            ? ChatColors.of(context).brandTintSoft(AppColors.primaryOf(context))
            : AppColors.disabledBgOf(context.isDarkMode),
        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: AppDimensions.iconSizeXSmall, color: color),
          const SizedBox(width: AppDimensions.spacingXS),
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// The time that matters now: the start while pending, then what is left.
String proposalTimeText(BuildContext context, ProposalEntity proposal) {
  final l10n = S.of(context);
  if (proposal.state == ProposalState.pending) {
    return '${l10n?.ui3ExportStart ?? 'Start'} '
        '${formatProposalTime(proposal.startTime)}';
  }
  if (proposal.state != ProposalState.active || proposal.hasEnded) {
    return l10n?.chatEnded ?? 'Ended';
  }
  final remaining = proposal.timeRemaining;
  if (remaining.inDays > 0) return '${remaining.inDays}d left';
  if (remaining.inHours > 0) return '${remaining.inHours}h left';
  if (remaining.inMinutes > 0) return '${remaining.inMinutes}m left';
  return 'Ending soon';
}

String formatProposalTime(DateTime time) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${time.year}-${two(time.month)}-${two(time.day)} '
      '${two(time.hour)}:${two(time.minute)}';
}

String shortenAddress(String address) => address.length <= 12
    ? address
    : '${address.substring(0, 6)}...${address.substring(address.length - 4)}';

/// A titled card of a governance page.
class GovernanceCard extends StatelessWidget {
  const GovernanceCard({
    super.key,
    this.title,
    this.trailing,
    required this.child,
  });

  final String? title;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppDimensions.spacingM),
      padding: const EdgeInsets.all(AppDimensions.spacing),
      decoration: chatCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    title!,
                    style: AppTextStyles.headlineSmall.copyWith(
                      color: context.textPrimary,
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: AppDimensions.spacingM),
          ],
          child,
        ],
      ),
    );
  }
}
