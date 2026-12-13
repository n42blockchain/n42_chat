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
