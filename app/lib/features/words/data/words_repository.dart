import '../../../core/network/api_client.dart';
import '../../../core/network/cached.dart';
import '../../../core/storage/local_store.dart';
import 'word.dart';

/// Words come from our backend first; when the phone is offline, from the on-device cache.
class WordsRepository {
  WordsRepository(this._api, this._store);

  final ApiClient _api;
  final LocalStore _store;

  static const pageSize = 20;

  Future<Cached<Word>> today() => _networkFirst(
        fetch: () async => Word.fromJson(await _api.getData('/words/today')),
        cacheKey: LocalStore.latestWordKey,
      );

  Future<Cached<Word>> byDate(String date) => _networkFirst(
        fetch: () async => Word.fromJson(await _api.getData('/words/$date')),
        cacheKey: date,
      );

  Future<Cached<WordPage>> archive({required int page, String query = ''}) async {
    final trimmed = query.trim();
    try {
      final envelope = await _api.getEnvelope(
        '/words',
        query: {'page': page, 'limit': pageSize, 'q': trimmed.isEmpty ? null : trimmed},
      );
      final words = (envelope['data'] as List<dynamic>).map((item) => Word.fromJson(item as Json)).toList();
      final pagination = envelope['pagination'] as Map<String, dynamic>;
      for (final word in words) {
        await _cacheWord(word);
      }
      return Cached(
        WordPage(
          words: words,
          page: pagination['page'] as int,
          totalPages: pagination['totalPages'] as int,
          total: pagination['total'] as int,
        ),
        fromCache: false,
      );
    } on ApiException catch (error) {
      if (!error.isOffline) rethrow;
      final words = cachedWords(query: trimmed);
      return Cached(WordPage(words: words, page: 1, totalPages: 1, total: words.length), fromCache: true);
    }
  }

  /// Every word available offline (cached or saved), newest first, optionally filtered.
  List<Word> cachedWords({String query = ''}) {
    final byDate = <String, Word>{};
    for (final raw in [..._store.favorites.values, ..._store.words.values]) {
      final json = LocalStore.decode(raw);
      if (json == null) continue;
      final word = Word.fromJson(json);
      byDate[word.date] = word;
    }
    final needle = query.toLowerCase();
    final words = byDate.values
        .where(
          (word) =>
              needle.isEmpty ||
              word.word.toLowerCase().contains(needle) ||
              word.synonyms.any((synonym) => synonym.toLowerCase().contains(needle)),
        )
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return words;
  }

  Future<Cached<Word>> _networkFirst({
    required Future<Word> Function() fetch,
    required String cacheKey,
  }) async {
    try {
      final word = await fetch();
      await _cacheWord(word);
      return Cached(word, fromCache: false);
    } on ApiException catch (error) {
      if (!error.isOffline) rethrow;
      final cached = LocalStore.decode(_store.words.get(cacheKey)) ?? _favoriteByDate(cacheKey);
      if (cached == null) rethrow;
      return Cached(Word.fromJson(cached), fromCache: true);
    }
  }

  Map<String, dynamic>? _favoriteByDate(String date) {
    for (final raw in _store.favorites.values) {
      final json = LocalStore.decode(raw);
      if (json?['date'] == date) return json;
    }
    return null;
  }

  Future<void> _cacheWord(Word word) async {
    final encoded = LocalStore.encode(word.toJson());
    await _store.words.put(word.date, encoded);
    final latest = LocalStore.decode(_store.words.get(LocalStore.latestWordKey));
    if (latest == null || (latest['date'] as String).compareTo(word.date) <= 0) {
      await _store.words.put(LocalStore.latestWordKey, encoded);
    }
  }
}
