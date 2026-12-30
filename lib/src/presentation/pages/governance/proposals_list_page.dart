import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../domain/entities/governance/proposal_entity.dart';
import '../../blocs/governance/governance_bloc.dart';
import '../../blocs/governance/governance_event.dart';
import '../../blocs/governance/governance_state.dart';
import 'create_proposal_page.dart';
import 'proposal_detail_page.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../../l10n/app_localizations.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/community/community_parts.dart';
import 'governance_parts.dart';

/// Page displaying a list of governance proposals for a Snapshot space.
///
/// Features:
/// - Filter chips for proposal states (All, Active, Closed, Pending)
/// - Pull-to-refresh
/// - Infinite scroll pagination
/// - FAB for creating new proposals
/// - Empty state handling
class ProposalsListPage extends StatefulWidget {
  final String spaceId;

  const ProposalsListPage({super.key, required this.spaceId});

  @override
  State<ProposalsListPage> createState() => _ProposalsListPageState();
}

class _ProposalsListPageState extends State<ProposalsListPage> {
  final ScrollController _scrollController = ScrollController();
  ProposalState? _selectedFilter;

  @override
  void initState() {
    super.initState();
    _loadProposals();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _loadProposals() {
    context.read<GovernanceBloc>().add(
      GovernanceLoadProposals(
        spaceId: widget.spaceId,
        filterState: _selectedFilter,
      ),
    );
  }

  void _onScroll() {
    if (_isNearBottom) {
      context.read<GovernanceBloc>().add(
        GovernanceLoadMoreProposals(spaceId: widget.spaceId),
      );
    }
  }

  bool get _isNearBottom {
    if (!_scrollController.hasClients) return false;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.offset;
    return currentScroll >= maxScroll - 200;
  }

  void _onFilterChanged(ProposalState? filter) {
    setState(() => _selectedFilter = filter);
    _loadProposals();
  }

  static const _filters = [
    null,
    ProposalState.active,
    ProposalState.pending,
    ProposalState.closed,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(title: l10n?.a11yGovernance ?? 'Governance'),
      body: Column(
        children: [
          CommunityFilterBar(
            labels: [
              l10n?.commonAll ?? 'All',
              l10n?.ui3RedPacketActive ?? 'Active',
              'Pending',
              'Closed',
            ],
            selectedIndex: _filters.indexOf(_selectedFilter),
            onSelected: (index) => _onFilterChanged(_filters[index]),
          ),
          Expanded(
            child: BlocConsumer<GovernanceBloc, GovernanceState>(
              listenWhen: (previous, current) =>
                  previous.status != current.status &&
                  current.status == GovernanceStatus.error,
              listener: _onError,
              buildWhen: (previous, current) =>
                  previous.status != current.status ||
                  previous.proposals != current.proposals ||
                  previous.isLoadingMoreProposals !=
                      current.isLoadingMoreProposals,
              builder: (context, state) {
                if (state.proposals.isEmpty) {
                  return switch (state.status) {
                    GovernanceStatus.initial || GovernanceStatus.loading =>
                      const CommunityListSkeleton(leading: false),
                    GovernanceStatus.error => CommunityErrorState(
                      reason: state.errorMessage,
                      onRetry: _loadProposals,
                    ),
                    _ => N42EmptyState(
                      icon: Icons.how_to_vote_outlined,
                      iconSize: 56,
                      title: 'No proposals found',
                      description: _selectedFilter != null
                          ? 'Try changing the filter'
                          : 'Create the first proposal for this space',
                    ),
                  };
                }

                return RefreshIndicator(
                  onRefresh: () async => _loadProposals(),
                  color: AppColors.primaryOf(context),
                  child: ListView.builder(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    // The last card stays clear of the floating button.
                    padding: const EdgeInsets.fromLTRB(
                      AppDimensions.spacing,
                      0,
                      AppDimensions.spacing,
                      88,
                    ),
                    itemCount:
                        state.proposals.length +
                        (state.isLoadingMoreProposals ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index >= state.proposals.length) {
                        return const Padding(
                          padding: EdgeInsets.all(AppDimensions.spacing),
                          child: N42Loading(size: AppDimensions.iconSize),
                        );
                      }
                      final proposal = state.proposals[index];
                      return _ProposalCard(
                        proposal: proposal,
                        onTap: () => _navigateToDetail(proposal),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: l10n?.a11yGovernanceCreateProposal ?? 'Create proposal',
        onPressed: _navigateToCreate,
        backgroundColor: AppColors.primaryFillOf(context),
        foregroundColor: Colors.white,
        elevation: 0,
        highlightElevation: 0,
        child: const Icon(Icons.add),
      ),
    );
  }

  /// Without proposals the page itself shows the error; the pages opened
  /// from here report their own.
  void _onError(BuildContext context, GovernanceState state) {
    if (state.proposals.isEmpty ||
        !(ModalRoute.of(context)?.isCurrent ?? true)) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          state.errorMessage ??
              S.of(context)?.commonLoadFailed ??
              'Failed to load',
        ),
        backgroundColor: AppColors.errorFill,
      ),
    );
  }

  void _navigateToDetail(ProposalEntity proposal) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: context.read<GovernanceBloc>(),
          child: ProposalDetailPage(
            proposalId: proposal.id,
            spaceId: widget.spaceId,
          ),
        ),
      ),
    );
  }

  Future<void> _navigateToCreate() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => BlocProvider.value(
          value: context.read<GovernanceBloc>(),
          child: CreateProposalPage(spaceId: widget.spaceId),
        ),
      ),
    );

    if (created == true && mounted) {
      _loadProposals();
    }
  }
}

// ---------------------------------------------------------------------------
// Private widgets
// ---------------------------------------------------------------------------

class _ProposalCard extends StatelessWidget {
  final ProposalEntity proposal;
  final VoidCallback onTap;

  const _ProposalCard({required this.proposal, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final note = AppTextStyles.bodySmall.copyWith(color: context.textSecondary);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.spacingM),
      child: DecoratedBox(
        decoration: chatCardDecoration(context),
        // Ink on a transparent Material so the pressed state shows on the card.
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.spacing),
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
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.headlineSmall.copyWith(
                      color: context.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spacingS),
                  Text(
                    '${shortenAddress(proposal.author)} · '
                    '${proposal.votesCount} votes',
                    style: note,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
