import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/services/chat_export_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../domain/entities/message_entity.dart';
import '../../../domain/repositories/message_repository.dart';
import '../../widgets/common/common_widgets.dart';
import '../../../core/theme/app_dimensions.dart';

/// 聊天记录导出页面
class ChatExportPage extends StatefulWidget {
  final String roomName;
  final String? roomId;
  final List<MessageEntity> messages;

  const ChatExportPage({
    super.key,
    required this.roomName,
    this.roomId,
    this.messages = const [],
  });

  @override
  State<ChatExportPage> createState() => _ChatExportPageState();
}

class _ChatExportPageState extends State<ChatExportPage> {
  ExportFormat _format = ExportFormat.html;
  ExportDateRange _dateRange = ExportDateRange.all;
  List<MessageEntity> _messages = const [];
  DateTime? _customStart;
  DateTime? _customEnd;
  bool _isLoadingMessages = false;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    _messages = List<MessageEntity>.from(widget.messages);
    _recount();
    if (widget.roomId != null) {
      _loadMessagesForExport();
    }
  }

  List<MessageEntity> get _filteredMessages {
    return sortMessagesForExport(
      filterMessagesForExport(_messages, _dateRange, _customStart, _customEnd),
    );
  }

  /// Counted once per change; counting means filtering and sorting it all.
  int _filteredCount = 0;

  void _recount() => _filteredCount = _filteredMessages.length;

  Future<void> _loadMessagesForExport() async {
    if (_isLoadingMessages || widget.roomId == null) return;

    setState(() => _isLoadingMessages = true);

    try {
      final repository = getIt<IMessageRepository>();
      var bestMessages = List<MessageEntity>.from(_messages);

      for (final limit in [200, 500, 1000, 2000]) {
        final fetchedMessages = await repository.getMessages(
          widget.roomId!,
          limit: limit,
        );
        if (fetchedMessages.length > bestMessages.length) {
          bestMessages = fetchedMessages;
        }
        if (fetchedMessages.length < limit) {
          break;
        }
      }

      if (mounted) {
        setState(() {
          _messages = bestMessages;
          _recount();
        });
      }
    } catch (_) {
      // 保留已传入的消息列表作为回退
    } finally {
      if (mounted) {
        setState(() => _isLoadingMessages = false);
      }
    }
  }

  void _onDateRangeChanged(ExportDateRange range) {
    setState(() {
      _dateRange = range;
      if (range == ExportDateRange.custom) {
        final now = DateTime.now();
        _customStart ??= DateTime(now.year, now.month, now.day);
        _customEnd ??= DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
      }
      _recount();
    });
  }

  Future<void> _pickCustomDate({required bool isStart}) async {
    final initialDate = isStart
        ? (_customStart ?? DateTime.now())
        : (_customEnd ?? _customStart ?? DateTime.now());
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2015),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (pickedDate == null || !mounted) return;

    setState(() {
      if (isStart) {
        _customStart = DateTime(
          pickedDate.year,
          pickedDate.month,
          pickedDate.day,
        );
        if (_customEnd != null && _customEnd!.isBefore(_customStart!)) {
          _customEnd = DateTime(
            pickedDate.year,
            pickedDate.month,
            pickedDate.day,
            23,
            59,
            59,
            999,
          );
        }
      } else {
        _customEnd = DateTime(
          pickedDate.year,
          pickedDate.month,
          pickedDate.day,
          23,
          59,
          59,
          999,
        );
      }
      _recount();
    });
  }

  Future<void> _export() async {
    var completedWithExit = false;
    setState(() => _isExporting = true);

    try {
      await ChatExportService.instance.exportAndShare(
        messages: _messages,
        roomName: widget.roomName,
        format: _format,
        dateRange: _dateRange,
        customStart: _customStart,
        customEnd: _customEnd,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              S.of(context)?.chatExportSuccess ?? 'Export successful',
            ),
          ),
        );
        completedWithExit = true;
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              S.of(context)?.chatExportFailed(e.toString()) ??
                  'Export failed: $e',
            ),
          ),
        );
      }
    } finally {
      if (mounted && !completedWithExit) {
        setState(() => _isExporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: S.of(context)?.chatExportTitle ?? 'Export Chat',
        showBackButton: true,
        onBackPressed: () => Navigator.pop(context),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: AppDimensions.spacing),
        children: [
          // 导出格式
          _buildSection(
            title: S.of(context)?.chatExportFormat ?? 'Export Format',
            child: RadioGroup<ExportFormat>(
              groupValue: _format,
              onChanged: (v) => setState(() => _format = v!),
              child: Column(
                children: [
                  _buildRadioTile(
                    title: 'HTML',
                    subtitle:
                        S.of(context)?.chatExportHtmlDesc ??
                        'Readable in any browser with styled layout',
                    value: ExportFormat.html,
                  ),
                  Divider(height: 1, indent: 56, color: context.dividerThin),
                  _buildRadioTile(
                    title: 'JSON',
                    subtitle:
                        S.of(context)?.chatExportJsonDesc ??
                        'Machine-readable structured data format',
                    value: ExportFormat.json,
                  ),
                  Divider(height: 1, indent: 56, color: context.dividerThin),
                  _buildRadioTile(
                    title: 'TXT',
                    subtitle: S.of(context)?.ui3ExportTxtDesc ?? 'Plain-text transcript for notes, backup, or compliance review',
                    value: ExportFormat.txt,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: AppDimensions.spacingXL),

          // 日期范围
          _buildSection(
            title: S.of(context)?.chatExportDateRange ?? 'Date Range',
            child: RadioGroup<ExportDateRange>(
              groupValue: _dateRange,
              onChanged: (v) => _onDateRangeChanged(v!),
              child: Column(
                children: [
                  for (final range in [
                    (
                      ExportDateRange.all,
                      S.of(context)?.chatExportAll ?? 'All Messages',
                    ),
                    (
                      ExportDateRange.lastWeek,
                      S.of(context)?.chatExportLastWeek ?? 'Last 7 Days',
                    ),
                    (
                      ExportDateRange.lastMonth,
                      S.of(context)?.chatExportLastMonth ?? 'Last Month',
                    ),
                    (
                      ExportDateRange.last3Months,
                      S.of(context)?.chatExportLast3Months ?? 'Last 3 Months',
                    ),
                    (
                      ExportDateRange.custom,
                      S.of(context)?.ui3ExportCustomRange ?? 'Custom Range',
                    ),
                  ]) ...[
                    _buildRadioTile(title: range.$2, value: range.$1),
                    if (range.$1 != ExportDateRange.custom)
                      Divider(
                        height: 1,
                        indent: 56,
                        color: context.dividerThin,
                      ),
                  ],
                  if (_dateRange == ExportDateRange.custom) ...[
                    _buildDateTile(
                      label: S.of(context)?.ui3ExportStart ?? 'Start',
                      value: _customStart,
                      onTap: () => _pickCustomDate(isStart: true),
                    ),
                    _buildDateTile(
                      label: S.of(context)?.ui3ExportEnd ?? 'End',
                      value: _customEnd,
                      onTap: () => _pickCustomDate(isStart: false),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.spacing),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 统计信息
              Text(
                '${S.of(context)?.chatExportMessageCount ?? "Messages to export"}: $_filteredCount / ${_messages.length}',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: context.textPrimary,
                ),
              ),
              if (_isLoadingMessages) ...[
                const SizedBox(height: AppDimensions.spacingXS),
                Text(
                  S.of(context)?.ui3ExportLoadingHistory ??
                      'Loading more chat history for export...',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: context.textSupporting,
                  ),
                ),
              ],
              const SizedBox(height: AppDimensions.spacingM),
              N42Button.primary(
                text: S.of(context)?.chatExportButton ?? 'Export & Share',
                size: N42ButtonSize.large,
                isLoading: _isExporting || _isLoadingMessages,
                onPressed: _filteredCount == 0 ? null : _export,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSection({required String title, required Widget child}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.spacing),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: AppDimensions.spacingS),
            child: Text(
              title,
              style: AppTextStyles.bodySmall.copyWith(
                color: context.textSupporting,
              ),
            ),
          ),
          Container(
            decoration: chatCardDecoration(context),
            clipBehavior: Clip.antiAlias,
            child: Material(type: MaterialType.transparency, child: child),
          ),
        ],
      ),
    );
  }

  Widget _buildRadioTile<T>({
    required String title,
    String? subtitle,
    required T value,
  }) {
    return RadioListTile<T>(
      title: Text(
        title,
        style: AppTextStyles.bodyMedium.copyWith(color: context.textPrimary),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: AppTextStyles.bodySmall.copyWith(
                color: context.textSupporting,
              ),
            )
          : null,
      value: value,
      activeColor: AppColors.primaryOf(context),
    );
  }

  Widget _buildDateTile({
    required String label,
    required DateTime? value,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(
        Icons.calendar_today_outlined,
        size: AppDimensions.spacingL,
        color: context.textSecondary,
      ),
      title: Text(
        '$label: ${value != null ? _formatDate(value) : (S.of(context)?.ui3ExportSelectDate ?? 'Select date')}',
        style: AppTextStyles.bodyMedium.copyWith(color: context.textPrimary),
      ),
      trailing: Icon(AppIcons.chevron, color: context.textTertiary),
      onTap: onTap,
    );
  }

  String _formatDate(DateTime value) {
    return '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
  }
}
