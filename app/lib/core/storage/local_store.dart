import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

/// Hive boxes used across the app. Values are stored as JSON strings or primitives, so no
/// generated type adapters are needed and the cached shape always matches the API's.
class LocalStore {
  LocalStore._(
    this.words,
    this.quizzes,
    this.archive,
    this.favorites,
    this.activity,
    this.quizResults,
    this.settings,
    this.lookups,
    this.searches,
  );

  /// Word JSON keyed by ISO date (`2026-12-15`), plus [latestWordKey] for the newest one.
  final Box<String> words;

  /// Quiz JSON keyed by word id, plus [reviewQuizKey].
  final Box<String> quizzes;

  /// First archive page as last seen online.
  final Box<String> archive;

  /// Saved word JSON keyed by word id.
  final Box<String> favorites;

  /// Days the user was active, keyed by local ISO date.
  final Box<bool> activity;

  /// Best quiz score per word id, as `{"score":4,"total":5}`.
  final Box<String> quizResults;

  final Box<Object> settings;

  /// Dictionary result JSON keyed by the normalized search term, so past lookups work offline.
  final Box<String> lookups;

  /// Recent dictionary searches: term → ISO timestamp of the last time it was looked up.
  final Box<String> searches;

  static const latestWordKey = '_latest';
  static const reviewQuizKey = '_review';
  static const archiveFirstPageKey = 'page1';

  static Future<LocalStore> open() async {
    await Hive.initFlutter('worddaily');
    return _openBoxes();
  }

  /// Opens the boxes in [directory] without Flutter plugins, for tests.
  @visibleForTesting
  static Future<LocalStore> openAt(String directory) async {
    Hive.init(directory);
    return _openBoxes();
  }

  static Future<LocalStore> _openBoxes() async {
    return LocalStore._(
      await Hive.openBox<String>('words'),
      await Hive.openBox<String>('quizzes'),
      await Hive.openBox<String>('archive'),
      await Hive.openBox<String>('favorites'),
      await Hive.openBox<bool>('activity'),
      await Hive.openBox<String>('quiz_results'),
      await Hive.openBox<Object>('settings'),
      await Hive.openBox<String>('lookups'),
      await Hive.openBox<String>('searches'),
    );
  }

  /// Clears content that can be downloaded again. Favorites, streak, settings and search
  /// history are kept.
  Future<void> clearContentCache() async {
    await Future.wait([words.clear(), quizzes.clear(), archive.clear(), lookups.clear()]);
  }

  static Map<String, dynamic>? decode(String? raw) {
    if (raw == null) return null;
    final value = jsonDecode(raw);
    return value is Map<String, dynamic> ? value : null;
  }

  static String encode(Map<String, dynamic> json) => jsonEncode(json);
}
