import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/cached.dart';
import '../../core/providers.dart';
import 'data/quiz.dart';
import 'data/quiz_repository.dart';

final quizRepositoryProvider = Provider<QuizRepository>(
  (ref) => QuizRepository(ref.watch(apiClientProvider), ref.watch(localStoreProvider)),
);

/// A day's quiz by word id, or the weekly review when the id is null.
final quizProvider = FutureProvider.autoDispose.family<Cached<Quiz>, String?>((ref, wordId) {
  final repository = ref.watch(quizRepositoryProvider);
  return wordId == null ? repository.review() : repository.forWord(wordId);
});

final bestScoreProvider = Provider.autoDispose.family<QuizScore?, String>(
  (ref, wordId) => ref.watch(quizRepositoryProvider).bestScore(wordId),
);
