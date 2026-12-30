import 'package:flutter_test/flutter_test.dart';
import 'package:n42_chat/src/core/services/chat_quality.dart';

void main() {
  tearDown(() => ChatQuality.enabled = false);

  test('opt in cannot resurrect earlier or revoked activity', () {
    final before = ChatQuality.start(ChatMetric.login);
    ChatQuality.enabled = true;
    before(ChatOutcome.success);
    final stale = ChatQuality.start(ChatMetric.send);
    ChatQuality.enabled = false;
    ChatQuality.enabled = true;
    stale(ChatOutcome.failed);
    expect(ChatQuality.snapshot, isEmpty);
  });

  test('single completion, bounded counts and reset', () {
    ChatQuality.enabled = true;
    final finish = ChatQuality.start(ChatMetric.gap);
    finish(ChatOutcome.success);
    finish(ChatOutcome.failed);
    expect(ChatQuality.snapshot.values.single, 1);
    for (var i = 0; i < 150; i++) {
      ChatQuality.start(ChatMetric.gap)(ChatOutcome.success);
    }
    expect(ChatQuality.snapshot.values.single, 100);
    ChatQuality.enabled = false;
    expect(ChatQuality.snapshot, isEmpty);
  });
}
