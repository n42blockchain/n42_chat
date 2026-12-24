import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/message_entity.dart';
import '../../../domain/entities/search_result_entity.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../widgets/common/chat_filter_chip.dart';
import '../../widgets/common/common_widgets.dart';

/// Returns null when the sheet is dismissed and an empty filter when it was
/// applied without conditions.
Future<MessageSearchFilter?> showMessageSearchFilterSheet(
  BuildContext context, {
  required MessageSearchFilter currentFilter,
}) {
  return showModalBottomSheet<MessageSearchFilter?>(
    context: context,
    isScrollControlled: true,
    // 全局 BottomSheetTheme 开启了拖拽横杠；透明背景上它会变成一条
    // 悬在搜索栏上的黑色横杠，这里显式关闭并限制弹窗高度。
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.of(context).size.height * 0.72,
    ),
    builder: (sheetContext) {
      return _SearchMessageFilterSheet(currentFilter: currentFilter);
    },
  );
}

class _SearchMessageFilterSheet extends StatefulWidget {
  final MessageSearchFilter currentFilter;

  const _SearchMessageFilterSheet({required this.currentFilter});

  @override
  State<_SearchMessageFilterSheet> createState() =>
      _SearchMessageFilterSheetState();
}

class _SearchMessageFilterSheetState extends State<_SearchMessageFilterSheet> {
  late final TextEditingController _senderController;
  late MessageType? _messageType;
  late bool _onlyFromMe;
  late bool _hasMediaOnly;
  late _RelativeDateFilter _relativeDate;

  @override
  void initState() {
    super.initState();
    _senderController = TextEditingController(
      text: widget.currentFilter.senderId ?? '',
    );
    _messageType = widget.currentFilter.messageType;
    _onlyFromMe = widget.currentFilter.onlyFromMe;
    _hasMediaOnly = widget.currentFilter.hasMediaOnly;
    _relativeDate = _RelativeDateFilter.fromSentAfter(
      widget.currentFilter.sentAfter,
    );
  }

  @override
  void dispose() {
    _senderController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Material(
        color: context.surfaceColor,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppDimensions.dialogRadius),
        ),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.spacing),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n?.ui3MessageFilters ?? 'Message Filters',
                          style: AppTextStyles.headlineSmall.copyWith(
                            color: context.textPrimary,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _clearAll,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primaryOf(context),
                        ),
                        child: Text(l10n?.commonClear ?? 'Clear'),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.spacingM),
                  TextField(
                    controller: _senderController,
                    cursorColor: Theme.of(context).colorScheme.primary,
                    decoration: InputDecoration(
                      labelText: l10n?.ui3SenderUserId ?? 'Sender User ID',
                      hintText: '@alice:example.com',
                      labelStyle: TextStyle(color: context.textSecondary),
                      prefixIcon: Icon(
                        Icons.alternate_email,
                        color: AppColors.primaryOnTintOf(context),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusL,
                        ),
                        borderSide: BorderSide(color: context.dividerColor),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusL,
                        ),
                        borderSide: BorderSide(color: context.dividerColor),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusL,
                        ),
                        borderSide: BorderSide(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spacing),
                  Text(
                    l10n?.ui3FilterType ?? 'Type',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: context.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spacingS),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildTypeChip(
                        context,
                        null,
                        l10n?.ui3FilterAny ?? 'Any',
                      ),
                      _buildTypeChip(
                        context,
                        MessageType.text,
                        l10n?.favoriteText ?? 'Text',
                      ),
                      _buildTypeChip(
                        context,
                        MessageType.image,
                        l10n?.ui3FilterImage ?? 'Image',
                      ),
                      _buildTypeChip(
                        context,
                        MessageType.video,
                        l10n?.chatVideoTitle ?? 'Video',
                      ),
                      _buildTypeChip(
                        context,
                        MessageType.audio,
                        l10n?.mediaAudio ?? 'Audio',
                      ),
                      _buildTypeChip(
                        context,
                        MessageType.file,
                        l10n?.commonFileLabel ?? 'File',
                      ),
                      _buildTypeChip(
                        context,
                        MessageType.poll,
                        l10n?.commonPoll ?? 'Poll',
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.spacing),
                  Text(
                    l10n?.ui3FilterTime ?? 'Time',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: context.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spacingS),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _RelativeDateFilter.values.map((value) {
                      final selected = value == _relativeDate;
                      return ChatFilterChip(
                        label:
                            switch (value) {
                              _RelativeDateFilter.anytime => l10n?.ui3AnyTime,
                              _RelativeDateFilter.last24Hours => null,
                              _RelativeDateFilter.last7Days =>
                                l10n?.storageDays(7),
                              _RelativeDateFilter.last30Days =>
                                l10n?.storageDays(30),
                            } ??
                            value.label,
                        selected: selected,
                        onSelected: (_) =>
                            setState(() => _relativeDate = value),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: AppDimensions.spacingS),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeColor: AppColors.primaryFillOf(context),
                    title: Text(
                      l10n?.ui3OnlyMyMessages ?? 'Only my messages',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: context.textPrimary,
                      ),
                    ),
                    value: _onlyFromMe,
                    onChanged: (value) => setState(() => _onlyFromMe = value),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeColor: AppColors.primaryFillOf(context),
                    title: Text(
                      l10n?.ui3MediaOnly ?? 'Media only',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: context.textPrimary,
                      ),
                    ),
                    value: _hasMediaOnly,
                    onChanged: (value) => setState(() => _hasMediaOnly = value),
                  ),
                  const SizedBox(height: AppDimensions.spacingS),
                  N42Button.primary(
                    text: l10n?.ui3Apply ?? 'Apply',
                    onPressed: _apply,
                    expanded: true,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTypeChip(BuildContext context, MessageType? type, String label) {
    return ChatFilterChip(
      label: label,
      selected: _messageType == type,
      onSelected: (_) => setState(() => _messageType = type),
    );
  }

  void _clearAll() {
    setState(() {
      _senderController.clear();
      _messageType = null;
      _onlyFromMe = false;
      _hasMediaOnly = false;
      _relativeDate = _RelativeDateFilter.anytime;
    });
  }

  void _apply() {
    final now = DateTime.now();
    DateTime? sentAfter;
    switch (_relativeDate) {
      case _RelativeDateFilter.anytime:
        sentAfter = null;
        break;
      case _RelativeDateFilter.last24Hours:
        sentAfter = now.subtract(const Duration(hours: 24));
        break;
      case _RelativeDateFilter.last7Days:
        sentAfter = now.subtract(const Duration(days: 7));
        break;
      case _RelativeDateFilter.last30Days:
        sentAfter = now.subtract(const Duration(days: 30));
        break;
    }

    final senderId = _senderController.text.trim();
    final filter = MessageSearchFilter(
      senderId: senderId.isEmpty ? null : senderId,
      messageType: _messageType,
      sentAfter: sentAfter,
      onlyFromMe: _onlyFromMe,
      hasMediaOnly: _hasMediaOnly,
    );

    Navigator.of(context).pop(filter);
  }
}

enum _RelativeDateFilter {
  anytime('Any time'),
  last24Hours('24h'),
  last7Days('7d'),
  last30Days('30d');

  final String label;

  const _RelativeDateFilter(this.label);

  static _RelativeDateFilter fromSentAfter(DateTime? sentAfter) {
    if (sentAfter == null) {
      return _RelativeDateFilter.anytime;
    }

    // The start time was fixed when the filter was applied, so the distance to
    // it keeps growing: match the closest range instead of an exact one.
    final days = DateTime.now().difference(sentAfter).inDays;
    if (days < 3) return _RelativeDateFilter.last24Hours;
    if (days < 18) return _RelativeDateFilter.last7Days;
    return _RelativeDateFilter.last30Days;
  }
}
