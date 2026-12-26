import 'package:flutter/material.dart';

import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../widgets/common/common_widgets.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../domain/entities/message_entity.dart';
import '../../../domain/entities/conversation_entity.dart';
import '../../../domain/repositories/chat_catch_up_repository.dart';
import '../../../domain/repositories/conversation_repository.dart';
import '../../widgets/common/common_widgets.dart';

class HistorySharePage extends StatefulWidget {
  final String roomId;
  final List<MessageEntity> messages;
  final IChatCatchUpRepository repository;
  final IConversationRepository conversations;
  const HistorySharePage({
    super.key,
    required this.roomId,
    required this.messages,
    required this.repository,
    required this.conversations,
  });
  @override
  State<HistorySharePage> createState() => _HistorySharePageState();
}

class _HistorySharePageState extends State<HistorySharePage> {
  final _selected = <String>{};
  final _maxMessages = TextEditingController(text: '20');
  final _maxHours = TextEditingController(text: '168');
  @override
  void dispose() {
    _maxMessages.dispose();
    _maxHours.dispose();
    super.dispose();
  }

  ConversationEntity? _target;
  late final Future<List<ConversationEntity>> _rooms;
  bool _busy = false;
  late Future<List<HistoryShareRecovery>> _recoveries;
  String? _result;
  HistoryShareDraft? _draft;
  HistoryShareStatus? _status;
  @override
  void initState() {
    super.initState();
    _rooms = widget.conversations.getConversations();
    _recoveries = widget.repository.pendingHistory(widget.roomId);
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _result = null;
    });
    try {
      await action();
    } catch (_) {
      if (mounted) setState(() => _result = S.of(context)!.chatHistoryFailed);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _recoveries = widget.repository.pendingHistory(widget.roomId);
        });
      }
    }
  }

  Future<void> _policy(bool enabled) => _run(() async {
    final l = S.of(context)!;
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.dialogRadius),
        ),
        // Keeps both number fields and the actions reachable with the
        // keyboard open.
        scrollable: true,
        title: Text(l.chatHistoryPolicy),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l.chatHistoryPolicyDetail),
            TextField(
              controller: _maxMessages,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l.chatHistoryMaxMessages),
            ),
            TextField(
              controller: _maxHours,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l.chatHistoryMaxHours),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.commonCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryFillOf(context),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.commonConfirm),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    await widget.repository.setHistorySharing(
      widget.roomId,
      enabled: enabled,
      maxMessages: int.tryParse(_maxMessages.text) ?? 0,
      maxAgeHours: int.tryParse(_maxHours.text) ?? 0,
    );
    if (mounted) setState(() => _result = l.chatHistoryPolicySaved);
  });
  Future<void> _preview() => _run(() async {
    final target = _target!;
    final draft = await widget.repository.previewHistory(
      roomId: widget.roomId,
      targetRoomId: target.id,
      recipient: target.directUserId!,
      eventIds: _selected.toList(),
    );
    if (mounted) {
      setState(() {
        _draft = draft;
        _status = null;
      });
    }
  });
  Future<void> _send() => _run(() async {
    final result = await widget.repository.shareHistory(_draft!);
    if (mounted) {
      setState(() {
        _status = result;
        _result = result == HistoryShareStatus.completed
            ? S.of(context)!.chatHistoryCompleted
            : S.of(context)!.chatHistoryPending;
      });
    }
  });
  String _time(DateTime value) {
    final local = value.toLocal();
    final material = MaterialLocalizations.of(context);
    return '${material.formatShortDate(local)} ${material.formatTimeOfDay(TimeOfDay.fromDateTime(local), alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context))}';
  }

  @override
  Widget build(BuildContext context) {
    final l = S.of(context)!;
    final draft = _draft;
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        backgroundColor: context.pageBackground,
        appBar: N42AppBar(
          title: l.chatHistoryShare,
          showBackButton: true,
          onBackPressed: () => Navigator.maybePop(context),
        ),
        body: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(AppDimensions.spacing),
              sliver: SliverList.list(
                children: [
                  _buildPolicyCard(l),
                  _buildRecoveries(l),
                  const SizedBox(height: AppDimensions.spacingXL),
                  if (draft == null)
                    _buildRecipientPicker(l)
                  else
                    _buildDraftSummary(l, draft),
                ],
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.spacing,
                0,
                AppDimensions.spacing,
                AppDimensions.spacing,
              ),
              sliver: draft == null
                  ? _buildSelection(l)
                  : _buildMessages(
                      draft.messages,
                      (m) => ListTile(
                        title: _messageText(m),
                        subtitle: _messageSource(m),
                      ),
                    ),
            ),
          ],
        ),
        bottomNavigationBar: _buildBottomBar(l, draft),
      ),
    );
  }

  Widget _card(Widget child) => Container(
    decoration: chatCardDecoration(context),
    clipBehavior: Clip.antiAlias,
    child: Material(type: MaterialType.transparency, child: child),
  );

  Widget _buildPolicyCard(S l) => _card(
    Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.spacing,
        AppDimensions.spacing,
        AppDimensions.spacing,
        AppDimensions.spacingXS,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.chatHistoryExplanation,
            style: AppTextStyles.bodyMedium.copyWith(
              color: context.textPrimary,
            ),
          ),
          Wrap(
            spacing: AppDimensions.spacingS,
            children: [
              TextButton(
                onPressed: _busy ? null : () => _policy(true),
                child: Text(l.chatHistoryEnable),
              ),
              TextButton(
                onPressed: _busy ? null : () => _policy(false),
                child: Text(l.chatHistoryDisable),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _buildRecoveries(S l) => FutureBuilder<List<HistoryShareRecovery>>(
    future: _recoveries,
    builder: (_, snapshot) {
      final records = snapshot.data ?? const <HistoryShareRecovery>[];
      if (records.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: AppDimensions.spacing),
        child: _card(
          Column(
            children: [
              for (final record in records)
                ListTile(
                  title: Text(record.recipient),
                  subtitle: Text(l.chatHistoryPending),
                  trailing: TextButton(
                    onPressed: _busy
                        ? null
                        : () => _run(() async {
                            final result = await widget.repository
                                .reconcileBatch(record);
                            if (mounted) {
                              setState(
                                () => _result =
                                    result == HistoryShareStatus.completed
                                    ? l.chatHistoryCompleted
                                    : l.chatHistoryPending,
                              );
                            }
                          }),
                    child: Text(l.chatHistoryReconcile),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );

  Widget _buildRecipientPicker(S l) => _card(
    Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spacing,
        vertical: AppDimensions.spacingXS,
      ),
      child: FutureBuilder<List<ConversationEntity>>(
        future: _rooms,
        builder: (_, snapshot) {
          if (snapshot.hasError) return Text(l.chatHistoryFailed);
          if (!snapshot.hasData) return const LinearProgressIndicator();
          final rooms = snapshot.data!
              .where(
                (r) =>
                    r.isDirect &&
                    r.isEncrypted &&
                    r.directUserId != null &&
                    r.id != widget.roomId,
              )
              .toList();
          return DropdownButton<ConversationEntity>(
            isExpanded: true,
            underline: const SizedBox.shrink(),
            value: _target,
            hint: Text(l.chatHistoryRecipient),
            items: rooms
                .map(
                  (r) => DropdownMenuItem(
                    value: r,
                    child: Text(
                      '${r.name} (${r.directUserId})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: _busy ? null : (r) => setState(() => _target = r),
          );
        },
      ),
    ),
  );

  Widget _buildDraftSummary(S l, HistoryShareDraft draft) {
    final times = draft.messages.map((m) => m.timestamp).toList()..sort();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          draft.recipient,
          style: AppTextStyles.headlineSmall.copyWith(
            color: context.textPrimary,
          ),
        ),
        const SizedBox(height: AppDimensions.spacingXS),
        Text(
          '${draft.messages.length} ${l.chatHistoryMessages}\n${_time(times.first)} – ${_time(times.last)}',
          style: AppTextStyles.bodySmall.copyWith(
            color: context.textSupporting,
          ),
        ),
      ],
    );
  }

  Widget _buildSelection(S l) {
    final messages = widget.messages
        .where(
          (m) => m.roomId == widget.roomId && m.isText && !m.isSelfDestructing,
        )
        .toList();
    if (messages.isEmpty) {
      return SliverToBoxAdapter(child: N42EmptyState(title: l.chatNoMessages));
    }
    return _buildMessages(
      messages,
      (m) => CheckboxListTile(
        value: _selected.contains(m.id),
        title: _messageText(m, maxLines: 3),
        subtitle: _messageSource(m),
        onChanged: _busy
            ? null
            : (value) => setState(() {
                if (value == true) {
                  _selected.add(m.id);
                } else {
                  _selected.remove(m.id);
                }
              }),
      ),
    );
  }

  /// One card that builds only the rows on screen; a room can hold thousands.
  Widget _buildMessages(
    List<MessageEntity> messages,
    Widget Function(MessageEntity message) buildRow,
  ) => SliverList.builder(
    itemCount: messages.length,
    itemBuilder: (_, index) => Material(
      color: context.surfaceColor,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.vertical(
        top: index == 0
            ? const Radius.circular(AppDimensions.cardRadius)
            : Radius.zero,
        bottom: index == messages.length - 1
            ? const Radius.circular(AppDimensions.cardRadius)
            : Radius.zero,
      ),
      child: buildRow(messages[index]),
    ),
  );

  Widget _messageText(MessageEntity message, {int? maxLines}) => Text(
    message.content,
    maxLines: maxLines,
    overflow: maxLines == null ? null : TextOverflow.ellipsis,
    style: AppTextStyles.bodyMedium.copyWith(color: context.textPrimary),
  );

  Widget _messageSource(MessageEntity message) => Text(
    '${message.senderId} · ${_time(message.timestamp)}',
    style: AppTextStyles.bodySmall.copyWith(color: context.textSupporting),
  );

  Widget _buildBottomBar(S l, HistoryShareDraft? draft) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.all(AppDimensions.spacing),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_result != null || draft != null) ...[
            Text(
              _result ?? l.chatHistoryConfirmDetail,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: AppDimensions.spacingM),
          ],
          if (draft == null)
            N42Button.primary(
              text: l.chatHistoryReview,
              size: N42ButtonSize.large,
              isLoading: _busy,
              onPressed: _target == null || _selected.isEmpty ? null : _preview,
            )
          else ...[
            N42Button.primary(
              text: l.commonConfirm,
              size: N42ButtonSize.large,
              isLoading: _busy,
              onPressed: _status == HistoryShareStatus.completed ? null : _send,
            ),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => _run(() async {
                          final status = await widget.repository
                              .reconcileHistory(draft);
                          if (mounted) {
                            setState(() {
                              _status = status;
                              _result = status == HistoryShareStatus.completed
                                  ? l.chatHistoryCompleted
                                  : l.chatHistoryPending;
                            });
                          }
                        }),
                  child: Text(l.chatHistoryReconcile),
                ),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                          _draft = null;
                          _status = null;
                        }),
                  child: Text(l.commonCancel),
                ),
              ],
            ),
          ],
        ],
      ),
    ),
  );
}
