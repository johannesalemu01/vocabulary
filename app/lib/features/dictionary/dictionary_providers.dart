import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/cached.dart';
import '../../core/providers.dart';
import 'data/dictionary_entry.dart';
import 'data/dictionary_repository.dart';

/// Route of a dictionary result, e.g. `/define/ice%20cream`.
String dictionaryEntryPath(String term) => '/define/${Uri.encodeComponent(DictionaryRepository.normalize(term))}';

final dictionaryRepositoryProvider = Provider<DictionaryRepository>(
  (ref) => DictionaryRepository(ref.watch(apiClientProvider), ref.watch(localStoreProvider)),
);

/// One dictionary lookup. A successful lookup is added to the recent searches.
final lookupProvider = FutureProvider.autoDispose.family<Cached<DictionaryEntry>, String>((ref, term) async {
  final result = await ref.watch(dictionaryRepositoryProvider).lookup(term);
  if (ref.mounted) await ref.read(recentSearchesProvider.notifier).add(term);
  return result;
});

final recentSearchesProvider = NotifierProvider<RecentSearchesNotifier, List<String>>(RecentSearchesNotifier.new);

class RecentSearchesNotifier extends Notifier<List<String>> {
  DictionaryRepository get _repository => ref.read(dictionaryRepositoryProvider);

  @override
  List<String> build() => ref.watch(dictionaryRepositoryProvider).recentSearches();

  Future<void> add(String term) async {
    await _repository.addRecent(term);
    state = _repository.recentSearches();
  }

  Future<void> remove(String term) async {
    await _repository.removeRecent(term);
    state = _repository.recentSearches();
  }

  Future<void> clear() async {
    await _repository.clearRecent();
    state = const [];
  }
}
