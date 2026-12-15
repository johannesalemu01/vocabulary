import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/cached.dart';
import '../../core/providers.dart';
import '../streak/streak_providers.dart';
import 'data/word.dart';
import 'data/words_repository.dart';

final wordsRepositoryProvider = Provider<WordsRepository>(
  (ref) => WordsRepository(ref.watch(apiClientProvider), ref.watch(localStoreProvider)),
);

/// Today's word. Opening it counts toward the streak, and its audio is downloaded in the
/// background so it plays offline later. (The quiz is cached when the quiz button loads it.)
final todayWordProvider = FutureProvider<Cached<Word>>((ref) async {
  final result = await ref.watch(wordsRepositoryProvider).today();
  unawaited(ref.read(streakProvider.notifier).markActive());
  if (!result.fromCache) {
    final word = result.value;
    unawaited(ref.read(audioServiceProvider).prefetch(word.audioUrl));
  }
  return result;
});

final wordByDateProvider = FutureProvider.autoDispose.family<Cached<Word>, String>(
  (ref, date) => ref.watch(wordsRepositoryProvider).byDate(date),
);
