import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/article_reader_utils.dart';
import '../../../core/utils/message_markdown_utils.dart';
import '../../widgets/common/common_widgets.dart';
import '../../../core/theme/app_dimensions.dart';

/// 长文阅读模式
///
/// 把频道长文/长消息以「阅读器」排版呈现：限定阅读宽度、放大行距、可调字号
/// （持久化）、Markdown 富排版、估算阅读时长。提升公众号/订阅号文章阅读体验。
class ArticleReaderPage extends StatefulWidget {
  final String content;
  final String? title;

  const ArticleReaderPage({super.key, required this.content, this.title});

  @override
  State<ArticleReaderPage> createState() => _ArticleReaderPageState();
}

class _ArticleReaderPageState extends State<ArticleReaderPage> {
  static const String _fontScaleKey = 'n42.chat.article_font_scale';
  static const double _minScale = 0.8;
  static const double _maxScale = 1.6;

  double _fontScale = 1.0;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadScale();
  }

  Future<void> _loadScale() async {
    double? saved;
    try {
      final prefs = await SharedPreferences.getInstance();
      saved = prefs.getDouble(_fontScaleKey);
    } catch (_) {
      // A lost preference must not leave the article blank.
    }
    if (!mounted) return;
    setState(() {
      _fontScale = (saved ?? 1.0).clamp(_minScale, _maxScale);
      _loaded = true;
    });
  }

  Future<void> _setScale(double scale) async {
    final clamped = scale.clamp(_minScale, _maxScale);
    setState(() => _fontScale = clamped);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_fontScaleKey, clamped);
  }

  @override
  Widget build(BuildContext context) {
    final title = (widget.title?.trim().isNotEmpty ?? false)
        ? widget.title!.trim()
        : ArticleReaderUtils.extractTitle(widget.content);
    final minutes = ArticleReaderUtils.estimateReadingMinutes(widget.content);
    final display = sanitizeMarkdownDisplayText(widget.content);
    final l10n = S.of(context);

    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: l10n?.chatReadingMode ?? 'Reading mode',
        showBackButton: true,
        onBackPressed: () => Navigator.pop(context),
        actions: [
          IconButton(
            tooltip: l10n?.a11yDecreaseTextSize ?? 'Decrease text size',
            onPressed: _fontScale <= _minScale
                ? null
                : () => _setScale(_fontScale - 0.1),
            icon: const Text('A', style: TextStyle(fontSize: 14)),
          ),
          IconButton(
            tooltip: l10n?.a11yIncreaseTextSize ?? 'Increase text size',
            onPressed: _fontScale >= _maxScale
                ? null
                : () => _setScale(_fontScale + 0.1),
            icon: const Text('A', style: TextStyle(fontSize: 20)),
          ),
        ],
      ),
      body: !_loaded
          ? const SizedBox.shrink()
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: ListView(
                  padding: const EdgeInsets.all(AppDimensions.spacing),
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 26 * _fontScale,
                        height: 1.3,
                        fontWeight: FontWeight.w700,
                        color: context.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spacingS),
                    Row(
                      children: [
                        Icon(
                          Icons.schedule,
                          size: AppDimensions.spacing,
                          color: context.textSecondary,
                        ),
                        const SizedBox(width: AppDimensions.spacingXS),
                        Text(
                          l10n?.ui3MinutesRead(minutes) ?? '$minutes min read',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: context.textSupporting,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.spacingXL),
                    MarkdownBody(
                      data: display,
                      selectable: true,
                      softLineBreak: true,
                      onTapLink: (text, href, title) async {
                        if (href == null) return;
                        final uri = Uri.tryParse(href);
                        if (uri != null && await canLaunchUrl(uri)) {
                          await launchUrl(
                            uri,
                            mode: LaunchMode.externalApplication,
                          );
                        }
                      },
                      styleSheet: _readerStyle(context, _fontScale),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  MarkdownStyleSheet _readerStyle(BuildContext context, double scale) {
    final base = MarkdownStyleSheet.fromTheme(Theme.of(context));
    final body = TextStyle(
      fontSize: 17 * scale,
      height: 1.7,
      color: context.textPrimary,
    );
    return base.copyWith(
      p: body,
      listBullet: body,
      h1: TextStyle(
        fontSize: 24 * scale,
        height: 1.4,
        fontWeight: FontWeight.w700,
      ),
      h2: TextStyle(
        fontSize: 21 * scale,
        height: 1.4,
        fontWeight: FontWeight.w700,
      ),
      h3: TextStyle(
        fontSize: 19 * scale,
        height: 1.4,
        fontWeight: FontWeight.w600,
      ),
      blockquoteDecoration: BoxDecoration(
        color: AppColors.primaryOf(context).withValues(alpha: 0.06),
        border: Border(
          left: BorderSide(color: AppColors.primaryOf(context), width: 3),
        ),
      ),
      blockquotePadding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
    );
  }
}
