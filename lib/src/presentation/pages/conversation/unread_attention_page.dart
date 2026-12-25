import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../domain/entities/conversation_entity.dart';
import '../../../domain/repositories/chat_catch_up_repository.dart';
import '../../widgets/common/common_widgets.dart';
import '../../widgets/common/me_style_widgets.dart';

class UnreadAttentionPage extends StatefulWidget {
  final IChatCatchUpRepository repository;
  final List<ConversationEntity> conversations;
  final void Function(ConversationEntity) onOpen;
  const UnreadAttentionPage({
    super.key,
    required this.repository,
    required this.conversations,
    required this.onOpen,
  });
  @override
  State<UnreadAttentionPage> createState() => _UnreadAttentionPageState();
}

class _UnreadAttentionPageState extends State<UnreadAttentionPage> {
  final _results = <String, UnreadAttention>{};
  bool _loading = true;
  int _run = 0;
  @override
  void initState() {
    super.initState();
    _scan();
  }

  Future<void> _scan() async {
    final run = ++_run;
    setState(() {
      _loading = true;
      _results.clear();
    });
    for (final room in widget.conversations.where(
      (c) => c.isGroup && !c.isInvite && !c.isHidden,
    )) {
      if (!mounted || run != _run) return;
      UnreadAttention result;
      try {
        result = await widget.repository.unreadAttention(
          room.id,
          isCancelled: () => !mounted || run != _run,
        );
      } catch (_) {
        result = const UnreadAttention();
      }
      if (!mounted || run != _run) return;
      setState(() => _results[room.id] = result);
    }
    if (mounted && run == _run) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = S.of(context)!;
    final visible = widget.conversations.where((c) {
      final r = _results[c.id];
      return r != null &&
          (!r.complete || r.mentions.isNotEmpty || r.replies.isNotEmpty);
    }).toList();
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: l.chatUnreadAttention,
        actions: [
          IconButton(
            onPressed: _loading ? null : _scan,
            icon: Icon(Icons.refresh, color: AppColors.primaryOf(context)),
            tooltip: l.chatScanAgain,
          ),
        ],
      ),
      body: Column(
        children: [
          if (_loading) const LinearProgressIndicator(),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.spacing,
              AppDimensions.spacingM,
              AppDimensions.spacing,
              AppDimensions.spacingS,
            ),
            child: Text(
              l.chatUnreadScope,
              style: TextStyle(fontSize: 13, color: context.textSecondary),
            ),
          ),
          if (!_loading && visible.isEmpty)
            Expanded(child: N42EmptyState.noData(title: l.chatNoMessages)),
          if (visible.isNotEmpty)
            Expanded(
              child: ListView(
                padding: mePagePadding.copyWith(top: 0),
                children: [
                  meGroupCard(
                    context,
                    children: [
                      for (var i = 0; i < visible.length; i++) ...[
                        if (i > 0) meDivider(context, endIndent: 0),
                        meMenuItem(
                          context,
                          icon: Icons.chat_bubble_outline,
                          title: visible[i].name,
                          subtitle:
                              '${l.chatCatchUpMentions}: ${_results[visible[i].id]!.mentions.length} · ${l.chatCatchUpReplies}: ${_results[visible[i].id]!.replies.length}'
                              '${_results[visible[i].id]!.complete ? '' : '\n${l.chatScanIncomplete}'}',
                          onTap: () {
                            Navigator.pop(context);
                            widget.onOpen(visible[i]);
                          },
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
