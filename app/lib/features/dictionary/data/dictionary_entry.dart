import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../../words/data/word.dart';

/// A dictionary result from `/api/v1/dictionary/:term`.
@immutable
class DictionaryEntry implements WordContent {
  const DictionaryEntry({
    required this.word,
    required this.partOfSpeech,
    required this.phonetic,
    required this.definitions,
    required this.examples,
    required this.synonyms,
    required this.antonyms,
    required this.audioUrl,
    required this.sources,
    required this.wordnikUrl,
    required this.featuredDate,
  });

  factory DictionaryEntry.fromJson(Json json) {
    List<String> strings(String key) => (json[key] as List<dynamic>? ?? const []).cast<String>();
    final links = json['links'] as Map<String, dynamic>?;
    final featured = json['featured'] as Map<String, dynamic>?;
    return DictionaryEntry(
      word: json['word'] as String,
      partOfSpeech: json['partOfSpeech'] as String?,
      phonetic: json['phonetic'] as String?,
      definitions: (json['definitions'] as List<dynamic>? ?? const [])
          .map((item) => Definition.fromJson(item as Json))
          .toList(growable: false),
      examples: strings('examples'),
      synonyms: strings('synonyms'),
      antonyms: strings('antonyms'),
      audioUrl: json['audioUrl'] as String?,
      sources: strings('sources').map(WordSource.fromApi).whereType<WordSource>().toList(growable: false),
      wordnikUrl: links?['wordnik'] as String?,
      featuredDate: featured?['date'] as String?,
    );
  }

  @override
  final String word;
  @override
  final String? partOfSpeech;
  @override
  final String? phonetic;
  @override
  final List<Definition> definitions;
  @override
  final List<String> examples;
  @override
  final List<String> synonyms;
  @override
  final List<String> antonyms;
  @override
  final String? audioUrl;
  @override
  final List<WordSource> sources;
  @override
  final String? wordnikUrl;

  /// ISO date (`yyyy-MM-dd`) when this word was the word of the day, if it has been.
  final String? featuredDate;

  Json toJson() => {
        'word': word,
        'partOfSpeech': partOfSpeech,
        'phonetic': phonetic,
        'definitions': definitions.map((d) => d.toJson()).toList(),
        'examples': examples,
        'synonyms': synonyms,
        'antonyms': antonyms,
        'audioUrl': audioUrl,
        'sources': sources.map((s) => s.apiName).toList(),
        'links': {'wordnik': wordnikUrl},
        'featured': featuredDate == null ? null : {'date': featuredDate},
      };
}

/// The dictionary doesn't know the word; [suggestions] are similar spellings, if any.
class WordNotFoundException implements Exception {
  const WordNotFoundException(this.term, this.suggestions);

  final String term;
  final List<String> suggestions;

  @override
  String toString() => 'WordNotFoundException($term, $suggestions)';
}
