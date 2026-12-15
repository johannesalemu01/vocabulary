import '../../../core/network/api_client.dart';
import '../../../core/network/cached.dart';
import '../../../core/storage/local_store.dart';
import 'quiz.dart';

class QuizScore {
  const QuizScore({required this.score, required this.total});

  final int score;
  final int total;
}

class QuizRepository {
  QuizRepository(this._api, this._store);

  final ApiClient _api;
  final LocalStore _store;

  Future<Cached<Quiz>> forWord(String wordId) => _networkFirst(
        path: '/words/$wordId/quiz',
        cacheKey: wordId,
        parse: Quiz.forWordJson,
      );

  Future<Cached<Quiz>> review({int days = 7}) => _networkFirst(
        path: '/quiz/review',
        query: {'days': days, 'limit': 10},
        cacheKey: LocalStore.reviewQuizKey,
        parse: Quiz.reviewJson,
      );

  QuizScore? bestScore(String wordId) {
    final json = LocalStore.decode(_store.quizResults.get(wordId));
    if (json == null) return null;
    return QuizScore(score: json['score'] as int, total: json['total'] as int);
  }

  Future<void> recordScore(String wordId, QuizScore result) async {
    final previous = bestScore(wordId);
    if (previous != null && previous.score >= result.score) return;
    await _store.quizResults.put(wordId, LocalStore.encode({'score': result.score, 'total': result.total}));
  }

  Future<Cached<Quiz>> _networkFirst({
    required String path,
    required String cacheKey,
    required Quiz Function(Json json) parse,
    Map<String, Object?>? query,
  }) async {
    try {
      final data = await _api.getData(path, query: query);
      final quiz = parse(data);
      await _store.quizzes.put(cacheKey, LocalStore.encode(data));
      return Cached(quiz, fromCache: false);
    } on ApiException catch (error) {
      if (!error.isOffline) rethrow;
      final cached = LocalStore.decode(_store.quizzes.get(cacheKey));
      if (cached == null) rethrow;
      return Cached(parse(cached), fromCache: true);
    }
  }
}
