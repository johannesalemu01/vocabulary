import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../words/words_providers.dart';

@immutable
class OfflineUsage {
  const OfflineUsage({required this.words, required this.bytes});

  final int words;
  final int bytes;
}

/// How much content is stored on the device for offline use.
final offlineUsageProvider = FutureProvider.autoDispose<OfflineUsage>((ref) async {
  final store = ref.watch(localStoreProvider);
  final audio = await ref.watch(audioServiceProvider).cacheUsage();
  final words = ref.watch(wordsRepositoryProvider).cachedWords().length;
  // Cached JSON is small next to audio; estimate it from the stored string lengths.
  var jsonBytes = 0;
  for (final box in [store.words, store.quizzes, store.archive, store.favorites]) {
    for (final value in box.values) {
      jsonBytes += value.length;
    }
  }
  return OfflineUsage(words: words, bytes: audio.bytes + jsonBytes);
});

/// Removes downloaded words, quizzes and audio. Saved words, streak and settings are kept.
Future<void> clearOfflineCache(WidgetRef ref) async {
  await ref.read(localStoreProvider).clearContentCache();
  await ref.read(audioServiceProvider).clearCache();
  ref
    ..invalidate(offlineUsageProvider)
    ..invalidate(todayWordProvider);
}
