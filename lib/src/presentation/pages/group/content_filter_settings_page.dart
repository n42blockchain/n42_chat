import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/chat_contrast.dart';
import '../../../domain/entities/content_filter_entity.dart';
import '../../../domain/repositories/group_repository.dart';
import '../../blocs/bloc_message_keys.dart';
import '../../blocs/group/group_bloc.dart';
import '../../blocs/group/group_event.dart';
import '../../blocs/group/group_state.dart';
import '../../helpers/bloc_message_helper.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/me_style_widgets.dart';
import '../../widgets/community/community_parts.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';

/// 关键词过滤设置页面
class ContentFilterSettingsPage extends StatefulWidget {
  final String roomId;

  const ContentFilterSettingsPage({super.key, required this.roomId});

  @override
  State<ContentFilterSettingsPage> createState() =>
      _ContentFilterSettingsPageState();
}

class _ContentFilterSettingsPageState extends State<ContentFilterSettingsPage> {
  bool _enabled = false;
  FilterAction _action = FilterAction.replace;
  final List<String> _forbiddenWords = [];
  final Set<SensitiveDataType> _sensitiveDataTypes = {};
  final TextEditingController _wordController = TextEditingController();
  bool _isLoading = true;
  bool _loadFailed = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadCurrentConfig();
  }

  Future<void> _loadCurrentConfig() async {
    try {
      final repository = getIt<IGroupRepository>();
      final config = await repository.getContentFilter(widget.roomId);
      if (!mounted) {
        return;
      }
      setState(() {
        _enabled = config?.enabled ?? false;
        _action = config?.action ?? FilterAction.replace;
        _forbiddenWords
          ..clear()
          ..addAll(config?.forbiddenWords ?? const []);
        _sensitiveDataTypes
          ..clear()
          ..addAll(config?.sensitiveDataTypes ?? const []);
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      // Never show an empty form here: saving it would erase the real one.
      setState(() {
        _isLoading = false;
        _loadFailed = true;
      });
    }
  }

  void _retryLoad() {
    setState(() {
      _isLoading = true;
      _loadFailed = false;
    });
    _loadCurrentConfig();
  }

  @override
  void dispose() {
    _wordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);

    return BlocListener<GroupBloc, GroupState>(
      listener: (context, state) {
        if (!_isSaving) {
          return;
        }
        if (state.status == GroupStatus.success &&
            state.successMessage == BlocMessageKeys.groupContentFilterUpdated) {
          if (mounted) {
            setState(() => _isSaving = false);
          }
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                l10n?.groupContentFilterUpdated ?? 'Content filter updated',
              ),
              backgroundColor: ChatContrast.fillForWhiteText(AppColors.success),
            ),
          );
          Navigator.of(context).pop();
        } else if (state.status == GroupStatus.error) {
          if (mounted) {
            setState(() => _isSaving = false);
          }
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                state.errorMessage != null
                    ? resolveBlocMessage(context, state.errorMessage!)
                    : l10n?.commonSaveFailed ?? 'Save failed',
              ),
              backgroundColor: AppColors.errorFill,
            ),
          );
        }
      },
      child: Scaffold(
        appBar: N42AppBar(title: l10n?.groupContentFilter ?? 'Content Filter'),
        backgroundColor: context.pageBackground,
        body: _isLoading
            ? const CommunityListSkeleton(rows: 3, leading: false)
            : _loadFailed
            ? CommunityErrorState(onRetry: _retryLoad)
            : Column(
                children: [
                  Expanded(
                    child: CommunityTileTheme(
                      child: ListView(
                        padding: mePagePadding,
                        children: _buildForm(l10n),
                      ),
                    ),
                  ),
                  CommunityBottomBar(
                    child: N42Button.primary(
                      text: l10n?.commonConfirm ?? 'Save',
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

  List<Widget> _buildForm(S? l10n) {
    const gap = SizedBox(height: AppDimensions.spacing);
    return [
      meGroupCard(
        context,
        children: [
          SwitchListTile(
            title: Text(
              l10n?.groupContentFilterEnabled ?? 'Enable Keyword Filter',
            ),
            value: _enabled,
            onChanged: (v) => setState(() => _enabled = v),
          ),
        ],
      ),
      if (_enabled) ...[
        gap,
        RadioGroup<FilterAction>(
          groupValue: _action,
          onChanged: (value) {
            if (value != null) setState(() => _action = value);
          },
          child: meGroupCard(
            context,
            children: [
              RadioListTile<FilterAction>(
                title: Text(
                  l10n?.groupContentFilterReplace ?? 'Replace with ***',
                ),
                value: FilterAction.replace,
              ),
              RadioListTile<FilterAction>(
                title: Text(l10n?.groupContentFilterHide ?? 'Hide Message'),
                value: FilterAction.hide,
              ),
            ],
          ),
        ),
        gap,
        meGroupCard(
          context,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppDimensions.spacing),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _wordController,
                          decoration: InputDecoration(
                            hintText:
                                l10n?.groupContentFilterAddWord ??
                                'Add Keyword',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                AppDimensions.buttonRadius,
                              ),
                            ),
                          ),
                          onSubmitted: (_) => _addWord(),
                        ),
                      ),
                      const SizedBox(width: AppDimensions.spacingS),
                      IconButton(
                        icon: Icon(
                          Icons.add_circle_outline,
                          color: AppColors.primaryOf(context),
                        ),
                        tooltip: l10n?.commonAdd ?? 'Add',
                        onPressed: _addWord,
                      ),
                    ],
                  ),
                  if (_forbiddenWords.isNotEmpty) ...[
                    const SizedBox(height: AppDimensions.spacingM),
                    Wrap(
                      spacing: AppDimensions.spacingS,
                      children: [
                        for (final word in _forbiddenWords)
                          Chip(
                            label: Text(
                              word,
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: context.textPrimary,
                              ),
                            ),
                            backgroundColor: AppColors.disabledBgOf(
                              context.isDarkMode,
                            ),
                            side: BorderSide.none,
                            shape: const StadiumBorder(),
                            deleteButtonTooltipMessage:
                                l10n?.commonDelete ?? 'Delete',
                            onDeleted: () =>
                                setState(() => _forbiddenWords.remove(word)),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.spacingS,
            AppDimensions.spacingL,
            AppDimensions.spacingS,
            AppDimensions.spacingS,
          ),
          child: Text(
            l10n?.ui3SensitiveDataDetection ?? 'Sensitive Data Detection',
            style: AppTextStyles.bodySmall.copyWith(
              fontWeight: FontWeight.w600,
              color: context.textSecondary,
            ),
          ),
        ),
        meGroupCard(
          context,
          children: [
            for (final type in SensitiveDataType.values)
              CheckboxListTile(
                value: _sensitiveDataTypes.contains(type),
                onChanged: (selected) => setState(() {
                  if (selected ?? false) {
                    _sensitiveDataTypes.add(type);
                  } else {
                    _sensitiveDataTypes.remove(type);
                  }
                }),
                title: Text(_labelForSensitiveDataType(type)),
                subtitle: Text(_descriptionForSensitiveDataType(type)),
              ),
          ],
        ),
      ],
    ];
  }

  void _addWord() {
    final word = _wordController.text.trim();
    if (word.isEmpty || _forbiddenWords.contains(word)) return;
    setState(() {
      _forbiddenWords.add(word);
      _wordController.clear();
    });
  }

  void _save() {
    setState(() => _isSaving = true);
    context.read<GroupBloc>().add(
      SetContentFilter(
        widget.roomId,
        ContentFilterConfig(
          enabled: _enabled,
          forbiddenWords: List.from(_forbiddenWords),
          action: _action,
          sensitiveDataTypes: _sensitiveDataTypes.toList(),
        ),
      ),
    );
  }

  String _labelForSensitiveDataType(SensitiveDataType type) {
    final l10n = S.of(context);
    switch (type) {
      case SensitiveDataType.email:
        return l10n?.ui3Email ?? 'Email';
      case SensitiveDataType.phoneNumber:
        return l10n?.profilePhoneNumber ?? 'Phone Number';
      case SensitiveDataType.creditCard:
        return l10n?.ui3CreditCard ?? 'Credit Card';
      case SensitiveDataType.walletAddress:
        return l10n?.web3WalletAddress ?? 'Wallet Address';
    }
  }

  String _descriptionForSensitiveDataType(SensitiveDataType type) {
    final l10n = S.of(context);
    switch (type) {
      case SensitiveDataType.email:
        return l10n?.ui3DetectEmailDesc ??
            'Detect email addresses in text messages';
      case SensitiveDataType.phoneNumber:
        return l10n?.ui3DetectPhoneDesc ??
            'Detect phone numbers and international numbers';
      case SensitiveDataType.creditCard:
        return l10n?.ui3DetectCardDesc ?? 'Detect likely bank and card numbers';
      case SensitiveDataType.walletAddress:
        return l10n?.ui3DetectWalletDesc ??
            'Detect Ethereum-style wallet addresses';
    }
  }
}
