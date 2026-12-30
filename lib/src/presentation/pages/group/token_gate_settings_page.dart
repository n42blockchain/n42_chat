import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../domain/entities/token_gate_entity.dart';
import '../../blocs/bloc_message_keys.dart';
import '../../blocs/group/group_bloc.dart';
import '../../blocs/group/group_event.dart';
import '../../blocs/group/group_state.dart';
import '../../helpers/bloc_message_helper.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/me_style_widgets.dart';
import '../../widgets/community/community_parts.dart';
import '../../../core/theme/app_dimensions.dart';

/// 代币门控设置页面
class TokenGateSettingsPage extends StatefulWidget {
  final String roomId;
  final TokenGateConfig? currentConfig;

  const TokenGateSettingsPage({
    super.key,
    required this.roomId,
    this.currentConfig,
  });

  @override
  State<TokenGateSettingsPage> createState() => _TokenGateSettingsPageState();
}

class _TokenGateSettingsPageState extends State<TokenGateSettingsPage> {
  late bool _enabled;
  late GateOperator _operator;
  late List<TokenGateRule> _rules;
  late TextEditingController _denialMessageController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final config = widget.currentConfig;
    _enabled = config?.enabled ?? false;
    _operator = config?.operator ?? GateOperator.and;
    _rules = List.from(config?.rules ?? []);
    _denialMessageController = TextEditingController(
      text: config?.denialMessage ?? '',
    );
  }

  @override
  void dispose() {
    _denialMessageController.dispose();
    super.dispose();
  }

  void _addRule() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _AddRuleSheet(
        onAdd: (rule) {
          setState(() => _rules.add(rule));
        },
      ),
    );
  }

  void _removeRule(int index) {
    setState(() => _rules.removeAt(index));
  }

  void _save() {
    setState(() => _isSaving = true);

    final config = TokenGateConfig(
      enabled: _enabled,
      rules: _rules,
      operator: _operator,
      denialMessage: _denialMessageController.text.trim().isNotEmpty
          ? _denialMessageController.text.trim()
          : null,
      setAt: DateTime.now(),
    );

    context.read<GroupBloc>().add(SetTokenGate(widget.roomId, config));
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);

    return BlocListener<GroupBloc, GroupState>(
      listener: (context, state) {
        if (!_isSaving) {
          return;
        }

        if (state.status == GroupStatus.success &&
            state.successMessage == BlocMessageKeys.groupTokenGateUpdated) {
          setState(() => _isSaving = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(s?.tokenGateSaved ?? 'Token gate saved')),
          );
          Navigator.of(context).pop(true);
        } else if (state.status == GroupStatus.error &&
            state.errorMessage != null) {
          setState(() => _isSaving = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(resolveBlocMessage(context, state.errorMessage!)),
              backgroundColor: AppColors.errorFill,
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: context.pageBackground,
        appBar: N42AppBar(title: s?.tokenGateTitle ?? 'Token Gate'),
        body: Column(
          children: [
            Expanded(
              child: CommunityTileTheme(
                child: ListView(
                  padding: mePagePadding,
                  children: _buildForm(s),
                ),
              ),
            ),
            CommunityBottomBar(
              child: N42Button.primary(
                text: s?.commonSave ?? 'Save',
                size: N42ButtonSize.large,
                isLoading: _isSaving,
                onPressed: _save,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildForm(S? s) {
    Widget caption(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.spacingS,
        AppDimensions.spacingL,
        AppDimensions.spacingS,
        AppDimensions.spacingS,
      ),
      child: Text(
        text,
        style: AppTextStyles.bodySmall.copyWith(
          fontWeight: FontWeight.w600,
          color: context.textSecondary,
        ),
      ),
    );

    return [
      meGroupCard(
        context,
        children: [
          SwitchListTile(
            title: Text(s?.tokenGateEnable ?? 'Enable Token Gate'),
            subtitle: Text(
              s?.tokenGateEnableDescription ??
                  'Require members to hold tokens to join',
            ),
            value: _enabled,
            onChanged: (value) => setState(() => _enabled = value),
          ),
        ],
      ),
      if (_enabled) ...[
        caption(s?.tokenGateOperator ?? 'Rule Logic'),
        RadioGroup<GateOperator>(
          groupValue: _operator,
          onChanged: (value) {
            if (value != null) setState(() => _operator = value);
          },
          child: meGroupCard(
            context,
            children: [
              RadioListTile<GateOperator>(
                value: GateOperator.and,
                title: Text(s?.tokenGateOperatorAnd ?? 'All (AND)'),
              ),
              RadioListTile<GateOperator>(
                value: GateOperator.or,
                title: Text(s?.tokenGateOperatorOr ?? 'Any (OR)'),
              ),
            ],
          ),
        ),
        caption(s?.tokenGateRules ?? 'Rules'),
        meGroupCard(
          context,
          children: [
            for (final (index, rule) in _rules.indexed)
              _TokenGateRuleTile(
                rule: rule,
                onRemove: () => _removeRule(index),
              ),
            ListTile(
              leading: Icon(Icons.add, color: AppColors.primaryOf(context)),
              title: Text(
                s?.tokenGateAddRule ?? 'Add Rule',
                style: TextStyle(color: AppColors.primaryOnTintOf(context)),
              ),
              onTap: _addRule,
            ),
          ],
        ),
        caption(s?.tokenGateDenialMessage ?? 'Denial Message'),
        meGroupCard(
          context,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppDimensions.spacing),
              child: TextField(
                controller: _denialMessageController,
                decoration: InputDecoration(
                  hintText:
                      s?.tokenGateDenialMessageHint ??
                      'Message shown when verification fails',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(
                      AppDimensions.buttonRadius,
                    ),
                  ),
                ),
                maxLines: 3,
              ),
            ),
          ],
        ),
      ],
    ];
  }
}

/// 代币门控规则
class _TokenGateRuleTile extends StatelessWidget {
  final TokenGateRule rule;
  final VoidCallback onRemove;

  const _TokenGateRuleTile({required this.rule, required this.onRemove});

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

  String _getChainName(int chainId) {
    switch (chainId) {
      case 1:
        return 'Ethereum';
      case 137:
        return 'Polygon';
      case 56:
        return 'BSC';
      case 42161:
        return 'Arbitrum';
      case 10:
        return 'Optimism';
      default:
        return 'Chain $chainId';
    }
  }

  /// Shortens a long address; anything short is shown whole.
  String _shortAddress(String address) => address.length <= 12
      ? address
      : '${address.substring(0, 6)}...${address.substring(address.length - 4)}';

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final address = rule.contractAddress;

    return ListTile(
      leading: meIconBox(
        context,
        rule.tokenStandard == TokenStandard.erc721
            ? Icons.image_outlined
            : Icons.token_outlined,
      ),
      title: Text(rule.symbol ?? _getTokenStandardLabel(rule.tokenStandard)),
      subtitle: Text(
        [
          '${s?.tokenGateMinBalance ?? 'Min'}: ${rule.minBalance}',
          '${_getChainName(rule.chainId)} · ${_getTokenStandardLabel(rule.tokenStandard)}',
          if (address != null) _shortAddress(address),
        ].join('\n'),
      ),
      trailing: IconButton(
        icon: Icon(Icons.delete_outline, color: AppColors.errorTextOf(context)),
        tooltip: s?.commonDelete ?? 'Delete',
        onPressed: onRemove,
      ),
      isThreeLine: true,
    );
  }
}

/// 添加规则底部表单
class _AddRuleSheet extends StatefulWidget {
  final void Function(TokenGateRule rule) onAdd;

  const _AddRuleSheet({required this.onAdd});

  @override
  State<_AddRuleSheet> createState() => _AddRuleSheetState();
}

class _AddRuleSheetState extends State<_AddRuleSheet> {
  TokenStandard _tokenStandard = TokenStandard.erc20;
  int _chainId = 1;
  final _contractController = TextEditingController();
  final _minBalanceController = TextEditingController(text: '1');
  final _symbolController = TextEditingController();
  final _tokenIdController = TextEditingController();

  @override
  void dispose() {
    _contractController.dispose();
    _minBalanceController.dispose();
    _symbolController.dispose();
    _tokenIdController.dispose();
    super.dispose();
  }

  void _submit() {
    final rule = TokenGateRule(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      tokenStandard: _tokenStandard,
      chainId: _chainId,
      contractAddress: _contractController.text.trim().isNotEmpty
          ? _contractController.text.trim()
          : null,
      minBalance:
          BigInt.tryParse(_minBalanceController.text.trim()) ?? BigInt.one,
      symbol: _symbolController.text.trim().isNotEmpty
          ? _symbolController.text.trim()
          : null,
      tokenId:
          _tokenStandard == TokenStandard.erc1155 &&
              _tokenIdController.text.trim().isNotEmpty
          ? BigInt.tryParse(_tokenIdController.text.trim())
          : null,
    );

    widget.onAdd(rule);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);

    return Padding(
      padding: EdgeInsets.only(
        left: AppDimensions.spacing,
        right: AppDimensions.spacing,
        top: AppDimensions.spacing,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s?.tokenGateAddRule ?? 'Add Rule',
              style: AppTextStyles.headlineMedium.copyWith(
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: AppDimensions.spacing),

            // Token Standard
            DropdownButtonFormField<TokenStandard>(
              initialValue: _tokenStandard,
              decoration: InputDecoration(
                labelText: s?.tokenGateTokenStandard ?? 'Token Standard',
                border: const OutlineInputBorder(),
              ),
              items: TokenStandard.values.map((s) {
                return DropdownMenuItem(
                  value: s,
                  child: Text(
                    s == TokenStandard.erc20
                        ? 'ERC-20'
                        : s == TokenStandard.erc721
                        ? 'ERC-721 (NFT)'
                        : s == TokenStandard.erc1155
                        ? 'ERC-1155'
                        : 'Native',
                  ),
                );
              }).toList(),
              onChanged: (v) => setState(() => _tokenStandard = v!),
            ),
            const SizedBox(height: AppDimensions.spacingM),

            // Chain
            DropdownButtonFormField<int>(
              initialValue: _chainId,
              decoration: InputDecoration(
                labelText: s?.tokenGateChain ?? 'Chain',
                border: const OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 1, child: Text('Ethereum')),
                DropdownMenuItem(value: 137, child: Text('Polygon')),
                DropdownMenuItem(value: 56, child: Text('BSC')),
                DropdownMenuItem(value: 42161, child: Text('Arbitrum')),
                DropdownMenuItem(value: 10, child: Text('Optimism')),
              ],
              onChanged: (v) => setState(() => _chainId = v!),
            ),
            const SizedBox(height: AppDimensions.spacingM),

            // Contract Address
            if (_tokenStandard != TokenStandard.native)
              TextField(
                controller: _contractController,
                decoration: InputDecoration(
                  labelText: s?.tokenGateContractAddress ?? 'Contract Address',
                  hintText: '0x...',
                  border: const OutlineInputBorder(),
                ),
              ),
            const SizedBox(height: AppDimensions.spacingM),

            // Symbol
            TextField(
              controller: _symbolController,
              decoration: InputDecoration(
                labelText: s?.tokenGateSymbol ?? 'Symbol (optional)',
                hintText: 'e.g. USDT, BAYC',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: AppDimensions.spacingM),

            // Min Balance
            TextField(
              controller: _minBalanceController,
              decoration: InputDecoration(
                labelText: s?.tokenGateMinBalance ?? 'Minimum Balance',
                border: const OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: AppDimensions.spacingM),

            // Token ID (ERC-1155)
            if (_tokenStandard == TokenStandard.erc1155) ...[
              TextField(
                controller: _tokenIdController,
                decoration: InputDecoration(
                  labelText: s?.tokenGateTokenId ?? 'Token ID',
                  border: const OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: AppDimensions.spacingM),
            ],

            // Submit
            N42Button.primary(
              text: s?.commonConfirm ?? 'Confirm',
              size: N42ButtonSize.large,
              onPressed: _submit,
            ),
            const SizedBox(height: AppDimensions.spacingS),
          ],
        ),
      ),
    );
  }
}
