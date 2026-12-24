import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/services/ai_service.dart';
import '../../../core/services/ai_sticker_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/chat_contrast.dart';

import '../../../core/extensions/context_extension.dart';
import '../../widgets/common/me_style_widgets.dart';
import '../../widgets/common/n42_app_bar.dart';
import '../../widgets/common/n42_button.dart';

/// AI 生成贴纸页
///
/// 输入文字 prompt → 云端文生图 → 预览 → 加入「AI Stickers」包。
/// 对标 iMessage Genmoji / WhatsApp Meta imagine sticker。
class AiStickerGeneratePage extends StatefulWidget {
  const AiStickerGeneratePage({super.key});

  @override
  State<AiStickerGeneratePage> createState() => _AiStickerGeneratePageState();
}

class _AiStickerGeneratePageState extends State<AiStickerGeneratePage> {
  final TextEditingController _promptController = TextEditingController();
  late final AiStickerService _service = getIt<AiStickerService>();

  bool _generating = false;
  bool _adding = false;
  Uint8List? _preview;
  String? _error;
  String _lastPrompt = '';

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final prompt = _promptController.text.trim();
    if (prompt.isEmpty || _generating) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _generating = true;
      _error = null;
      _preview = null;
      _lastPrompt = prompt;
    });
    try {
      final result = await _service.generate(prompt);
      if (!mounted) return;
      setState(() => _preview = result.bytes);
    } on AiServiceException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  Future<void> _addToPack() async {
    final bytes = _preview;
    if (bytes == null || _adding) return;
    setState(() => _adding = true);
    try {
      final ok = await _service.addToPack(bytes, label: _lastPrompt);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? (S.of(context)?.ui3StickerAddedToAi ??
                      'Added to "AI Stickers"')
                : (S.of(context)?.ui3StickerAddOneFailed ??
                      'Failed to add sticker'),
          ),
        ),
      );
      if (ok) Navigator.of(context).pop(true);
    } on AiServiceException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      backgroundColor: context.pageBackground,
      appBar: N42AppBar(title: s?.ui3StickerAiSticker ?? 'AI Sticker'),
      body: Padding(
        padding: mePagePadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            meGroupCard(
              context,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.spacing,
                    vertical: AppDimensions.spacingS,
                  ),
                  child: TextField(
                    controller: _promptController,
                    minLines: 1,
                    maxLines: 3,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText:
                          s?.ui3StickerPromptLabel ?? 'Describe your sticker',
                      hintText:
                          s?.ui3StickerPromptHint ??
                          'e.g. a happy orange cat with sunglasses',
                      border: InputBorder.none,
                    ),
                    onSubmitted: (_) => _generate(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.spacingM),
            N42Button.primary(
              text: _generating
                  ? (s?.ui3StickerGenerating ?? 'Generating…')
                  : (s?.ui3StickerGenerate ?? 'Generate'),
              isLoading: _generating,
              icon: Icons.auto_awesome,
              onPressed: _generate,
            ),
            const SizedBox(height: AppDimensions.spacingL),
            Expanded(child: Center(child: _buildPreview())),
            if (_preview != null) ...[
              const SizedBox(height: AppDimensions.spacingM),
              N42Button.primary(
                text: _adding
                    ? (s?.ui3StickerAdding ?? 'Adding…')
                    : (s?.ui3StickerAddToStickers ?? 'Add to stickers'),
                isLoading: _adding,
                icon: Icons.add_reaction_outlined,
                onPressed: _addToPack,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPreview() {
    if (_error != null) {
      return Text(
        _error!,
        textAlign: TextAlign.center,
        style: TextStyle(
          // Red shaded to 4.5:1 on the page background.
          color: ChatContrast.onTint(
            AppColors.error,
            [Theme.of(context).scaffoldBackgroundColor],
            dark: Theme.of(context).brightness == Brightness.dark,
            alpha: 0,
          ),
        ),
      );
    }
    if (_generating) {
      return Text(
        S.of(context)?.ui3StickerGeneratingPreview ??
            'Generating your sticker…',
      );
    }
    final preview = _preview;
    if (preview != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(AppDimensions.radiusXL),
        child: Image.memory(
          preview,
          width: 220,
          height: 220,
          fit: BoxFit.contain,
        ),
      );
    }
    return Opacity(
      opacity: 0.6,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.auto_awesome, size: 48),
          const SizedBox(height: AppDimensions.spacingS),
          Text(
            S.of(context)?.ui3StickerGenerateEmpty ??
                'Describe a sticker and tap Generate',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
