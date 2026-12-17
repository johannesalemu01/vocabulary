import '../../../core/network/api_client.dart';
import '../../../core/network/cached.dart';
import '../../../core/storage/local_store.dart';
import 'dictionary_entry.dart';

/// Looks words up through our backend. Every result is kept on the device, so a word you've
/// looked up before still opens offline.
class DictionaryRepository {
  DictionaryRepository(this._api, this._store, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final ApiClient _api;
  final LocalStore _store;
  final DateTime Function() _clock;

  static const maxRecent = 12;
  static const _maxStoredSearches = 40;
  static final _validTerm = RegExp(r"^\p{L}[\p{L}' -]*$", unicode: true);

  /// Same clean-up as the backend: trims, collapses spaces, straightens apostrophes, lowercases.
  static String normalize(String raw) =>
      raw.replaceAll(RegExp('[‘’]'), "'").replaceAll(RegExp(r'\s+'), ' ').trim().toLowerCase();

  /// Whether [raw] looks like something the dictionary can look up (letters, spaces, - and ').
  static bool isValid(String raw) {
    final term = normalize(raw);
    return term.isNotEmpty && term.length <= 40 && _validTerm.hasMatch(term);
  }

  /// Throws [WordNotFoundException] when no dictionary knows the word, or [ApiException].
  Future<Cached<DictionaryEntry>> lookup(String raw) async {
    final term = normalize(raw);
    try {
      final entry = DictionaryEntry.fromJson(await _api.getData('/dictionary/${Uri.encodeComponent(term)}'));
      await _store.lookups.put(term, LocalStore.encode(entry.toJson()));
      return Cached(entry, fromCache: false);
    } on ApiException catch (error) {
      if (error.kind == ApiErrorKind.notFound && error.code == 'NOT_FOUND') {
        final suggestions = (error.details['suggestions'] as List<dynamic>? ?? const []).whereType<String>().toList();
        throw WordNotFoundException(term, suggestions);
      }
      if (!error.isOffline) rethrow;
      final cached = LocalStore.decode(_store.lookups.get(term));
      if (cached == null) rethrow;
      return Cached(DictionaryEntry.fromJson(cached), fromCache: true);
    }
  }

  /// The copy saved from an earlier lookup, if any.
  DictionaryEntry? cached(String term) {
    final json = LocalStore.decode(_store.lookups.get(normalize(term)));
    return json == null ? null : DictionaryEntry.fromJson(json);
  }

  /// Most recent first.
  List<String> recentSearches() {
    final entries = _store.searches.toMap().entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return [for (final entry in entries.take(maxRecent)) entry.key as String];
  }

  Future<void> addRecent(String raw) async {
    final term = normalize(raw);
    if (term.isEmpty) return;
    await _store.searches.put(term, _clock().toUtc().toIso8601String());
    if (_store.searches.length > _maxStoredSearches) {
      final oldest = _store.searches.toMap().entries.toList()..sort((a, b) => a.value.compareTo(b.value));
      await _store.searches.deleteAll(oldest.take(_store.searches.length - _maxStoredSearches).map((e) => e.key));
    }
  }

  Future<void> removeRecent(String term) => _store.searches.delete(term);

  Future<void> clearRecent() => _store.searches.clear();
}
