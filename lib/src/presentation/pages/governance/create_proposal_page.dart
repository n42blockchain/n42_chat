import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_icons.dart';
import '../../blocs/governance/governance_bloc.dart';
import '../../blocs/governance/governance_event.dart';
import '../../blocs/governance/governance_state.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../../l10n/app_localizations.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/community/community_parts.dart';
import 'governance_parts.dart';

import '../../../core/theme/chat_card_decoration.dart';

/// Page for creating a new governance proposal.
///
/// Provides a form with:
/// - Title input
/// - Body/description input (multiline)
/// - Dynamic list of choices (add/remove)
/// - Date pickers for start and end time
/// - Form validation and submission
class CreateProposalPage extends StatefulWidget {
  final String spaceId;

  const CreateProposalPage({super.key, required this.spaceId});

  @override
  State<CreateProposalPage> createState() => _CreateProposalPageState();
}

class _CreateProposalPageState extends State<CreateProposalPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  final List<TextEditingController> _choiceControllers = [
    TextEditingController(),
    TextEditingController(),
  ];

  DateTime _startTime = DateTime.now().add(const Duration(hours: 1));
  DateTime _endTime = DateTime.now().add(const Duration(days: 3));
  bool _submitInFlight = false;

  /// True while the confirm dialog is open; blocks a second dialog from a
  /// fast double tap.
  bool _confirmOpen = false;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    for (final controller in _choiceControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _addChoice() {
    if (_choiceControllers.length >= 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maximum 10 choices allowed')),
      );
      return;
    }
    setState(() {
      _choiceControllers.add(TextEditingController());
    });
  }

  void _removeChoice(int index) {
    if (_choiceControllers.length <= 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('At least 2 choices required')),
      );
      return;
    }
    setState(() {
      _choiceControllers[index].dispose();
      _choiceControllers.removeAt(index);
    });
  }

  Future<void> _pickStartTime() async {
    final date = await _pickDate(initialDate: _startTime);
    if (!mounted || date == null) return;
    final time = await _pickTime(
      initialTime: TimeOfDay.fromDateTime(_startTime),
    );
    if (!mounted || time == null) return;

    setState(() {
      _startTime = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
      // Ensure end time is after start time
      if (_endTime.isBefore(_startTime)) {
        _endTime = _startTime.add(const Duration(days: 3));
      }
    });
  }

  Future<void> _pickEndTime() async {
    final date = await _pickDate(initialDate: _endTime, firstDate: _startTime);
    if (!mounted || date == null) return;
    final time = await _pickTime(initialTime: TimeOfDay.fromDateTime(_endTime));
    if (!mounted || time == null) return;

    final picked = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (picked.isBefore(_startTime)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('End time must be after start time')),
        );
      }
      return;
    }

    setState(() => _endTime = picked);
  }

  Future<DateTime?> _pickDate({
    required DateTime initialDate,
    DateTime? firstDate,
  }) {
    return showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate ?? DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
  }

  Future<TimeOfDay?> _pickTime({required TimeOfDay initialTime}) {
    return showTimePicker(context: context, initialTime: initialTime);
  }

  Future<void> _submitProposal() async {
    if (_confirmOpen || _submitInFlight) return;
    if (!_formKey.currentState!.validate()) return;

    final choices = _choiceControllers
        .map((c) => c.text.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    if (choices.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('At least 2 non-empty choices required')),
      );
      return;
    }

    // Confirm submission
    _confirmOpen = true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
        ),
        title: const Text('Create Proposal'),
        content: Text(
          'Create proposal "${_titleController.text.trim()}" '
          'with ${choices.length} choices?\n\n'
          'This requires a wallet signature.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(S.of(ctx)?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(S.of(ctx)?.ui3Create ?? 'Create'),
          ),
        ],
      ),
    );
    _confirmOpen = false;

    if (confirmed == true && mounted) {
      setState(() => _submitInFlight = true);
      context.read<GovernanceBloc>().add(
        GovernanceCreateProposal(
          spaceId: widget.spaceId,
          title: _titleController.text.trim(),
          body: _bodyController.text.trim(),
          choices: choices,
          startTime: _startTime,
          endTime: _endTime,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: S.of(context)?.a11yGovernanceCreateProposal ?? 'Create Proposal',
      ),
      body: BlocListener<GovernanceBloc, GovernanceState>(
        listenWhen: (previous, current) => previous.status != current.status,
        listener: (context, state) {
          if (_submitInFlight && state.status == GovernanceStatus.created) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Proposal created successfully!')),
            );
            _submitInFlight = false;
            Navigator.of(context).pop(true);
          } else if (_submitInFlight &&
              state.status == GovernanceStatus.error) {
            // Re-enable the submit button on any error.
            setState(() => _submitInFlight = false);
            if (state.errorMessage != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.errorMessage!),
                  backgroundColor: AppColors.errorFill,
                ),
              );
            }
          }
        },
        child: Column(
          children: [
            Expanded(
              // The form is what is being signed: fixed while in flight.
              child: AbsorbPointer(
                absorbing: _submitInFlight,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimensions.spacing,
                    AppDimensions.spacingS,
                    AppDimensions.spacing,
                    AppDimensions.spacingM,
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        _buildTitleField(),
                        _buildBodyField(),
                        _buildChoicesSection(),
                        _buildDateTimeSection(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            CommunityBottomBar(
              child: N42Button.primary(
                text:
                    S.of(context)?.a11yGovernanceCreateProposal ??
                    'Create Proposal',
                size: N42ButtonSize.large,
                isLoading: _submitInFlight,
                onPressed: () => unawaited(_submitProposal()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppDimensions.buttonRadius),
      borderSide: BorderSide(color: color),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: context.textSecondary),
      border: border(context.dividerColor),
      enabledBorder: border(context.dividerColor),
      focusedBorder: border(AppColors.primaryOf(context)),
      contentPadding: const EdgeInsets.all(AppDimensions.spacingM),
    );
  }

  Widget _buildTitleField() {
    final l10n = S.of(context);
    return GovernanceCard(
      title: l10n?.ui3EventTitleLabel ?? 'Title',
      child: TextFormField(
        controller: _titleController,
        decoration: _inputDecoration('Enter proposal title...'),
        maxLength: 256,
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return l10n?.ui3EventTitleRequired ?? 'Title is required';
          }
          if (value.trim().length < 5) {
            return 'Title must be at least 5 characters';
          }
          return null;
        },
      ),
    );
  }

  Widget _buildBodyField() {
    return GovernanceCard(
      title: S.of(context)?.spacesDescription ?? 'Description',
      child: TextFormField(
        controller: _bodyController,
        decoration: _inputDecoration('Describe your proposal...'),
        maxLines: 8,
        minLines: 4,
        maxLength: 10000,
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return 'Description is required';
          }
          return null;
        },
      ),
    );
  }

  Widget _buildChoicesSection() {
    final note = AppTextStyles.bodySmall.copyWith(color: context.textSecondary);
    return GovernanceCard(
      title: 'Choices',
      trailing: Text('${_choiceControllers.length}/10', style: note),
      child: Column(
        children: [
          for (final (index, controller) in _choiceControllers.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: AppDimensions.spacingS),
              child: Row(
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 28),
                    child: Text('${index + 1}.', style: note),
                  ),
                  Expanded(
                    child: TextFormField(
                      controller: controller,
                      decoration: _inputDecoration('Choice ${index + 1}'),
                      maxLength: 32,
                      buildCounter: (
                        _, {
                        required currentLength,
                        required isFocused,
                        maxLength,
                      }) => null,
                    ),
                  ),
                  if (_choiceControllers.length > 2)
                    // Default IconButton constraints: 48x48 hit area.
                    IconButton(
                      tooltip:
                          S.of(context)?.a11yGovernanceRemoveChoice ??
                          'Remove choice',
                      icon: Icon(
                        Icons.remove_circle_outline,
                        color: AppColors.errorTextOf(context),
                        size: AppDimensions.iconSizeSmall,
                      ),
                      onPressed: () => _removeChoice(index),
                    ),
                ],
              ),
            ),
          N42Button.text(
            text: 'Add Choice',
            icon: Icons.add,
            onPressed: _addChoice,
          ),
        ],
      ),
    );
  }

  Widget _buildDateTimeSection() {
    final l10n = S.of(context);
    return GovernanceCard(
      title: 'Voting Period',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _DateTimeTile(
            label: l10n?.ui3ExportStart ?? 'Start',
            dateTime: _startTime,
            onTap: _pickStartTime,
          ),
          Divider(
            height: AppDimensions.dividerThickness,
            thickness: AppDimensions.dividerThickness,
            color: context.dividerThin,
          ),
          _DateTimeTile(
            label: l10n?.ui3ExportEnd ?? 'End',
            dateTime: _endTime,
            onTap: _pickEndTime,
          ),
          const SizedBox(height: AppDimensions.spacingS),
          Text(
            'Duration: ${_formatDuration(_endTime.difference(_startTime))}',
            style: AppTextStyles.bodySmall.copyWith(
              color: context.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration duration) {
    if (duration.inDays > 0) {
      final hours = duration.inHours % 24;
      return '${duration.inDays}d ${hours}h';
    }
    if (duration.inHours > 0) {
      return '${duration.inHours}h ${duration.inMinutes % 60}m';
    }
    return '${duration.inMinutes}m';
  }
}

// ---------------------------------------------------------------------------
// Private widgets
// ---------------------------------------------------------------------------

class _DateTimeTile extends StatelessWidget {
  final String label;
  final DateTime dateTime;
  final VoidCallback onTap;

  const _DateTimeTile({
    required this.label,
    required this.dateTime,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Transparent Material: the ink would otherwise paint under the card.
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppDimensions.spacingM),
          child: Row(
            children: [
              Text(
                label,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: context.textSecondary,
                ),
              ),
              const SizedBox(width: AppDimensions.spacingM),
              Expanded(
                child: Text(
                  formatProposalTime(dateTime),
                  textAlign: TextAlign.end,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: context.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: AppDimensions.spacingXS),
              Icon(
                AppIcons.chevron,
                size: AppDimensions.iconSizeSmall,
                color: context.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
