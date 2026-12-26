import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';

import '../../../core/extensions/context_extension.dart';
import '../../widgets/common/common_widgets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/theme/chat_colors.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../../core/theme/app_icons.dart';
import '../../../data/models/social/social_similarity_model.dart';
import '../../blocs/social/social_graph_bloc.dart';
import '../../blocs/social/social_graph_event.dart';
import '../../blocs/social/social_graph_state.dart';

import '../../../core/theme/chat_card_decoration.dart';

/// Detail page showing the similarity breakdown between two on-chain addresses.
///
/// Layout:
/// 1. Two user address cards side by side
/// 2. Circular similarity score indicator
/// 3. Dimension breakdown with individual progress bars
/// 4. Lists of common items (tokens, NFTs, chains)
class UserSimilarityPage extends StatefulWidget {
  /// First address (typically the current user).
  final String addressA;

  /// Second address (the compared user).
  final String addressB;

  /// Optional display name for address A.
  final String? displayNameA;

  /// Optional display name for address B.
  final String? displayNameB;

  const UserSimilarityPage({
    super.key,
    required this.addressA,
    required this.addressB,
    this.displayNameA,
    this.displayNameB,
  });

  @override
  State<UserSimilarityPage> createState() => _UserSimilarityPageState();
}

class _UserSimilarityPageState extends State<UserSimilarityPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    context.read<SocialGraphBloc>().add(
      SocialGraphCalculateSimilarity(widget.addressA, widget.addressB),
    );

    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: AppBar(
        scrolledUnderElevation: 0,
        title: Text(S.of(context)?.ui3Similarity ?? 'Similarity'),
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
          final similarity = _currentSimilarity(state);

          if (state.isSimilarityLoading ||
              (similarity == null &&
                  state.similarityStatus != SocialGraphStatus.error)) {
            return Center(
              child: CircularProgressIndicator(
                color: AppColors.primaryOf(context),
              ),
            );
          }

          if (state.hasSimilarityError) {
            return _buildError(
              state.similarityErrorMessage ??
                  S.of(context)?.qrcodeUnknownError ??
                  'Unknown error',
            );
          }

          final resolvedSimilarity = similarity!;
          final score = resolvedSimilarity.totalScore;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppDimensions.spacing),
            child: Column(
              children: [
                // Two address cards
                _buildAddressRow(isDark),

                const SizedBox(height: AppDimensions.spacingXL),

                // Circular similarity score
                _buildScoreIndicator(score, isDark),

                const SizedBox(height: AppDimensions.spacingXL),

                // Dimension breakdown
                _buildBreakdownSection(resolvedSimilarity, isDark),

                const SizedBox(height: AppDimensions.spacingXL),

                // Common items
                _buildCommonItemsSection(resolvedSimilarity),

                const SizedBox(height: AppDimensions.spacingXXL),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildAddressRow(bool isDark) {
    return Row(
      children: [
        Expanded(
          child: _buildAddressCard(
            widget.addressA,
            widget.displayNameA,
            isDark,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spacingM,
          ),
          child: Icon(
            Icons.compare_arrows,
            color: context.textSecondary,
            size: 24,
          ),
        ),
        Expanded(
          child: _buildAddressCard(
            widget.addressB,
            widget.displayNameB,
            isDark,
          ),
        ),
      ],
    );
  }

  Widget _buildAddressCard(String address, String? displayName, bool isDark) {
    final color = AppColorPalettes.getAvatarColor(address);
    final label = displayName ?? _shortenAddress(address);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: chatCardDecoration(context),
      child: Column(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Center(
              child: Text(
                address.length >= 4
                    ? address.substring(2, 4).toUpperCase()
                    : '??',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.spacingS),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.3,
              fontWeight: FontWeight.w600,
              color: context.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            _shortenAddress(address),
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
    );
  }

  Widget _buildScoreIndicator(double score, bool isDark) {
    final percent = (score * 100).round();

    return AnimatedBuilder(
      animation: _animController,
      builder: (context, child) {
        final animatedScore = score * _animController.value;
        return SizedBox(
          width: 140,
          height: 140,
          child: CustomPaint(
            painter: _CircularScorePainter(
              score: animatedScore,
              color: _scoreColor(percent),
              trackColor: ChatColors.of(context).meterTrack,
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${(animatedScore * 100).round()}%',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 32,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      // Orange score text is 2.2:1; use a readable shade.
                      color: ChatContrast.onTint(
                        _scoreColor(percent),
                        [context.pageBackground],
                        dark: isDark,
                        alpha: 0,
                      ),
                    ),
                  ),
                  Text(
                    S.of(context)?.ui3Similarity ?? 'Similarity',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.3,
                      color: context.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBreakdownSection(SocialSimilarityModel similarity, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacing),
      decoration: chatCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            S.of(context)?.ui3Breakdown ?? 'Breakdown',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              height: 1.3,
              fontWeight: FontWeight.w600,
              color: context.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          _buildDimensionBar(
            S.of(context)?.ui3TokenHoldings ?? 'Token Holdings',
            similarity.tokenOverlap,
            '43%',
            isDark,
          ),
          const SizedBox(height: 10),
          _buildDimensionBar(
            S.of(context)?.ui3NftCollections ?? 'NFT Collections',
            similarity.nftOverlap,
            '36%',
            isDark,
          ),
          const SizedBox(height: 10),
          _buildDimensionBar(
            S.of(context)?.ui3ChainUsage ?? 'Chain Usage',
            similarity.chainUsage,
            '21%',
            isDark,
          ),
          if (similarity.transactionInteraction > 0) ...[
            const SizedBox(height: 10),
            _buildDimensionBar(
              S.of(context)?.ui3Transactions ?? 'Transactions',
              similarity.transactionInteraction,
              S.of(context)?.ui3NotWeighted ?? 'Not weighted',
              isDark,
            ),
          ],
          if (similarity.daoMembership > 0) ...[
            const SizedBox(height: 10),
            _buildDimensionBar(
              S.of(context)?.ui3DaoMembership ?? 'DAO Membership',
              similarity.daoMembership,
              S.of(context)?.ui3NotWeighted ?? 'Not weighted',
              isDark,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDimensionBar(
    String label,
    double value,
    String weight,
    bool isDark,
  ) {
    final percent = (value * 100).round();
    final color = _scoreColor(percent);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.3,
                  color: context.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: AppDimensions.spacingS),
            Text(
              S.of(context)?.ui3PercentWithWeight(percent, weight) ??
                  '$percent% (weight: $weight)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                height: 1.3,
                color: context.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.spacingXS),
        AnimatedBuilder(
          animation: _animController,
          builder: (context, child) {
            return ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: value * _animController.value,
                backgroundColor: ChatColors.of(context).meterTrack,
                valueColor: AlwaysStoppedAnimation<Color>(color),
                minHeight: 6,
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildCommonItemsSection(SocialSimilarityModel similarity) {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacing),
      decoration: chatCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            S.of(context)?.ui3CommonOnChainActivity ??
                'Common On-Chain Activity',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              height: 1.3,
              fontWeight: FontWeight.w600,
              color: context.textPrimary,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingM),
          _buildCommonItemRow(
            Icons.token_outlined,
            S.of(context)?.ui3SharedTokens ?? 'Shared Tokens',
            _formatCommonItems(
              similarity.commonTokens,
              emptyLabel:
                  S.of(context)?.ui3NoSharedTokens ?? 'No shared tokens found',
            ),
          ),
          const SizedBox(height: AppDimensions.spacing),
          _buildCommonItemRow(
            Icons.collections_outlined,
            S.of(context)?.ui3SharedNftCollections ?? 'Shared NFT Collections',
            _formatCommonItems(
              similarity.commonNftCollections,
              emptyLabel:
                  S.of(context)?.ui3NoSharedNftCollections ??
                  'No shared NFT collections found',
            ),
          ),
          const SizedBox(height: AppDimensions.spacing),
          _buildCommonItemRow(
            Icons.link,
            S.of(context)?.ui3SharedChains ?? 'Shared Chains',
            _formatCommonItems(
              similarity.commonChains,
              emptyLabel:
                  S.of(context)?.ui3NoSharedChains ?? 'No shared chains found',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommonItemRow(IconData icon, String title, String subtitle) {
    return Row(
      children: [
        Icon(icon, size: 24, color: context.textSecondary),
        const SizedBox(width: AppDimensions.spacingM),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.3,
                  fontWeight: FontWeight.w500,
                  color: context.textPrimary,
                ),
              ),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: context.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildError(String message) {
    return N42EmptyState.error(
      title:
          S.of(context)?.ui3SimilarityFailed ??
          'Failed to calculate similarity',
      description: message,
      buttonText: S.of(context)?.commonRetry ?? 'Retry',
      onButtonPressed: () => context.read<SocialGraphBloc>().add(
        SocialGraphCalculateSimilarity(widget.addressA, widget.addressB),
      ),
    );
  }

  Color _scoreColor(int percent) {
    if (percent >= 60) return AppColors.primaryOf(context);
    if (percent >= 30) return AppColors.warning;
    return context.textSecondary;
  }

  String _shortenAddress(String addr) {
    if (addr.length <= 10) return addr;
    return '${addr.substring(0, 6)}...${addr.substring(addr.length - 4)}';
  }

  SocialSimilarityModel? _currentSimilarity(SocialGraphState state) {
    final similarity = state.similarity;
    if (similarity == null) return null;

    final addressA = widget.addressA.toLowerCase();
    final addressB = widget.addressB.toLowerCase();
    final resultA = similarity.addressA.toLowerCase();
    final resultB = similarity.addressB.toLowerCase();

    if ((resultA == addressA && resultB == addressB) ||
        (resultA == addressB && resultB == addressA)) {
      return similarity;
    }

    return null;
  }

  String _formatCommonItems(List<String> items, {required String emptyLabel}) {
    if (items.isEmpty) {
      return emptyLabel;
    }

    final normalizedItems = items
        .where((item) => item.trim().isNotEmpty)
        .map((item) => item.trim())
        .toList(growable: false);
    if (normalizedItems.isEmpty) {
      return emptyLabel;
    }

    const maxPreviewItems = 3;
    final previewItems = normalizedItems.take(maxPreviewItems).join(', ');
    final remaining = normalizedItems.length - maxPreviewItems;
    if (remaining > 0) {
      return S.of(context)?.ui3ItemsAndMore(previewItems, remaining) ??
          '$previewItems +$remaining more';
    }
    return previewItems;
  }
}

/// Circular progress painter for the similarity score.
class _CircularScorePainter extends CustomPainter {
  final double score;
  final Color color;
  final Color trackColor;

  _CircularScorePainter({
    required this.score,
    required this.color,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;
    const strokeWidth = 8.0;

    // Background track
    final bgPaint = Paint()
      ..color = trackColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, bgPaint);

    // Score arc
    final arcPaint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final sweepAngle = 2 * pi * score;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      sweepAngle,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CircularScorePainter oldDelegate) {
    return oldDelegate.score != score ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor;
  }
}
