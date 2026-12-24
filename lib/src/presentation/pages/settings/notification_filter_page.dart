import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/notifications/notification_filter_store.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/notification_filter_rules.dart';
import '../../../n42_chat.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/me_style_widgets.dart';
import '../../widgets/settings/settings_hub_widgets.dart';

import '../../../core/theme/chat_card_decoration.dart';

import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';

/// 智能通知过滤设置页
///
/// 管理优先关键词 / 屏蔽关键词 / 优先发送者：
/// - 优先：命中即强制通知（绕过仅提及/静音/免打扰）；
/// - 屏蔽：命中即抑制通知。
/// 规则保存到 [NotificationFilterStore] 并即时应用到运行中的推送服务。
class NotificationFilterPage extends StatefulWidget {
  final NotificationFilterStore? store;

  const NotificationFilterPage({super.key, this.store});

  @override
  State<NotificationFilterPage> createState() => _NotificationFilterPageState();
}

class _NotificationFilterPageState extends State<NotificationFilterPage> {
  late final NotificationFilterStore _store;
  NotificationFilterRules _rules = NotificationFilterRules.empty;
  bool _loaded = false;
  bool _loadFailed = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _store = widget.store ?? NotificationFilterStore();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loaded = false;
      _loadFailed = false;
    });
    try {
      final rules = await _store.load();
      if (mounted) setState(() => _rules = rules);
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    } finally {
      if (mounted) setState(() => _loaded = true);
    }
  }

  Future<void> _apply(NotificationFilterRules rules) async {
    if (!mounted || _isSaving) return;
    final previous = _rules;
    setState(() {
      _rules = rules;
      _isSaving = true;
    });
    try {
      await _store.save(rules);
      N42Chat.pushService?.setFilterRules(rules);
    } catch (_) {
      if (mounted) {
        setState(() => _rules = previous);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(S.of(context)?.commonSaveFailed ?? 'Failed to save'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  List<String> _addEntry(List<String> list, String value) {
    final v = value.trim();
    if (v.isEmpty || list.contains(v)) return list;
    return [...list, v];
  }

  Future<void> _promptAdd({
    required String title,
    required String hint,
    required void Function(String) onAdd,
  }) async {
    var input = '';
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.surfaceColor,
        title: Text(title, style: TextStyle(color: context.textPrimary)),
        content: TextField(
          onChanged: (value) => input = value,
          autofocus: true,
          style: TextStyle(color: context.textPrimary),
          decoration: InputDecoration(hintText: hint),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(S.of(context)?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, input),
            child: Text(S.of(context)?.commonAdd ?? 'Add'),
          ),
        ],
      ),
    );
    if (mounted && result != null && result.trim().isNotEmpty) {
      onAdd(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: S.of(context)?.settingsSmartFilter ?? 'Smart Filter',
        showBackButton: true,
        onBackPressed: () => Navigator.pop(context),
      ),
      body: !_loaded
          ? const SettingsSkeleton(groups: [1, 1, 1])
          : _loadFailed
          ? N42EmptyState(
              icon: Icons.error_outline,
              title: S.of(context)?.commonLoadFailed ?? 'Failed to load',
              buttonText: S.of(context)?.commonRetry ?? 'Retry',
              onButtonPressed: _load,
            )
          : AbsorbPointer(
              absorbing: _isSaving,
              child: ListView(
                padding: settingsPagePadding(context),
                children: [
                  _buildHeaderNote(
                    S.of(context)?.ui3NotificationFilterNote ?? 'Priority rules always notify (bypassing mute, mentions-only and Do Not Disturb). Muted keywords suppress notifications.',
                  ),
                  _buildKeywordSection(
                    title:
                        S.of(context)?.ui3PriorityKeywords ??
                        'Priority keywords',
                    icon: Icons.priority_high,
                    entries: _rules.priorityKeywords,
                    hint:
                        S.of(context)?.ui3PriorityKeywordHint ?? 'e.g. urgent',
                    onAdd: (v) => _apply(
                      _rules.copyWith(
                        priorityKeywords: _addEntry(_rules.priorityKeywords, v),
                      ),
                    ),
                    onRemove: (v) => _apply(
                      _rules.copyWith(
                        priorityKeywords: _rules.priorityKeywords
                            .where((e) => e != v)
                            .toList(),
                      ),
                    ),
                  ),
                  _buildKeywordSection(
                    title: S.of(context)?.ui3MutedKeywords ?? 'Muted keywords',
                    icon: Icons.notifications_off_outlined,
                    entries: _rules.mutedKeywords,
                    hint: S.of(context)?.ui3MutedKeywordHint ?? 'e.g. spam',
                    onAdd: (v) => _apply(
                      _rules.copyWith(
                        mutedKeywords: _addEntry(_rules.mutedKeywords, v),
                      ),
                    ),
                    onRemove: (v) => _apply(
                      _rules.copyWith(
                        mutedKeywords: _rules.mutedKeywords
                            .where((e) => e != v)
                            .toList(),
                      ),
                    ),
                  ),
                  _buildKeywordSection(
                    title:
                        S.of(context)?.ui3PrioritySenders ?? 'Priority senders',
                    icon: Icons.person_outline,
                    entries: _rules.prioritySenders,
                    hint: '@user:server.com',
                    onAdd: (v) => _apply(
                      _rules.copyWith(
                        prioritySenders: _addEntry(_rules.prioritySenders, v),
                      ),
                    ),
                    onRemove: (v) => _apply(
                      _rules.copyWith(
                        prioritySenders: _rules.prioritySenders
                            .where((e) => e != v)
                            .toList(),
                      ),
                    ),
                  ),
                  SettingsGroup(
                    children: [
                      SettingsSwitchRow(
                        title:
                            S.of(context)?.ui3CaseSensitive ?? 'Case sensitive',
                        value: _rules.caseSensitive,
                        onChanged: (v) =>
                            _apply(_rules.copyWith(caseSensitive: v)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildHeaderNote(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.spacing,
        0,
        AppDimensions.spacing,
        AppDimensions.spacing,
      ),
      child: Text(
        text,
        style: AppTextStyles.bodySmall.copyWith(color: context.textSecondary),
      ),
    );
  }

  Widget _buildKeywordSection({
    required String title,
    required IconData icon,
    required List<String> entries,
    required String hint,
    required void Function(String) onAdd,
    required void Function(String) onRemove,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppDimensions.spacingM),
      decoration: chatCardDecoration(context),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
            child: Row(
              children: [
                meIconBox(context, icon),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: AppTextStyles.listTitle.copyWith(
                      color: context.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: S.of(context)?.commonAdd ?? 'Add',
                  icon: Icon(Icons.add, color: AppColors.primaryOf(context)),
                  onPressed: () =>
                      _promptAdd(title: title, hint: hint, onAdd: onAdd),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: entries.isEmpty
                ? Text(
                    S.of(context)?.ui3None ?? 'None',
                    // textTertiary is decorative only (1.7:1 on white).
                    style: AppTextStyles.bodySmall.copyWith(
                      color: context.textSecondary,
                    ),
                  )
                : Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: entries
                        .map(
                          (e) => Chip(
                            label: Text(e),
                            onDeleted: () => onRemove(e),
                            deleteIconColor: context.textSecondary,
                            backgroundColor: context.pageBackground,
                          ),
                        )
                        .toList(),
                  ),
          ),
        ],
      ),
    );
  }
}
