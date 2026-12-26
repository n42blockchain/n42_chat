import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';

import '../../../core/extensions/context_extension.dart';
import '../../widgets/common/common_widgets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/theme/app_icons.dart';
import '../../../domain/entities/social/social_recommendation.dart';
import '../../blocs/social/social_graph_bloc.dart';
import '../../blocs/social/social_graph_event.dart';
import '../../blocs/social/social_graph_state.dart';
import '../../widgets/social/similarity_card.dart';
import '../../widgets/social/social_graph_visualization.dart';
import 'user_similarity_page.dart';

import '../../../core/theme/chat_card_decoration.dart';

/// Full-screen page showing the on-chain social graph.
///
/// Layout (top to bottom):
/// 1. AppBar: "Social Graph"
/// 2. User profile card (address, ENS, portfolio, chains)
/// 3. Graph visualization (compact, interactive)
/// 4. "Recommended Connections" list
///
/// Supports pull-to-refresh, loading, empty, and error states.
class SocialGraphPage extends StatefulWidget {
  /// The wallet address to display the social graph for.
  final String address;

  /// Called when a recommendation's "Connect" button is pressed.
  final ValueChanged<String>? onConnect;

  const SocialGraphPage({super.key, required this.address, this.onConnect});

  @override
  State<SocialGraphPage> createState() => _SocialGraphPageState();
}

class _SocialGraphPageState extends State<SocialGraphPage> {
  int _selectedNodeIndex = -1;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    final bloc = context.read<SocialGraphBloc>();
    bloc.add(SocialGraphLoadProfile(widget.address));
    bloc.add(SocialGraphLoadRecommendations(widget.address));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: AppBar(
        scrolledUnderElevation: 0,
        title: Text(S.of(context)?.ui3SocialGraph ?? 'Social Graph'),
        backgroundColor: context.navBarColor,
        foregroundColor: context.textPrimary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(AppIcons.back, size: 20),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: BlocBuilder<SocialGraphBloc, SocialGraphState>(
        builder: (context, state) {
          return RefreshIndicator(
            color: AppColors.primaryOf(context),
            onRefresh: () async => _loadData(),
            child: _buildBody(context, state),
          );
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context, SocialGraphState state) {
    if (state.profile == null &&
        state.recommendations.isEmpty &&
        state.hasProfileError &&
        state.hasRecommendationsError) {
      return _buildErrorState(
        state.recommendationsErrorMessage ??
            state.profileErrorMessage ??
            S.of(context)?.qrcodeUnknownError ??
            'Unknown error',
      );
    }

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        // Profile card
        SliverToBoxAdapter(child: _buildProfileCard(state)),

        // Graph visualization (if there are recommendations)
        if (state.recommendations.isNotEmpty)
          SliverToBoxAdapter(child: _buildGraphSection(state)),

        // Section header
        SliverToBoxAdapter(
          child: _buildSectionHeader(
            S.of(context)?.ui3RecommendedConnections ??
                'Recommended Connections',
          ),
        ),

        // Content
        if (state.isRecommendationsLoading && state.recommendations.isEmpty)
          SliverFillRemaining(
            child: Center(
              child: CircularProgressIndicator(
                color: AppColors.primaryOf(context),
              ),
            ),
          )
        else if (state.hasRecommendationsError && state.recommendations.isEmpty)
          SliverFillRemaining(
            child: _buildErrorState(
              state.recommendationsErrorMessage ??
                  S.of(context)?.qrcodeUnknownError ??
                  'Unknown error',
            ),
          )
        else if (state.recommendations.isEmpty)
          SliverFillRemaining(child: _buildEmptyState())
        else
          SliverList(
            delegate: SliverChildBuilderDelegate((context, index) {
              final rec = state.recommendations[index];
              return SimilarityCard(
                recommendation: rec,
                onTap: () => _onRecommendationTapped(rec),
                onConnect: widget.onConnect != null
                    ? () => widget.onConnect!(rec.profile.address)
                    : null,
              );
            }, childCount: state.recommendations.length),
          ),

        // Bottom padding
        const SliverToBoxAdapter(
          child: SizedBox(height: AppDimensions.spacingXL),
        ),
      ],
    );
  }

  Widget _buildProfileCard(SocialGraphState state) {
    final profile = state.profile;
    return Container(
      margin: const EdgeInsets.all(AppDimensions.spacing),
      padding: const EdgeInsets.all(AppDimensions.spacing),
      decoration: chatCardDecoration(context),
      child: profile == null
          ? state.hasProfileError
                ? _buildProfileError()
                : _buildProfileSkeleton()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Address row
                Row(
                  children: [
                    _buildProfileAvatar(profile.address),
                    const SizedBox(width: AppDimensions.spacingM),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 17,
                              height: 1.3,
                              fontWeight: FontWeight.w600,
                              color: context.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _shortenAddress(profile.address),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.3,
                              color: context.textSecondary,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Stats row
                Row(
                  children: [
                    _buildStat(
                      S.of(context)?.ui3Portfolio ?? 'Portfolio',
                      '\$${_formatValue(profile.portfolioValueUsd)}',
                    ),
                    _buildStatDivider(),
                    _buildStat(
                      S.of(context)?.ui3Chains ?? 'Chains',
                      '${profile.chains.length}',
                    ),
                    _buildStatDivider(),
                    _buildStat(
                      S.of(context)?.ui3Tokens ?? 'Tokens',
                      '${profile.tokenCount}',
                    ),
                    _buildStatDivider(),
                    _buildStat('NFTs', '${profile.nftCount}'),
                  ],
                ),

                // Chain badges
                if (profile.chains.isNotEmpty) ...[
                  const SizedBox(height: AppDimensions.spacingM),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: profile.chains.take(8).map((chain) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppDimensions.spacingS,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryOf(context)
                              .withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(
                            AppDimensions.radiusM,
                          ),
                        ),
                        child: Text(
                          chain.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.3,
                            fontWeight: FontWeight.w500,
                            color: AppColors.primaryOnTintOf(context),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
    );
  }

  Widget _buildProfileAvatar(String address) {
    final color = AppColorPalettes.getAvatarColor(address);
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Center(
        child: Text(
          address.length >= 4 ? address.substring(2, 4).toUpperCase() : '??',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildProfileSkeleton() {
    final fill = AppColors.disabledBgOf(context.isDarkMode);
    Widget bar(double width) => Container(
      width: width,
      height: 14,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
    );
    return Row(
      children: [
        CircleAvatar(radius: 24, backgroundColor: fill),
        const SizedBox(width: AppDimensions.spacingM),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            bar(140),
            const SizedBox(height: AppDimensions.spacingS),
            bar(96),
          ],
        ),
      ],
    );
  }

  Widget _buildProfileError() {
    return Row(
      children: [
        Expanded(
          child: Text(
            S.of(context)?.commonLoadFailed ?? 'Failed to load',
            style: AppTextStyles.bodyMedium.copyWith(
              color: context.textPrimary,
            ),
          ),
        ),
        N42Button.text(
          text: S.of(context)?.commonRetry ?? 'Retry',
          onPressed: _loadData,
        ),
      ],
    );
  }

  Widget _buildStat(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              height: 1.3,
              fontWeight: FontWeight.w600,
              color: context.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              height: 1.3,
              color: context.textSupporting,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatDivider() {
    return Container(width: 1, height: 28, color: context.dividerThin);
  }

  Widget _buildGraphSection(SocialGraphState state) {
    final centerLabel =
        state.profile?.displayName ?? _shortenAddress(widget.address);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppDimensions.spacing),
      height: 260,
      decoration: chatCardDecoration(context),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        child: SocialGraphVisualization(
          centerLabel: centerLabel,
          recommendations: state.recommendations.take(8).toList(),
          selectedIndex: _selectedNodeIndex,
          onNodeTapped: (index) {
            setState(() => _selectedNodeIndex = index);
          },
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 15,
          height: 1.3,
          fontWeight: FontWeight.w600,
          color: context.textPrimary,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return N42EmptyState(
      icon: Icons.people_outline,
      iconSize: 56,
      title: S.of(context)?.ui3NoConnectionsFound ?? 'No connections found',
      description:
          S.of(context)?.ui3ConnectionsHint ??
          'Connections appear as you build on-chain activity',
    );
  }

  Widget _buildErrorState(String message) {
    return N42EmptyState.error(
      title:
          S.of(context)?.ui3SocialGraphLoadFailed ??
          'Failed to load social graph',
      description: message,
      buttonText: S.of(context)?.commonRetry ?? 'Retry',
      onButtonPressed: _loadData,
    );
  }

  void _onRecommendationTapped(SocialRecommendation rec) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: context.read<SocialGraphBloc>(),
          child: UserSimilarityPage(
            addressA: widget.address,
            addressB: rec.profile.address,
            displayNameA: _shortenAddress(widget.address),
            displayNameB: rec.profile.displayName,
          ),
        ),
      ),
    );
  }

  String _shortenAddress(String addr) {
    if (addr.length <= 10) return addr;
    return '${addr.substring(0, 6)}...${addr.substring(addr.length - 4)}';
  }

  String _formatValue(double value) {
    if (value >= 1e6) return '${(value / 1e6).toStringAsFixed(1)}M';
    if (value >= 1e3) return '${(value / 1e3).toStringAsFixed(1)}K';
    return value.toStringAsFixed(2);
  }
}
