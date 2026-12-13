import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/utils/external_url_safety.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/services/url_preview_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/chat_colors.dart';
import '../../../core/utils/a11y_l10n.dart';
import '../../../core/theme/app_dimensions.dart';

/// URL 预览组件
///
/// 消息气泡底部附加的预览卡片
class UrlPreviewWidget extends StatefulWidget {
  final String url;
  final UrlPreviewService previewService;

  /// True when the card sits inside the sender's brand-filled bubble: labels
  /// switch to white so they stay readable on the brand fill.
  final bool onBrandFill;

  const UrlPreviewWidget({
    super.key,
    required this.url,
    required this.previewService,
    this.onBrandFill = false,
  });

  @override
  State<UrlPreviewWidget> createState() => _UrlPreviewWidgetState();
}

class _UrlPreviewWidgetState extends State<UrlPreviewWidget> {
  UrlPreviewData? _previewData;
  int _request = 0;
  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _loadPreview();
  }

  @override
  void didUpdateWidget(UrlPreviewWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url ||
        oldWidget.previewService != widget.previewService) {
      _loadPreview();
    }
  }

  Future<void> _loadPreview() async {
    final request = ++_request;
    final uri = parseSafeExternalUri(widget.url);
    _previewData = null;
    if (uri == null || needsLinkReview(uri)) {
      _isLoading = false;
      return;
    }
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final data = await widget.previewService.getPreview(widget.url);
      if (mounted && request == _request) {
        setState(() {
          _previewData = data;
          _isLoading = false;
          _hasError = data == null || data.url != widget.url;
        });
      }
    } catch (e) {
      if (mounted && request == _request) {
        setState(() {
          _isLoading = false;
          _hasError = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final uri = parseSafeExternalUri(widget.url);
    if (uri != null && needsLinkReview(uri)) {
      return TextButton.icon(
        icon: const Icon(Icons.warning_amber),
        label: Text(uri.origin),
        onPressed: () => _review(uri),
      );
    }
    if (_isLoading) {
      return _buildSkeleton(context);
    }

    if (_hasError || _previewData == null) {
      return const SizedBox.shrink();
    }

    return _buildPreview(context, _previewData!);
  }

  Widget _buildSkeleton(BuildContext context) {
    final isDark = context.isDarkMode;

    return Container(
      margin: const EdgeInsets.only(top: AppDimensions.spacingS),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: ChatColors.of(context).subtleFill,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.dividerOf(isDark),
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 12,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.dividerOf(isDark),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  height: 10,
                  width: 120,
                  decoration: BoxDecoration(
                    color: AppColors.dividerOf(isDark),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreview(BuildContext context, UrlPreviewData data) {
    final isDark = context.isDarkMode;
    final onBrand = widget.onBrandFill;
    final destination = Uri.parse(data.url).authority;
    // >= 4.5:1 on the subtle fill (HIG color); plain brand / textSecondary
    // measured about 3.1-3.6:1 there.
    final accent = onBrand
        ? Colors.white
        : AppColors.primaryOnTintOf(
            context,
            over: ChatColors.of(context).bubbleOther,
          );

    return Semantics(
      button: true,
      label: A11yL10n.of(
        context,
      ).openLink(destination),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => _openUrl(data.url),
        child: Container(
          margin: const EdgeInsets.only(top: AppDimensions.spacingS),
          // 44pt minimum hit height for a title-only card (HIG accessibility).
          constraints: const BoxConstraints(minHeight: 44),
          decoration: BoxDecoration(
            color: ChatColors.of(context).subtleFill,
            borderRadius: BorderRadius.circular(AppDimensions.radiusM),
            border: Border(
              left: BorderSide(
                color: onBrand ? Colors.white : AppColors.primaryOf(context),
                width: 3,
              ),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 文本内容
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: AppDimensions.spacingXS,
                        ),
                        child: Text(
                          destination,
                          style: TextStyle(
                            fontSize: 11,
                            color: accent,
                            fontWeight: FontWeight.w500,
                          ),
                          textDirection: TextDirection.ltr,
                        ),
                      ),
                      // 标题
                      if (data.title != null)
                        Text(
                          data.title!,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: onBrand
                                ? Colors.white
                                : AppColors.textPrimaryOf(isDark),
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      // 描述
                      if (data.description != null)
                        Padding(
                          padding: const EdgeInsets.only(
                            top: AppDimensions.spacingXS,
                          ),
                          child: Text(
                            data.description!,
                            style: TextStyle(
                              fontSize: 12,
                              color: onBrand
                                  ? Colors.white
                                  : context.textSupporting,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              // 缩略图
              if (data.imageUrl != null)
                ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(8),
                    bottomRight: Radius.circular(8),
                  ),
                  child: CachedNetworkImage(
                    imageUrl: data.imageUrl!,
                    width: 72,
                    height: 72,
                    fit: BoxFit.cover,
                    errorWidget: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _review(Uri uri) async {
    final request = _request;
    final s = S.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(s?.ui3OpenExternalLinkTitle ?? 'Open external link?'),
        content: Text(uri.origin),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s?.commonCancel ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s?.ui3Open ?? 'Open'),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true && request == _request) {
      await _openUrl(widget.url);
    }
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    if (uri.scheme != 'http' && uri.scheme != 'https') return;
    if (await canLaunchUrl(uri) && mounted && widget.url == url) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}
