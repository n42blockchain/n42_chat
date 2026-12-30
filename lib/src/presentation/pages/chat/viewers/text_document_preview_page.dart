import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../l10n/app_localizations.dart';

import '../../../../core/services/text_document_loader.dart';
import '../../../../core/services/media_telemetry.dart';
import '../../../widgets/chat/safe_markdown_document.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../widgets/common/common_widgets.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_text_styles.dart';

class TextDocumentPreviewPage extends StatefulWidget {
  final String fileName;
  final String url;
  final Map<String, String>? headers;
  final String? encryptKey;
  final String? encryptIv;
  final String? encryptSha256;

  const TextDocumentPreviewPage({
    super.key,
    required this.fileName,
    required this.url,
    this.headers,
    this.encryptKey,
    this.encryptIv,
    this.encryptSha256,
  });

  @override
  State<TextDocumentPreviewPage> createState() =>
      _TextDocumentPreviewPageState();
}

class _TextDocumentPreviewPageState extends State<TextDocumentPreviewPage> {
  final _loader = TextDocumentLoader();

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  bool _isLoading = true;
  String? _error;
  String _content = '';

  /// Pieces of a long document, laid out only when scrolled to.
  List<String> _chunks = const [];
  static const _linesPerChunk = 40;
  static const _lazyThreshold = 20000;

  @override
  void initState() {
    super.initState();
    _loadDocument();
  }

  Future<void> _loadDocument() async {
    try {
      final content = await _loader.load(
        widget.url,
        headers: widget.headers,
        encryptKey: widget.encryptKey,
        encryptIv: widget.encryptIv,
        encryptSha256: widget.encryptSha256,
      );
      if (!mounted) return;
      final preview = MediaTelemetry.start(
        MediaStage.preview,
        operationId: _loader.operationId,
      );
      setState(() {
        _content = content;
        _chunks = _isMarkdown || content.length <= _lazyThreshold
            ? const []
            : _split(content);
        _isLoading = false;
      });
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => preview.finish(
          mounted ? MediaOutcome.succeeded : MediaOutcome.cancelled,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = S.of(context)?.ui3DocumentPreviewFailed ?? 'Unable to preview this document safely. Check the connection and file size (max 2MB).';
        _isLoading = false;
      });
    }
  }

  static List<String> _split(String content) {
    final lines = content.split('\n');
    return [
      for (var i = 0; i < lines.length; i += _linesPerChunk)
        lines.skip(i).take(_linesPerChunk).join('\n'),
    ];
  }

  void _retry() {
    setState(() {
      _error = null;
      _isLoading = true;
    });
    _loadDocument();
  }

  Future<void> _copyAll() async {
    await Clipboard.setData(ClipboardData(text: _content));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(S.of(context)?.chatCopied ?? 'Copied')),
    );
  }

  bool get _isMarkdown {
    final lowerName = widget.fileName.toLowerCase();
    return lowerName.endsWith('.md') || lowerName.endsWith('.markdown');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: widget.fileName,
        showBackButton: true,
        onBackPressed: () => Navigator.pop(context),
        actions: [
          if (_content.isNotEmpty)
            IconButton(
              tooltip: S.of(context)?.chatCopy ?? 'Copy',
              icon: const Icon(Icons.copy_outlined),
              onPressed: _copyAll,
            ),
        ],
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(
            AppColors.primaryOf(context),
          ),
        ),
      );
    }

    if (_error != null) {
      return N42EmptyState.error(
        title: S.of(context)?.commonLoadFailed ?? 'Failed to load',
        description: _error,
        buttonText: S.of(context)?.commonRetry ?? 'Retry',
        onButtonPressed: _retry,
      );
    }

    const padding = EdgeInsets.all(AppDimensions.spacing);
    if (_isMarkdown) {
      return SafeMarkdownDocument(data: _content);
    }

    final textStyle = TextStyle(
      fontSize: AppFontSize.subheadline,
      height: 1.5,
      color: context.textPrimary,
    );
    if (_chunks.isNotEmpty) {
      return SelectionArea(
        child: ListView.builder(
          padding: padding,
          itemCount: _chunks.length,
          itemBuilder: (context, index) =>
              Text(_chunks[index], style: textStyle),
        ),
      );
    }

    return SingleChildScrollView(
      padding: padding,
      child: SelectableText(_content, style: textStyle),
    );
  }
}
