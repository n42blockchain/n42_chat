import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../../l10n/app_localizations.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../widgets/common/common_widgets.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_text_styles.dart';

/// PDF 文件查看器
///
/// 支持从本地文件路径或网络 URL 加载 PDF
class PdfViewerPage extends StatefulWidget {
  /// 本地文件路径
  final String? filePath;

  /// 网络 URL
  final String? url;

  /// 文件名
  final String fileName;

  /// HTTP 头（用于认证媒体）
  final Map<String, String>? headers;

  const PdfViewerPage({
    super.key,
    this.filePath,
    this.url,
    required this.fileName,
    this.headers,
  }) : assert(
         filePath != null || url != null,
         'Either filePath or url must be provided',
       );

  @override
  State<PdfViewerPage> createState() => _PdfViewerPageState();
}

class _PdfViewerPageState extends State<PdfViewerPage> {
  PdfControllerPinch? _controller;
  bool _isLoading = true;
  String? _error;
  // Not setState: a page change must not rebuild the document view.
  final _currentPage = ValueNotifier<int>(1);
  int _totalPages = 0;

  @override
  void initState() {
    super.initState();
    _loadPdf();
  }

  Future<void> _loadPdf() async {
    try {
      PdfDocument document;

      if (widget.filePath != null) {
        document = await PdfDocument.openFile(widget.filePath!);
      } else if (widget.url != null) {
        final bytes = await _downloadFile(widget.url!);
        if (!mounted) return;
        document = await PdfDocument.openData(bytes);
      } else {
        throw Exception('No file source provided');
      }

      if (!mounted) {
        await document.close();
        return;
      }

      setState(() {
        _controller = PdfControllerPinch(document: Future.value(document));
        _totalPages = document.pagesCount;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  static const _maxDownloadSize = 50 * 1024 * 1024; // 50MB

  Future<Uint8List> _downloadFile(String url) async {
    final uri = Uri.parse(url);
    // Only allow http/https to prevent SSRF
    if (uri.scheme != 'http' && uri.scheme != 'https') {
      throw Exception('Unsupported URL scheme: ${uri.scheme}');
    }

    final httpClient = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await httpClient.getUrl(uri);

      if (widget.headers != null) {
        widget.headers!.forEach((key, value) {
          request.headers.set(key, value);
        });
      }

      final response = await request.close();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('HTTP ${response.statusCode}');
      }

      final bytes = BytesBuilder(copy: false);
      await for (final chunk in response) {
        bytes.add(chunk);
        if (bytes.length > _maxDownloadSize) {
          throw Exception('File too large (max 50MB)');
        }
      }
      return bytes.takeBytes();
    } finally {
      httpClient.close();
    }
  }

  void _retry() {
    setState(() {
      _error = null;
      _isLoading = true;
    });
    _loadPdf();
  }

  @override
  void dispose() {
    _controller?.dispose();
    _currentPage.dispose();
    super.dispose();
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
          if (widget.filePath != null)
            IconButton(
              tooltip: S.of(context)?.commonShare ?? 'Share',
              icon: Icon(Icons.share, color: AppColors.primaryOf(context)),
              onPressed: _sharePdf,
            ),
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: _totalPages > 0 ? _buildPageIndicator() : null,
    );
  }

  Widget _buildBody() {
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
        title: S.of(context)?.pdfLoadFailed ?? 'Failed to load PDF',
        description: _error,
        buttonText: S.of(context)?.commonRetry ?? 'Retry',
        onButtonPressed: _retry,
      );
    }

    if (_controller == null) return const SizedBox();

    return PdfViewPinch(
      controller: _controller!,
      onPageChanged: (page) => _currentPage.value = page,
      padding: 8,
      scrollDirection: Axis.vertical,
    );
  }

  Widget _buildPageIndicator() {
    return ColoredBox(
      color: context.surfaceColor,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppDimensions.spacingM),
          child: ValueListenableBuilder<int>(
            valueListenable: _currentPage,
            builder: (context, page, _) => Text(
              '$page / $_totalPages',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: AppFontSize.subheadline,
                color: context.textSupporting,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _sharePdf() async {
    if (widget.filePath == null) return;
    await SharePlus.instance.share(
      ShareParams(files: [XFile(widget.filePath!)], subject: widget.fileName),
    );
  }
}
