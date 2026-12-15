import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../words/data/word.dart';
import 'data/favorites_repository.dart';

final favoritesRepositoryProvider = Provider<FavoritesRepository>(
  (ref) => FavoritesRepository(ref.watch(localStoreProvider)),
);

final favoritesProvider = NotifierProvider<FavoritesNotifier, List<Word>>(FavoritesNotifier.new);

/// Whether a word id is saved; rebuilds only the widgets that care about that word.
final isFavoriteProvider = Provider.family<bool, String>(
  (ref, wordId) => ref.watch(favoritesProvider.select((words) => words.any((word) => word.id == wordId))),
);

class FavoritesNotifier extends Notifier<List<Word>> {
  @override
  List<Word> build() => ref.watch(favoritesRepositoryProvider).all();

  /// Returns true if the word is saved after the call.
  Future<bool> toggle(Word word) async {
    final repository = ref.read(favoritesRepositoryProvider);
    final saved = repository.contains(word.id);
    if (saved) {
      await repository.remove(word.id);
    } else {
      await repository.add(word);
    }
    state = repository.all();
    return !saved;
  }
}
