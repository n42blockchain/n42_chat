import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/date_utils.dart' as chat_date;
import '../../../domain/entities/search_result_entity.dart';
import '../../widgets/common/common_widgets.dart';
import '../../../core/theme/app_dimensions.dart';

/// 搜索结果列表项
class SearchResultTile extends StatelessWidget {
  final SearchResultItem item;
  final VoidCallback? onTap;

  const SearchResultTile({super.key, required this.item, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.surfaceColor,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spacing,
            vertical: AppDimensions.spacingM,
          ),
          child: Row(
            children: [
              // 头像
              N42Avatar(imageUrl: item.avatarUrl, name: item.title, size: 48),

              const SizedBox(width: AppDimensions.spacingM),

              // 内容
              Expanded(child: _buildContent(context)),

              const SizedBox(width: AppDimensions.spacingM),

              // 时间/类型标签
              _buildTrailing(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 标题（带高亮）
        HighlightedText(
          item.title,
          keyword: item.matchedKeyword,
          style: AppTextStyles.conversationName.copyWith(
            color: context.textPrimary,
          ),
        ),

        const SizedBox(height: AppDimensions.spacingXS),

        // 内容（消息搜索）或副标题
        if (item.type == SearchResultType.message &&
            item.matchedContent != null)
          HighlightedText(
            item.matchedContent!,
            keyword: item.matchedKeyword,
            style: AppTextStyles.listSubtitle.copyWith(
              color: context.textSupporting,
            ),
            maxLines: 2,
          )
        else if (item.subtitle?.isNotEmpty ?? false)
          Text(
            item.subtitle!,
            style: AppTextStyles.listSubtitle.copyWith(
              color: context.textSupporting,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
      ],
    );
  }

  Widget _buildTrailing(BuildContext context) {
    final style = AppTextStyles.conversationTime.copyWith(
      color: context.textSupporting,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (item.timestamp != null) ...[
          Text(
            chat_date.N42DateUtils.formatConversationTime(item.timestamp!),
            style: style,
          ),
          const SizedBox(height: AppDimensions.spacingXS),
        ],
        Text(_getTypeLabel(context), style: style),
      ],
    );
  }

  String _getTypeLabel(BuildContext context) {
    switch (item.type) {
      case SearchResultType.contact:
        return S.of(context)?.searchContactLabel ?? 'Contact';
      case SearchResultType.group:
        return S.of(context)?.searchGroupLabel ?? 'Group';
      case SearchResultType.conversation:
        return S.of(context)?.searchConversationLabel ?? 'Conversation';
      case SearchResultType.message:
        return S.of(context)?.searchMessageLabel ?? 'Message';
      case SearchResultType.all:
        return '';
    }
  }
}

/// Text with every occurrence of [keyword] in the brand color.
class HighlightedText extends StatelessWidget {
  const HighlightedText(
    this.text, {
    super.key,
    required this.keyword,
    required this.style,
    this.maxLines = 1,
  });

  final String text;
  final String? keyword;
  final TextStyle style;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final keyword = this.keyword?.trim() ?? '';
    final spans = <TextSpan>[];
    var end = 0;
    if (keyword.isNotEmpty) {
      final highlight = TextStyle(
        color: AppColors.primaryOnTintOf(context),
        fontWeight: FontWeight.w600,
      );
      // Match on the text itself: lowercasing can change its length and shift
      // the offsets.
      final matches = RegExp(
        RegExp.escape(keyword),
        caseSensitive: false,
        unicode: true,
      ).allMatches(text);
      for (final match in matches) {
        spans
          ..add(TextSpan(text: text.substring(end, match.start)))
          ..add(TextSpan(text: match[0], style: highlight));
        end = match.end;
      }
    }
    spans.add(TextSpan(text: text.substring(end)));
    return Text.rich(
      TextSpan(children: spans),
      style: style,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
  }
}
