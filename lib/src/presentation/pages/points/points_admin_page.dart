import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/theme/chat_colors.dart';
import '../../../domain/entities/points/points_config.dart';
import '../../../domain/entities/points/reward_rule.dart';
import '../../../../l10n/app_localizations.dart';
import '../../blocs/points/points_bloc.dart';
import '../../blocs/points/points_event.dart';
import '../../blocs/points/points_state.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/community/community_parts.dart';

import '../../../core/theme/chat_card_decoration.dart';

/// Admin configuration page for the points system.
///
/// Allows room administrators to:
/// - Toggle the points system on/off
/// - Edit points name and symbol
/// - Configure reward rules (action, points, daily limit, cooldown)
/// - Toggle leaderboard visibility and transfers
/// - Set a daily earn limit
class PointsAdminPage extends StatefulWidget {
  final String roomId;

  const PointsAdminPage({super.key, required this.roomId});

  @override
  State<PointsAdminPage> createState() => _PointsAdminPageState();
}

class _PointsAdminPageState extends State<PointsAdminPage> {
  late TextEditingController _nameController;
  late TextEditingController _symbolController;
  late TextEditingController _dailyLimitController;

  bool _isEnabled = true;
  bool _allowTransfers = false;
  bool _showLeaderboard = true;
  List<RewardRule> _rules = [];
  bool _isDirty = false;
  bool _isSaving = false;
  bool _hasAppliedInitialConfig = false;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _symbolController = TextEditingController();
    _dailyLimitController = TextEditingController();

    _loadConfig();
  }

  void _loadConfig() {
    context.read<PointsBloc>().add(PointsLoadConfig(roomId: widget.roomId));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _symbolController.dispose();
    _dailyLimitController.dispose();
    super.dispose();
  }

  void _applyConfig(PointsConfig config) {
    _nameController.text = config.pointsName;
    _symbolController.text = config.pointsSymbol;
    _dailyLimitController.text = config.dailyEarnLimit?.toString() ?? '';
    setState(() {
      _isEnabled = config.isEnabled;
      _allowTransfers = config.allowTransfers;
      _showLeaderboard = config.showLeaderboard;
      _rules = List.of(config.rules);
      _isDirty = false;
    });
  }

  void _markDirty() {
    if (!_isDirty) setState(() => _isDirty = true);
  }

  void _save() {
    if (_isSaving) return;

    final dailyLimit = int.tryParse(_dailyLimitController.text);
    final config = PointsConfig(
      roomId: widget.roomId,
      isEnabled: _isEnabled,
      pointsName: _nameController.text.trim().isEmpty
          ? 'Points'
          : _nameController.text.trim(),
      pointsSymbol: _symbolController.text.trim().isEmpty
          ? 'PTS'
          : _symbolController.text.trim(),
      rules: _rules,
      allowTransfers: _allowTransfers,
      showLeaderboard: _showLeaderboard,
      dailyEarnLimit: dailyLimit,
    );

    setState(() => _isSaving = true);
    context.read<PointsBloc>().add(PointsUpdateConfig(config: config));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: const N42AppBar(title: 'Points Settings'),
      body: BlocListener<PointsBloc, PointsState>(
        listener: (context, state) {
          if (state.status == PointsStatus.loaded &&
              state.config != null &&
              (!_hasAppliedInitialConfig || _isSaving)) {
            _hasAppliedInitialConfig = true;
            _isSaving = false;
            _applyConfig(state.config!);
          } else if (state.status == PointsStatus.error) {
            if (!_hasAppliedInitialConfig) {
              setState(() => _loadFailed = true);
              return;
            }
            if (!_isSaving) return;
            setState(() => _isSaving = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  state.errorMessage ?? 'Failed to save configuration',
                ),
                backgroundColor: AppColors.errorFill,
              ),
            );
          }
        },
        child: _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    // Until the room's own values are known there is nothing to edit: saving
    // the defaults would overwrite them.
    if (!_hasAppliedInitialConfig) {
      return _loadFailed
          ? CommunityErrorState(
              onRetry: () {
                setState(() => _loadFailed = false);
                _loadConfig();
              },
            )
          : const CommunityListSkeleton(leading: false);
    }

    return Column(
      children: [
        Expanded(
          child: AbsorbPointer(
            absorbing: _isSaving,
            child: ListView(
              padding: const EdgeInsets.all(AppDimensions.spacing),
              children: [
                _buildSection(
                  title: 'General',
                  children: [
                    _buildSwitchTile(
                      title: 'Enable Points System',
                      subtitle:
                          'Turn on points earning and rewards for this room',
                      value: _isEnabled,
                      onChanged: (v) {
                        setState(() => _isEnabled = v);
                        _markDirty();
                      },
                    ),
                    _buildTextField(
                      label: 'Points Name',
                      controller: _nameController,
                      hint: 'e.g. Points, Tokens, Stars',
                    ),
                    const SizedBox(height: AppDimensions.spacingM),
                    _buildTextField(
                      label: 'Points Symbol',
                      controller: _symbolController,
                      hint: 'e.g. PTS, TKN',
                      maxLength: 5,
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.spacing),
                _buildSection(
                  title: 'Features',
                  children: [
                    _buildSwitchTile(
                      title: 'Show Leaderboard',
                      subtitle: 'Display public rankings for room members',
                      value: _showLeaderboard,
                      onChanged: (v) {
                        setState(() => _showLeaderboard = v);
                        _markDirty();
                      },
                    ),
                    _buildSwitchTile(
                      title: 'Allow Transfers',
                      subtitle: 'Let members transfer points to each other',
                      value: _allowTransfers,
                      onChanged: (v) {
                        setState(() => _allowTransfers = v);
                        _markDirty();
                      },
                    ),
                    _buildTextField(
                      label: 'Daily Earn Limit',
                      controller: _dailyLimitController,
                      hint: 'No limit',
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.spacing),
                _buildSection(
                  title: 'Reward Rules',
                  trailing: IconButton(
                    tooltip:
                        S.of(context)?.a11yPointsAddRule ?? 'Add reward rule',
                    icon: Icon(
                      Icons.add_circle_outline,
                      color: AppColors.primaryOf(context),
                    ),
                    onPressed: _showAddRuleDialog,
                  ),
                  children: [
                    if (_rules.isEmpty)
                      Text(
                        'No rules configured',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: context.textSecondary,
                        ),
                      )
                    else
                      ..._rules.asMap().entries.map(
                        (entry) => _RuleTile(
                          rule: entry.value,
                          onToggle: (enabled) {
                            setState(() {
                              _rules[entry.key] = RewardRule(
                                id: entry.value.id,
                                action: entry.value.action,
                                points: entry.value.points,
                                dailyLimit: entry.value.dailyLimit,
                                cooldown: entry.value.cooldown,
                                isEnabled: enabled,
                              );
                            });
                            _markDirty();
                          },
                          onDelete: () {
                            setState(() => _rules.removeAt(entry.key));
                            _markDirty();
                          },
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (_isDirty)
          CommunityBottomBar(
            child: N42Button.primary(
              text: S.of(context)?.commonSave ?? 'Save',
              size: N42ButtonSize.large,
              isLoading: _isSaving,
              onPressed: _save,
            ),
          ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Section builder
  // ---------------------------------------------------------------------------

  Widget _buildSection({
    required String title,
    required List<Widget> children,
    Widget? trailing,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.spacing),
      decoration: chatCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.headlineSmall.copyWith(
                    color: context.textPrimary,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: AppDimensions.spacingM),
          ...children,
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Common form widgets
  // ---------------------------------------------------------------------------

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.spacingM),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: context.textPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: context.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppDimensions.spacingM),
          Switch(
            value: value,
            onChanged: onChanged,
            activeTrackColor: AppColors.primaryOf(context),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    String? hint,
    int? maxLength,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(color: context.textSecondary),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLength: maxLength,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          onChanged: (_) => _markDirty(),
          style: AppTextStyles.bodyMedium.copyWith(color: context.textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: context.textSecondary),
            filled: true,
            fillColor: ChatColors.of(context).formFieldFill,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDimensions.buttonRadius),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.all(AppDimensions.spacingM),
            counterText: '',
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Add rule dialog
  // ---------------------------------------------------------------------------

  void _showAddRuleDialog() {
    PointsAction selectedAction = PointsAction.sendMessage;
    final pointsController = TextEditingController(text: '1');
    final dailyLimitController = TextEditingController();
    final cooldownController = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: context.surfaceColor,
              title: const Text('Add Reward Rule'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Action',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButton<PointsAction>(
                      value: selectedAction,
                      isExpanded: true,
                      onChanged: (v) {
                        if (v != null) {
                          setDialogState(() => selectedAction = v);
                        }
                      },
                      items: PointsAction.values.map((action) {
                        return DropdownMenuItem(
                          value: action,
                          child: Text(
                            RewardRule(
                              id: '',
                              action: action,
                              points: 0,
                            ).actionLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: context.textPrimary,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppDimensions.spacingM),
                    TextField(
                      controller: pointsController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Points per action',
                        border: InputBorder.none,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spacingM),
                    TextField(
                      controller: dailyLimitController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Daily limit (optional)',
                        border: InputBorder.none,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spacingM),
                    TextField(
                      controller: cooldownController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Cooldown (seconds, optional)',
                        border: InputBorder.none,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryFillOf(context),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    final points = int.tryParse(pointsController.text) ?? 1;
                    final dailyLimit = int.tryParse(dailyLimitController.text);
                    final cooldownSec = int.tryParse(cooldownController.text);

                    final rule = RewardRule(
                      id: 'rule_${DateTime.now().millisecondsSinceEpoch}',
                      action: selectedAction,
                      points: points,
                      dailyLimit: dailyLimit,
                      cooldown: cooldownSec != null
                          ? Duration(seconds: cooldownSec)
                          : null,
                    );

                    setState(() => _rules.add(rule));
                    _markDirty();
                    Navigator.of(dialogContext).pop();
                  },
                  child: Text(S.of(context)?.commonAdd ?? 'Add'),
                ),
              ],
            );
          },
        );
      },
    ).whenComplete(() {
      pointsController.dispose();
      dailyLimitController.dispose();
      cooldownController.dispose();
    });
  }
}

class _RuleTile extends StatelessWidget {
  final RewardRule rule;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;

  const _RuleTile({
    required this.rule,
    required this.onToggle,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                rule.actionLabel,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: rule.isEnabled
                      ? context.textPrimary
                      : context.textSecondary,
                ),
              ),
              Text(
                _buildSubtitle(),
                style: AppTextStyles.bodySmall.copyWith(
                  color: context.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Switch(
          value: rule.isEnabled,
          onChanged: onToggle,
          activeTrackColor: AppColors.primaryOf(context),
        ),
        IconButton(
          tooltip: S.of(context)?.commonDelete ?? 'Delete',
          icon: Icon(
            Icons.delete_outline,
            size: AppDimensions.iconSizeSmall,
            color: context.textSecondary,
          ),
          onPressed: onDelete,
        ),
      ],
    );
  }

  String _buildSubtitle() {
    final parts = <String>['${rule.points} pts'];
    if (rule.dailyLimit != null) parts.add('max ${rule.dailyLimit}/day');
    if (rule.cooldown != null) {
      parts.add('${rule.cooldown!.inSeconds}s cooldown');
    }
    return parts.join(' · ');
  }
}
