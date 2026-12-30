/// Local quality counters only. No content, identifiers, storage or transport.
enum ChatMetric {
  login,
  restore,
  sync,
  open,
  send,
  gap,
  mediaSend,
  mediaUpload,
  mediaDownload,
  mediaDecrypt,
  mediaPreview,
  keyBackup,
  keyRestore,
  join,
  search,
  translate,
  decrypt,
  deviceVerify,
  call,
  paymentNotice,
  pushOpen,
  groupAdmin,
  contact,
  moment,
  miniApp,
  redPacket,
  ai,
  voiceRoom,
  governance,
}

enum ChatOutcome { success, failed, empty, timeout, unknown, cancelled }

enum ChatLatency { lt250ms, lt1s, lt3s, lt10s, lt30s, longer }

typedef ChatBucket = (ChatMetric, ChatOutcome, ChatLatency);

abstract final class ChatQuality {
  static Map<ChatBucket, int>? _counts;
  static bool get enabled => _counts != null;
  static set enabled(bool value) {
    if (value == enabled) return;
    _counts?.clear();
    _counts = value ? {} : null;
  }

  static Map<ChatBucket, int> get snapshot => Map.unmodifiable(_counts ?? {});

  static Future<T> measure<T>(
    ChatMetric metric,
    Future<T> Function() operation, {
    ChatOutcome Function(T)? outcome,
  }) async {
    final finish = start(metric);
    try {
      final value = await operation();
      finish(outcome?.call(value) ?? ChatOutcome.success);
      return value;
    } catch (_) {
      finish(ChatOutcome.failed);
      rethrow;
    }
  }

  static void _ignore(ChatOutcome _) {}

  static void Function(ChatOutcome) start(ChatMetric metric) {
    final counts = _counts;
    if (counts == null) return _ignore;
    final watch = Stopwatch()..start();
    return (result) {
      if (!watch.isRunning || !identical(counts, _counts)) return;
      watch.stop();
      final latency = switch (watch.elapsedMilliseconds) {
        < 250 => ChatLatency.lt250ms,
        < 1000 => ChatLatency.lt1s,
        < 3000 => ChatLatency.lt3s,
        < 10000 => ChatLatency.lt10s,
        < 30000 => ChatLatency.lt30s,
        _ => ChatLatency.longer,
      };
      final key = (metric, result, latency);
      final count = counts[key] ?? 0;
      if (count < 100) counts[key] = count + 1;
    };
  }
}
