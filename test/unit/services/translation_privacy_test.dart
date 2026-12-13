import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:n42_chat/src/core/services/ai_service.dart';
import 'package:n42_chat/src/core/services/mymemory_translation_service.dart';
import 'package:n42_chat/src/core/services/translation_service.dart';
import 'package:n42_chat/src/data/datasources/local/preferences_datasource.dart';

class _Preferences extends Mock implements PreferencesDataSource {}

class _Ai extends Mock implements AiService {}

void main() {
  test('account changes isolate translations and pending responses', () async {
    SharedPreferences.setMockInitialValues({});
    String? owner = 'a';
    final storage = PreferencesDataSource(translationOwner: () => owner);
    await storage.saveTranslationSettings(autoTranslate: true);
    await storage.saveTranslationCache('m', 'es', 'private');
    final provider = _Ai();
    when(() => provider.translateMessage(any(), any())).thenAnswer((_) async {
      owner = 'b';
      return 'late';
    });
    final result = await AiTranslationService(
      aiService: provider,
      storageDataSource: storage,
    ).translate(text: 'fixture', targetLanguage: 'es');
    expect(result.success, isFalse);
    expect(await storage.getTranslationSettings(), isNull);
    expect(await storage.getTranslationCache('m', 'es'), isNull);
    owner = null;
    await storage.saveTranslationSettings(autoTranslate: true);
    expect(await storage.getTranslationSettings(), isNull);
    owner = 'a';
    expect(await storage.getTranslationCache('m', 'es'), 'private');
    expect((await storage.getTranslationSettings())!['autoTranslate'], true);
  });
  final prefs = _Preferences();
  final ai = _Ai();
  const message = 'private-fixture';
  const key = 'fixture-key';
  for (final service in [
    MyMemoryTranslationService(storageDataSource: prefs),
    GoogleTranslationService(apiKey: key, storageDataSource: prefs),
    AiTranslationService(aiService: ai, storageDataSource: prefs),
  ]) {
    test('${service.runtimeType} keeps provider errors private', () async {
      when(() => prefs.getTranslationCache(any(), any()))
          .thenAnswer((_) async => null);
      when(() => ai.translateMessage(any(), any()))
          .thenThrow(StateError(message));
      final result = await http.runWithClient(
        () => service.translate(text: message, targetLanguage: 'es'),
        () => MockClient(
          (request) async => throw http.ClientException('offline', request.url),
        ),
      );
      expect(result.success, isFalse);
      expect(result.error, isNot(contains(message)));
      expect(result.error, isNot(contains(key)));
    });
  }
}
