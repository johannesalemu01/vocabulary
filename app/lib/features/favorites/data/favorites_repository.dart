import '../../../core/storage/local_store.dart';
import '../../words/data/word.dart';

/// Saved words live only on the device. The full word is stored so it stays readable offline.
class FavoritesRepository {
  FavoritesRepository(this._store);

  final LocalStore _store;

  /// Newest featured date first.
  List<Word> all() {
    final words = _store.favorites.values
        .map(LocalStore.decode)
        .whereType<Map<String, dynamic>>()
        .map(Word.fromJson)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return words;
  }

  bool contains(String wordId) => _store.favorites.containsKey(wordId);

  Future<void> add(Word word) => _store.favorites.put(word.id, LocalStore.encode(word.toJson()));

  Future<void> remove(String wordId) => _store.favorites.delete(wordId);
}
