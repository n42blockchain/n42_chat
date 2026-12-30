import 'package:flutter/widgets.dart';

class ImageTextL10n {
  const ImageTextL10n._(this._locale);

  final Locale _locale;

  factory ImageTextL10n.of(BuildContext context) =>
      ImageTextL10n._(Localizations.localeOf(context));

  String _pick(String zh, String tw, String en) {
    if (_locale.languageCode != 'zh') return en;
    final traditional =
        _locale.scriptCode == 'Hant' ||
        const {'TW', 'HK', 'MO'}.contains(_locale.countryCode);
    return traditional ? tw : zh;
  }

  String aiFailure(int? statusCode) => statusCode == 429
      ? (_pick(
          '免费 AI 当前繁忙或额度已用完，请稍后重试。',
          '免費 AI 目前繁忙或額度已用完，請稍後重試。',
          'Free AI is busy or its quota has been reached. Please try again later.',
        ))
      : (_pick(
          '图片 AI 暂时不可用，请稍后重试。',
          '圖片 AI 暫時不可用，請稍後重試。',
          'Image AI is temporarily unavailable. Please try again later.',
        ));
  String get recognitionFailed => _pick(
    '无法识别这张图片，请重试或选择更清晰的图片。',
    '無法識別這張圖片，請重試或選擇更清晰的圖片。',
    'Could not read this image. Retry or choose a clearer image.',
  );
  String get extractText => _pick('提取文字', '提取文字', 'Extract text');
  String get translateImage => _pick('翻译图片', '翻譯圖片', 'Translate image');
  String get recognizing =>
      _pick('正在识别图片文字…', '正在識別圖片文字…', 'Recognizing text…');
  String get translating => _pick('正在翻译…', '正在翻譯…', 'Translating…');
  String get noText => _pick('未识别到文字', '未識別到文字', 'No text found');
  String get retry => _pick('重试', '重試', 'Retry');
  String get selectAll => _pick('全选', '全選', 'Select all');
  String get clear => _pick('取消选择', '取消選擇', 'Clear');
  String get copy => _pick('复制', '複製', 'Copy');
  String get share => _pick('分享', '分享', 'Share');
  String get forward => _pick('转发', '轉發', 'Forward');
  String get favorite => _pick('收藏', '收藏', 'Favorite');
  String get search => _pick('搜索', '搜尋', 'Search');
  String get favorited =>
      _pick('已收藏识别文字', '已收藏識別文字', 'Recognized text favorited');
  String get original => _pick('原文', '原文', 'Original');
  String get translation => _pick('译文', '譯文', 'Translation');
  String get targetLanguage => _pick('目标语言', '目標語言', 'Target language');
  String get copied => _pick('已复制', '已複製', 'Copied');
  String get onDevice => _pick('端侧处理', '裝置端處理', 'On-device');
  String get cloudFallback => _pick('云端翻译', '雲端翻譯', 'Cloud translation');
  String get unavailable =>
      _pick('图片文字处理不可用', '圖片文字處理不可用', 'Image text unavailable');
  String get protectedImage => _pick(
    '阅后即焚图片不支持文字提取',
    '閱後即焚圖片不支援文字提取',
    'Protected images cannot be processed',
  );
  String get remoteConsentTitle =>
      _pick('允许云端翻译？', '允許雲端翻譯？', 'Allow cloud translation?');
  String get remoteConsentBody => _pick(
    '端侧语言模型暂不可用。继续后只会发送已识别的文字，不会上传原图。',
    '裝置端語言模型暫不可用。繼續後只會傳送已識別的文字，不會上傳原圖。',
    'The on-device language model is unavailable. Only recognized text will be sent; the original image will not be uploaded.',
  );
  String get cancel => _pick('取消', '取消', 'Cancel');
  String get continueLabel => _pick('继续', '繼續', 'Continue');
}
