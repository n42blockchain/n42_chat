import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/chat_card_decoration.dart';
import '../../../core/theme/chat_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../domain/entities/avatar_decoration_preset.dart';
import '../../../domain/repositories/auth_repository.dart';
import '../../../data/datasources/matrix/matrix_client_manager.dart';
import '../../widgets/common/common_widgets.dart';
import '../../../core/utils/debug_log.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';

enum _QRCodeStyle { n42, classic, ocean, berry }

/// 我的二维码页面
class MyQRCodePage extends StatefulWidget {
  const MyQRCodePage({super.key});

  @override
  State<MyQRCodePage> createState() => _MyQRCodePageState();
}

class _MyQRCodePageState extends State<MyQRCodePage> {
  final GlobalKey _qrKey = GlobalKey();
  String? _userId;
  String? _displayName;
  String? _avatarUrl;
  AvatarDecorationPreset _avatarDecorationPreset = AvatarDecorationPreset.none;
  _QRCodeStyle _qrStyle = _QRCodeStyle.n42;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
  }

  Future<void> _loadUserInfo() async {
    try {
      final authRepository = getIt<IAuthRepository>();
      final currentUser = await authRepository.getCurrentUserProfile();
      if (currentUser != null) {
        if (!mounted) return;
        setState(() {
          _userId = currentUser.userId;
          _displayName = currentUser.displayName;
          _avatarUrl = currentUser.avatarUrl;
          _avatarDecorationPreset = currentUser.avatarDecorationPreset;
        });
        return;
      }

      final clientManager = getIt<MatrixClientManager>();
      final client = clientManager.client;

      if (client != null && client.isLogged()) {
        if (!mounted) return;
        setState(() {
          _userId = client.userID;
          _displayName =
              client.userID?.split(':').first.replaceFirst('@', '') ?? 'User';
        });
      }
    } catch (e) {
      debugLog('Failed to load user info: $e');
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  String get _qrData {
    if (_userId == null) return '';
    return 'n42chat://user/$_userId';
  }

  void _copyUserId() {
    if (_userId != null) {
      Clipboard.setData(ClipboardData(text: _userId!));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(S.of(context)?.qrcodeIdCopied ?? 'ID copied'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _shareQRCode() async {
    try {
      final bytes = await _captureQRImage();
      if (bytes == null) return;

      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(bytes, mimeType: 'image/png', name: 'qrcode.png'),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              S.of(context)?.commonShareFailed('') ?? 'Share failed',
            ),
          ),
        );
      }
    }
  }

  Future<void> _saveQRCode() async {
    try {
      final bytes = await _captureQRImage();
      if (bytes == null) return;

      // 使用 share_plus 保存（跨平台兼容方式，触发系统分享面板）
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(bytes, mimeType: 'image/png', name: 'qrcode.png'),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(S.of(context)?.commonSaveFailed ?? 'Save failed'),
          ),
        );
      }
    }
  }

  Future<Uint8List?> _captureQRImage() async {
    final boundary =
        _qrKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;

    final image = await boundary.toImage(pixelRatio: 3.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) return null;

    return byteData.buffer.asUint8List();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(
        title: S.of(context)?.commonMyQrCode ?? 'My QR Code',
        onBackPressed: () => Navigator.of(context).pop(),
        actions: [
          IconButton(
            icon: Icon(AppIcons.more, color: AppColors.primaryOf(context)),
            tooltip: MaterialLocalizations.of(context).moreButtonTooltip,
            onPressed: _showMoreOptions,
          ),
        ],
      ),
      bottomNavigationBar: _loadFailed
          ? null
          : SafeArea(
              minimum: const EdgeInsets.all(AppDimensions.spacing),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  N42Button.primary(
                    text: S.of(context)?.commonShare ?? 'Share',
                    onPressed: _userId == null ? null : _shareQRCode,
                  ),
                  const SizedBox(height: AppDimensions.spacingS),
                  N42Button.secondary(
                    text: S.of(context)?.qrcodeCopyId ?? 'Copy ID',
                    onPressed: _userId == null ? null : _copyUserId,
                  ),
                ],
              ),
            ),
      body: _loadFailed
          ? N42EmptyState(
              icon: Icons.cloud_off_outlined,
              iconSize: 64,
              title: S.of(context)?.commonLoadFailed ?? 'Failed to load',
              buttonText: S.of(context)?.commonRetry ?? 'Retry',
              onButtonPressed: () {
                setState(() => _loadFailed = false);
                _loadUserInfo();
              },
            )
          : Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppDimensions.spacing),
                // Only the card is captured for sharing.
                child: RepaintBoundary(key: _qrKey, child: _buildCard()),
              ),
            ),
    );
  }

  Widget _buildCard() {
    final cardColor = _qrCardColor(ChatColors.of(context));
    // Presets may put a light card on a dark page: text follows the card.
    final onDark =
        ThemeData.estimateBrightnessForColor(cardColor) == Brightness.dark;
    final textColor = AppColors.textPrimaryOf(onDark);
    final subtitleColor = AppColors.textSecondaryOf(onDark);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimensions.spacingXL),
      decoration: chatCardDecoration(context, color: cardColor),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          N42Avatar(
            imageUrl: _avatarUrl,
            name: _displayName ?? 'U',
            size: 56,
            decorationPreset: _avatarDecorationPreset,
          ),
          const SizedBox(height: AppDimensions.spacingM),
          Text(
            _displayName ?? (S.of(context)?.commonLoading ?? 'Loading...'),
            textAlign: TextAlign.center,
            style: AppTextStyles.headlineMedium.copyWith(color: textColor),
          ),
          if (_userId != null) ...[
            const SizedBox(height: AppDimensions.spacingXS),
            // The full ID: people compare it before adding a contact.
            Text(
              _userId!,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(color: subtitleColor),
            ),
          ],
          const SizedBox(height: AppDimensions.spacingXL),
          Container(
            padding: const EdgeInsets.all(AppDimensions.spacing),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppDimensions.radiusL),
            ),
            child: _userId == null
                ? const SizedBox.square(
                    dimension: 220,
                    child: Center(child: CircularProgressIndicator()),
                  )
                : QrImageView(
                    data: _qrData,
                    version: QrVersions.auto,
                    size: 220,
                    semanticsLabel:
                        S.of(context)?.commonMyQrCode ?? 'My QR Code',
                    backgroundColor: _qrBackgroundColor,
                    eyeStyle: QrEyeStyle(
                      eyeShape: _qrEyeShape,
                      color: _qrEyeColor,
                    ),
                    dataModuleStyle: QrDataModuleStyle(
                      dataModuleShape: _qrDataModuleShape,
                      color: _qrDataColor,
                    ),
                  ),
          ),
          const SizedBox(height: AppDimensions.spacing),
          Text(
            S.of(context)?.qrcodeScanQrToAddMe ??
                'Scan the QR code above to add me as a friend',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(color: subtitleColor),
          ),
        ],
      ),
    );
  }

  void _showMoreOptions() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      showDragHandle: false,
      builder: (sheetContext) {
        return Material(
          color: sheetContext.surfaceColor,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppDimensions.dialogRadius),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  margin: const EdgeInsets.symmetric(
                    vertical: AppDimensions.spacingM,
                  ),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: sheetContext.dividerThin,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusXS),
                  ),
                ),
                ListTile(
                  leading: Icon(
                    Icons.save_alt,
                    color: AppColors.primaryOf(sheetContext),
                  ),
                  title: Text(
                    S.of(sheetContext)?.qrcodeSaveToAlbum ?? 'Save to Album',
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _saveQRCode();
                  },
                ),
                ListTile(
                  leading: Icon(
                    Icons.refresh,
                    color: AppColors.primaryOf(sheetContext),
                  ),
                  title: Text(
                    S.of(sheetContext)?.qrcodeChangeStyle ?? 'Change Style',
                  ),
                  subtitle: Text(_qrStyleLabel(_qrStyle)),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _showStylePicker();
                  },
                ),
                const SizedBox(height: AppDimensions.spacingS),
              ],
            ),
          ),
        );
      },
    );
  }

  Color _qrCardColor(ChatColors colors) {
    switch (_qrStyle) {
      case _QRCodeStyle.n42:
        return colors.qrPresetN42;
      case _QRCodeStyle.classic:
        return colors.qrPresetClassic;
      case _QRCodeStyle.ocean:
        return colors.qrPresetOcean;
      case _QRCodeStyle.berry:
        return colors.qrPresetBerry;
    }
  }

  Color get _qrBackgroundColor {
    switch (_qrStyle) {
      case _QRCodeStyle.ocean:
        return const Color(0xFFF7F7F7);
      case _QRCodeStyle.berry:
        return const Color(0xFFF7F7F7);
      case _QRCodeStyle.n42:
      case _QRCodeStyle.classic:
        return Colors.white;
    }
  }

  Color get _qrEyeColor {
    return _qrEyeColorFor(_qrStyle);
  }

  Color _qrEyeColorFor(_QRCodeStyle style) {
    switch (style) {
      case _QRCodeStyle.n42:
        return AppColors.primaryOf(context);
      case _QRCodeStyle.classic:
        return Colors.black;
      case _QRCodeStyle.ocean:
        return const Color(0xFF0077B6);
      case _QRCodeStyle.berry:
        return const Color(0xFFB5179E);
    }
  }

  Color get _qrDataColor {
    return _qrDataColorFor(_qrStyle);
  }

  Color _qrDataColorFor(_QRCodeStyle style) {
    switch (style) {
      case _QRCodeStyle.n42:
      case _QRCodeStyle.classic:
        return Colors.black;
      case _QRCodeStyle.ocean:
        return const Color(0xFF023047);
      case _QRCodeStyle.berry:
        return const Color(0xFF3C096C);
    }
  }

  QrEyeShape get _qrEyeShape {
    switch (_qrStyle) {
      case _QRCodeStyle.classic:
        return QrEyeShape.square;
      case _QRCodeStyle.n42:
      case _QRCodeStyle.ocean:
      case _QRCodeStyle.berry:
        return QrEyeShape.circle;
    }
  }

  QrDataModuleShape get _qrDataModuleShape {
    switch (_qrStyle) {
      case _QRCodeStyle.classic:
      case _QRCodeStyle.n42:
        return QrDataModuleShape.square;
      case _QRCodeStyle.ocean:
      case _QRCodeStyle.berry:
        return QrDataModuleShape.circle;
    }
  }

  String _qrStyleLabel(_QRCodeStyle style) {
    switch (style) {
      case _QRCodeStyle.n42:
        return 'N42';
      case _QRCodeStyle.classic:
        return S.of(context)?.ui3QrStyleClassic ?? 'Classic';
      case _QRCodeStyle.ocean:
        return S.of(context)?.ui3QrStyleOcean ?? 'Ocean';
      case _QRCodeStyle.berry:
        return S.of(context)?.ui3QrStyleBerry ?? 'Berry';
    }
  }

  void _showStylePicker() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          decoration: BoxDecoration(
            color: sheetContext.surfaceColor,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppDimensions.dialogRadius),
            ),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  margin: const EdgeInsets.symmetric(
                    vertical: AppDimensions.spacingM,
                  ),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: sheetContext.dividerThin,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusXS),
                  ),
                ),
                for (final style in _QRCodeStyle.values)
                  ListTile(
                    leading: _QrStylePreview(
                      eyeColor: _qrEyeColorFor(style),
                      dataColor: _qrDataColorFor(style),
                      rounded:
                          style == _QRCodeStyle.ocean ||
                          style == _QRCodeStyle.berry,
                    ),
                    title: Text(_qrStyleLabel(style)),
                    trailing: _qrStyle == style
                        ? Icon(Icons.check, color: AppColors.primaryOf(context))
                        : null,
                    onTap: () {
                      Navigator.pop(sheetContext);
                      setState(() => _qrStyle = style);
                    },
                  ),
                const SizedBox(height: AppDimensions.spacingS),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _QrStylePreview extends StatelessWidget {
  final Color eyeColor;
  final Color dataColor;
  final bool rounded;

  const _QrStylePreview({
    required this.eyeColor,
    required this.dataColor,
    required this.rounded,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.divider),
      ),
      child: CustomPaint(
        painter: _QrStylePreviewPainter(
          eyeColor: eyeColor,
          dataColor: dataColor,
          rounded: rounded,
        ),
      ),
    );
  }
}

class _QrStylePreviewPainter extends CustomPainter {
  final Color eyeColor;
  final Color dataColor;
  final bool rounded;

  const _QrStylePreviewPainter({
    required this.eyeColor,
    required this.dataColor,
    required this.rounded,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final eyePaint = Paint()..color = eyeColor;
    final dataPaint = Paint()..color = dataColor;
    final radius = rounded ? const Radius.circular(2) : Radius.zero;
    final cell = size.width / 7;

    void drawCell(int x, int y, Paint paint) {
      final rect = Rect.fromLTWH(x * cell, y * cell, cell * 0.82, cell * 0.82);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, radius), paint);
    }

    for (final point in const [
      (0, 0),
      (1, 0),
      (0, 1),
      (1, 1),
      (5, 0),
      (6, 0),
      (5, 1),
      (6, 1),
      (0, 5),
      (1, 5),
      (0, 6),
      (1, 6),
    ]) {
      drawCell(point.$1, point.$2, eyePaint);
    }

    for (final point in const [
      (3, 0),
      (2, 2),
      (4, 2),
      (6, 3),
      (1, 3),
      (3, 3),
      (4, 4),
      (2, 5),
      (5, 5),
      (3, 6),
      (6, 6),
    ]) {
      drawCell(point.$1, point.$2, dataPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _QrStylePreviewPainter oldDelegate) {
    return oldDelegate.eyeColor != eyeColor ||
        oldDelegate.dataColor != dataColor ||
        oldDelegate.rounded != rounded;
  }
}
