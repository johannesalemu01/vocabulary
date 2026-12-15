import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../words/data/word.dart';
import '../words/words_providers.dart';

@immutable
class ArchiveState {
  const ArchiveState({
    required this.words,
    required this.page,
    required this.hasMore,
    required this.total,
    required this.fromCache,
    this.loadingMore = false,
    this.loadMoreFailed = false,
  });

  final List<Word> words;
  final int page;
  final bool hasMore;
  final int total;
  final bool fromCache;
  final bool loadingMore;
  final bool loadMoreFailed;

  ArchiveState copyWith({
    List<Word>? words,
    int? page,
    bool? hasMore,
    bool? loadingMore,
    bool? loadMoreFailed,
  }) =>
      ArchiveState(
        words: words ?? this.words,
        page: page ?? this.page,
        hasMore: hasMore ?? this.hasMore,
        total: total,
        fromCache: fromCache,
        loadingMore: loadingMore ?? this.loadingMore,
        loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
      );
}

/// The archive search text. Kept in its own provider so the list reloads when it changes.
final archiveQueryProvider = NotifierProvider<ArchiveQueryNotifier, String>(ArchiveQueryNotifier.new);

class ArchiveQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void set(String query) => state = query.trim();
}

final archiveProvider = AsyncNotifierProvider<ArchiveNotifier, ArchiveState>(ArchiveNotifier.new);

class ArchiveNotifier extends AsyncNotifier<ArchiveState> {
  @override
  Future<ArchiveState> build() async {
    final query = ref.watch(archiveQueryProvider);
    final result = await ref.watch(wordsRepositoryProvider).archive(page: 1, query: query);
    final page = result.value;
    return ArchiveState(
      words: page.words,
      page: page.page,
      hasMore: page.hasMore,
      total: page.total,
      fromCache: result.fromCache,
    );
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.loadingMore) return;
    state = AsyncData(current.copyWith(loadingMore: true, loadMoreFailed: false));
    try {
      final result = await ref
          .read(wordsRepositoryProvider)
          .archive(page: current.page + 1, query: ref.read(archiveQueryProvider));
      if (!ref.mounted) return;
      final next = result.value;
      state = AsyncData(
        current.copyWith(
          words: [...current.words, ...next.words],
          page: next.page,
          hasMore: next.hasMore && !result.fromCache,
          loadingMore: false,
        ),
      );
    } catch (_) {
      if (!ref.mounted) return;
      state = AsyncData(current.copyWith(loadingMore: false, loadMoreFailed: true));
    }
  }
}
