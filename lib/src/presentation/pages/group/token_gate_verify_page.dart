import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../../domain/entities/token_gate_entity.dart';
import '../../blocs/group/group_bloc.dart';
import '../../blocs/group/group_event.dart';
import '../../blocs/group/group_state.dart';
import '../../helpers/bloc_message_helper.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/community/community_parts.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../widgets/common/common_widgets.dart';

/// 代币门控验证页面
///
/// 用户尝试加入带有代币门控的群时显示此页面。
class TokenGateVerifyPage extends StatefulWidget {
  final String roomId;
  final TokenGateConfig config;

  const TokenGateVerifyPage({
    super.key,
    required this.roomId,
    required this.config,
  });

  @override
  State<TokenGateVerifyPage> createState() => _TokenGateVerifyPageState();
}

class _TokenGateVerifyPageState extends State<TokenGateVerifyPage> {
  @override
  void initState() {
    super.initState();
    // 自动开始验证
    context.read<GroupBloc>().add(VerifyTokenGate(widget.roomId));
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(title: s?.tokenGateVerifyTitle ?? 'Token Verification'),
      body: BlocConsumer<GroupBloc, GroupState>(
        listener: (context, state) {
          if (_resultFor(state)?.passed ?? false) {
            Navigator.of(context).pop(true);
          }
        },
        builder: (context, state) {
          final result = _resultFor(state);
          if (result != null) return _buildResult(result, s);

          if (state.status == GroupStatus.error) {
            final message = state.errorMessage;
            return CommunityErrorState(
              reason: message == null
                  ? null
                  : resolveBlocMessage(context, message),
              onRetry: _verify,
            );
          }

          return N42Loading(
            message: s?.tokenGateVerifying ?? 'Verifying token holdings...',
          );
        },
      ),
    );
  }

  void _verify() =>
      context.read<GroupBloc>().add(VerifyTokenGate(widget.roomId));

  /// The finished result of this room; the bloc may still hold another one.
  TokenGateVerificationResult? _resultFor(GroupState state) =>
      state.status == GroupStatus.tokenGateVerified &&
          state.tokenGateRoomId == widget.roomId
      ? state.tokenGateResult
      : null;

  Widget _buildResult(TokenGateVerificationResult result, S? s) {
    final denial = widget.config.denialMessage;
    return Column(
      children: [
        Expanded(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.spacingXL),
                  child: Column(
                    children: [
                      Icon(
                        result.passed ? Icons.check_circle : Icons.cancel,
                        size: 56,
                        color: _statusTextColor(context, result.passed),
                      ),
                      const SizedBox(height: AppDimensions.spacingM),
                      Text(
                        result.passed
                            ? (s?.tokenGateVerifyPassed ??
                                  'Verification Passed')
                            : (s?.tokenGateVerifyFailed ??
                                  'Verification Failed'),
                        textAlign: TextAlign.center,
                        style: AppTextStyles.headlineLarge.copyWith(
                          color: context.textPrimary,
                        ),
                      ),
                      if (!result.passed && denial != null) ...[
                        const SizedBox(height: AppDimensions.spacingS),
                        Text(
                          denial,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: context.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              CommunitySliverCard(
                itemCount: result.ruleResults.length,
                dividerIndent: 52,
                itemBuilder: (context, index) =>
                    _RuleResultTile(ruleResult: result.ruleResults[index]),
              ),
              const SliverToBoxAdapter(
                child: SizedBox(height: AppDimensions.spacingXL),
              ),
            ],
          ),
        ),
        if (!result.passed)
          CommunityBottomBar(
            child: N42Button.primary(
              text: s?.tokenGateRetryVerify ?? 'Retry',
              size: N42ButtonSize.large,
              onPressed: _verify,
            ),
          ),
      ],
    );
  }
}

/// 单条规则验证结果
class _RuleResultTile extends StatelessWidget {
  final TokenGateRuleResult ruleResult;

  const _RuleResultTile({required this.ruleResult});

  String _getTokenStandardLabel(TokenStandard standard) {
    switch (standard) {
      case TokenStandard.erc20:
        return 'ERC-20';
      case TokenStandard.erc721:
        return 'ERC-721 (NFT)';
      case TokenStandard.erc1155:
        return 'ERC-1155';
      case TokenStandard.native:
        return 'Native';
    }
  }

  @override
  Widget build(BuildContext context) {
    final rule = ruleResult.rule;
    final s = S.of(context);
    final statusColor = _statusTextColor(context, ruleResult.passed);
    final error = ruleResult.errorMessage;
    final noteStyle = AppTextStyles.bodySmall.copyWith(
      color: context.textSecondary,
    );

    return Padding(
      padding: const EdgeInsets.all(AppDimensions.spacing),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            ruleResult.passed ? Icons.check_circle : Icons.cancel,
            color: statusColor,
          ),
          const SizedBox(width: AppDimensions.spacingM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  rule.symbol ?? _getTokenStandardLabel(rule.tokenStandard),
                  style: AppTextStyles.headlineSmall.copyWith(
                    color: context.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${s?.tokenGateRequired ?? 'Required'}: ${rule.minBalance}',
                  style: noteStyle,
                ),
                // A rule that could not be checked has no known balance.
                Text(
                  '${s?.tokenGateYourBalance ?? 'Your balance'}: ${error == null ? ruleResult.actualBalance : '—'}',
                  style: noteStyle.copyWith(color: statusColor),
                ),
                if (error != null)
                  Text(
                    error,
                    style: noteStyle.copyWith(
                      color: _statusTextColor(context, false),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Success / error shade that reaches 4.5:1 on the page and card surfaces
/// (system green is 2.2:1 and red 3.55:1 on white).
Color _statusTextColor(BuildContext context, bool passed) {
  final theme = Theme.of(context);
  return ChatContrast.onTint(
    passed ? AppColors.success : AppColors.error,
    [theme.scaffoldBackgroundColor, theme.colorScheme.surface],
    dark: theme.brightness == Brightness.dark,
    alpha: 0,
  );
}
