import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/di/injection.dart';
import '../../../core/services/ai_service.dart';
import '../../../core/services/ai_sticker_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';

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
      debugPrint('AiStickerGeneratePage: generation failed: $e');
      setState(
        () => _error =
            S.of(context)?.ui3CheckNetworkRetry ??
            'Check your network and try again',
      );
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
      body: ListView(
        padding: mePagePadding,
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
          const SizedBox(height: AppDimensions.spacingXL),
          _buildPreview(),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppDimensions.spacing,
            AppDimensions.spacingS,
            AppDimensions.spacing,
            AppDimensions.spacing + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_preview != null) ...[
                N42Button.primary(
                  text: _adding
                      ? (s?.ui3StickerAdding ?? 'Adding…')
                      : (s?.ui3StickerAddToStickers ?? 'Add to stickers'),
                  isLoading: _adding,
                  icon: Icons.add_reaction_outlined,
                  onPressed: _addToPack,
                ),
                const SizedBox(height: AppDimensions.spacingS),
              ],
              // Adding the result is the main step once there is one.
              N42Button(
                type: _preview == null
                    ? N42ButtonType.primary
                    : N42ButtonType.text,
                text: _generating
                    ? (s?.ui3StickerGenerating ?? 'Generating…')
                    : (s?.ui3StickerGenerate ?? 'Generate'),
                isLoading: _generating,
                icon: Icons.auto_awesome,
                onPressed: _generate,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPreview() {
    if (_error != null) {
      return Text(
        _error!,
        textAlign: TextAlign.center,
        style: AppTextStyles.bodyMedium.copyWith(
          color: AppColors.errorTextOf(context),
        ),
      );
    }
    if (_generating) {
      return Center(
        child: Container(
          width: 220,
          height: 220,
          alignment: Alignment.center,
          padding: const EdgeInsets.all(AppDimensions.spacing),
          decoration: BoxDecoration(
            color: AppColors.disabledBgOf(context.isDarkMode),
            borderRadius: BorderRadius.circular(AppDimensions.radiusL),
          ),
          child: Text(
            S.of(context)?.ui3StickerGeneratingPreview ??
                'Generating your sticker…',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(
              color: context.textSecondary,
            ),
          ),
        ),
      );
    }
    final preview = _preview;
    if (preview != null) {
      return Center(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppDimensions.radiusL),
          child: Image.memory(
            preview,
            width: 220,
            height: 220,
            cacheWidth: (220 * MediaQuery.devicePixelRatioOf(context)).round(),
            fit: BoxFit.contain,
          ),
        ),
      );
    }
    return Column(
      children: [
        Icon(Icons.auto_awesome, size: 56, color: context.textTertiary),
        const SizedBox(height: AppDimensions.spacingM),
        Text(
          S.of(context)?.ui3StickerGenerateEmpty ??
              'Describe a sticker and tap Generate',
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyMedium.copyWith(
            color: context.textSecondary,
          ),
        ),
      ],
    );
  }
}
