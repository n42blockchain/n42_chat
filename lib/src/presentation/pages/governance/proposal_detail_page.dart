import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../domain/entities/governance/proposal_entity.dart';
import '../../../domain/entities/governance/vote_entity.dart';
import '../../blocs/governance/governance_bloc.dart';
import '../../blocs/governance/governance_event.dart';
import '../../blocs/governance/governance_state.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/community/community_parts.dart';
import '../../widgets/governance/vote_progress_bar.dart';
import 'governance_parts.dart';
import '../../../core/theme/app_dimensions.dart';

import '../../../core/theme/chat_card_decoration.dart';

/// Page displaying detailed information about a single governance proposal.
///
/// Shows:
/// - Proposal title, body, and author
/// - Vote progress bars for each choice
/// - Choice selection for voting (radio buttons for single choice)
/// - "Cast Vote" button with confirmation
/// - List of recent votes
/// - Time remaining indicator
class ProposalDetailPage extends StatefulWidget {
  final String proposalId;
  final String spaceId;

  const ProposalDetailPage({
    super.key,
    required this.proposalId,
    required this.spaceId,
  });

  @override
  State<ProposalDetailPage> createState() => _ProposalDetailPageState();
}

class _ProposalDetailPageState extends State<ProposalDetailPage> {
  int? _selectedChoice;
  bool _isLoadingDetail = false;

  /// Why the last load failed; null while loading or loaded.
  String? _loadError;
  bool _voteInFlight = false;

  /// True while the vote confirm dialog is open (blocks a second dialog).
  bool _confirmOpen = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _isLoadingDetail = true;
    _loadError = null;
    context.read<GovernanceBloc>().add(
      GovernanceLoadProposalDetail(widget.proposalId),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: const N42AppBar(title: 'Proposal'),
      body: BlocConsumer<GovernanceBloc, GovernanceState>(
        listenWhen: (previous, current) =>
            previous.status != current.status ||
            previous.selectedProposal != current.selectedProposal,
        listener: (context, state) {
          final matchesCurrentProposal =
              state.selectedProposal?.id == widget.proposalId;

          if (_isLoadingDetail &&
              state.status == GovernanceStatus.loaded &&
              matchesCurrentProposal) {
            if (mounted) {
              setState(() => _isLoadingDetail = false);
            }
          }

          if (_voteInFlight &&
              state.status == GovernanceStatus.voted &&
              matchesCurrentProposal) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Vote submitted successfully!')),
            );
            setState(() {
              _voteInFlight = false;
              _selectedChoice = null;
            });
          } else if (state.status == GovernanceStatus.error &&
              (_voteInFlight || _isLoadingDetail)) {
            final wasVoting = _voteInFlight;
            // A failed first load has its own full-page state.
            if (state.errorMessage != null &&
                (wasVoting || matchesCurrentProposal)) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.errorMessage!),
                  backgroundColor: AppColors.errorFill,
                ),
              );
            }
            if (mounted) {
              setState(() {
                _voteInFlight = false;
                if (!wasVoting) {
                  _isLoadingDetail = false;
                  _loadError = state.errorMessage ?? '';
                }
              });
            }
          }
        },
        builder: (context, state) {
          final proposal = state.selectedProposal?.id == widget.proposalId
              ? state.selectedProposal
              : null;

          if (_isLoadingDetail && proposal == null) {
            return const CommunityListSkeleton(leading: false);
          }

          if (proposal == null) {
            final reason = _loadError;
            if (reason != null) {
              return CommunityErrorState(
                reason: reason.isEmpty ? null : reason,
                onRetry: () => setState(_load),
              );
            }
            return const N42EmptyState(
              icon: Icons.how_to_vote_outlined,
              iconSize: 56,
              title: 'Proposal not found',
            );
          }

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimensions.spacing,
                    AppDimensions.spacingS,
                    AppDimensions.spacing,
                    AppDimensions.spacingM,
                  ),
                  children: [
                    _buildHeader(proposal),
                    _buildVoteResults(proposal),
                    if (proposal.isActive) _buildVotingSection(proposal),
                    if (proposal.body.isNotEmpty)
                      GovernanceCard(
                        title:
                            S.of(context)?.spacesDescription ?? 'Description',
                        child: Text(
                          proposal.body,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: context.textSecondary,
                          ),
                        ),
                      ),
                    if (state.votes.isNotEmpty)
                      _buildRecentVotes(state.votes, proposal),
                  ],
                ),
              ),
              if (proposal.isActive)
                CommunityBottomBar(
                  child: N42Button.primary(
                    text: 'Cast Vote',
                    size: N42ButtonSize.large,
                    // The whole request counts as in flight, not only the
                    // bloc's voting state, so a vote is never sent twice.
                    isLoading: _voteInFlight,
                    onPressed: _selectedChoice != null && !_voteInFlight
                        ? () => _castVote(proposal)
                        : null,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader(ProposalEntity proposal) {
    final note = AppTextStyles.bodySmall.copyWith(color: context.textSecondary);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.spacing),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ProposalStateTag(proposal.state),
              const SizedBox(width: AppDimensions.spacingS),
              Expanded(
                child: Text(
                  proposalTimeText(context, proposal),
                  textAlign: TextAlign.end,
                  style: note,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spacingM),
          Text(
            proposal.title,
            style: AppTextStyles.headlineLarge.copyWith(
              color: context.textPrimary,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingS),
          Text(
            'by ${shortenAddress(proposal.author)} · '
            '${proposal.votesCount} votes',
            style: note,
          ),
        ],
      ),
    );
  }

  Widget _buildVoteResults(ProposalEntity proposal) {
    final best = proposal.scores.values.fold(0.0, math.max);
    return GovernanceCard(
      title: 'Results',
      trailing: Text(
        '${proposal.scoresTotal.toStringAsFixed(0)} total VP',
        style: AppTextStyles.bodySmall.copyWith(color: context.textSecondary),
      ),
      child: Column(
        children: [
          for (final (index, choice) in proposal.choices.indexed)
            VoteProgressBar(
              choiceName: choice,
              voteCount: proposal.scores[choice] ?? 0,
              totalVotes: proposal.scoresTotal,
              // Without any voting power nothing leads.
              isWinner: best > 0 && proposal.scores[choice] == best,
              isSelected: index + 1 == _selectedChoice,
            ),
        ],
      ),
    );
  }

  Widget _buildVotingSection(ProposalEntity proposal) {
    return GovernanceCard(
      title: 'Cast Your Vote',
      child: IgnorePointer(
        ignoring: _voteInFlight,
        child: RadioGroup<int>(
          groupValue: _selectedChoice ?? -1,
          onChanged: (value) => setState(() => _selectedChoice = value),
          child: CommunityTileTheme(
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                children: [
                  // Snapshot uses 1-based choice index
                  for (final (index, choice) in proposal.choices.indexed)
                    ListTile(
                      leading: Radio<int>(value: index + 1),
                      title: Text(choice),
                      contentPadding: EdgeInsets.zero,
                      onTap: _voteInFlight
                          ? null
                          : () => setState(() => _selectedChoice = index + 1),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _castVote(ProposalEntity proposal) {
    final choice = _selectedChoice;
    if (choice == null || _confirmOpen || _voteInFlight) return;

    // Show confirmation dialog
    _confirmOpen = true;
    showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
        ),
        title: const Text('Confirm Vote'),
        content: Text(
          'Vote for "${proposal.choices[choice - 1]}"?\n\n'
          'This action requires a wallet signature and cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(S.of(ctx)?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(S.of(ctx)?.commonConfirm ?? 'Confirm'),
          ),
        ],
      ),
    ).then((confirmed) {
      _confirmOpen = false;
      if (confirmed == true && mounted) {
        setState(() => _voteInFlight = true);
        context.read<GovernanceBloc>().add(
          GovernanceCastVote(
            spaceId: widget.spaceId,
            proposalId: proposal.id,
            choice: choice,
          ),
        );
      }
    });
  }

  Widget _buildRecentVotes(List<VoteEntity> votes, ProposalEntity proposal) {
    return GovernanceCard(
      title: 'Recent Votes (${votes.length})',
      child: Column(
        children: [
          for (final vote in votes.take(20))
            Padding(
              padding: const EdgeInsets.symmetric(
                vertical: AppDimensions.spacingS,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _resolveChoiceName(vote.choice, proposal),
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: context.textPrimary,
                          ),
                        ),
                        Text(
                          shortenAddress(vote.voter),
                          style: AppTextStyles.bodySmall.copyWith(
                            color: context.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppDimensions.spacingM),
                  Text(
                    '${_exactPower(vote.votingPower)} VP',
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: context.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _exactPower(double power) =>
      power.toStringAsFixed(power == power.roundToDouble() ? 0 : 2);

  String _resolveChoiceName(Object choice, ProposalEntity proposal) {
    if (choice is int && choice >= 1 && choice <= proposal.choices.length) {
      return proposal.choices[choice - 1];
    }
    return choice.toString();
  }
}
