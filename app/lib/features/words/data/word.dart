import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/dates.dart';

/// Data sources as reported by the backend; used for attribution.
enum WordSource {
  wordnik('WORDNIK'),
  mwLearners('MW_LEARNERS'),
  mwCollegiate('MW_COLLEGIATE'),
  freeDictionary('FREE_DICTIONARY'),
  seed('SEED');

  const WordSource(this.apiName);
  final String apiName;

  static WordSource? fromApi(String value) {
    for (final source in values) {
      if (source.apiName == value) return source;
    }
    return null;
  }

  bool get isMerriamWebster => this == mwLearners || this == mwCollegiate;
}

@immutable
class Definition {
  const Definition({required this.text, this.partOfSpeech, required this.source});

  factory Definition.fromJson(Json json) => Definition(
        text: json['text'] as String,
        partOfSpeech: json['partOfSpeech'] as String?,
        source: json['source'] as String? ?? '',
      );

  final String text;
  final String? partOfSpeech;
  final String source;

  Json toJson() => {'text': text, 'partOfSpeech': partOfSpeech, 'source': source};
}

/// Everything the word screens display. A word of the day ([Word]) and a dictionary result
/// (`DictionaryEntry`) both provide it, so they share the same layout.
abstract interface class WordContent {
  String get word;
  String? get partOfSpeech;
  String? get phonetic;
  List<Definition> get definitions;
  List<String> get examples;
  List<String> get synonyms;
  List<String> get antonyms;
  String? get audioUrl;
  List<WordSource> get sources;

  /// Link to the word on wordnik.com, required by Wordnik's terms when Wordnik picked the word.
  String? get wordnikUrl;
}

/// The normalized word shape served by `/api/v1/words`.
@immutable
class Word implements WordContent {
  const Word({
    required this.id,
    required this.word,
    required this.date,
    required this.partOfSpeech,
    required this.phonetic,
    required this.definitions,
    required this.examples,
    required this.synonyms,
    required this.antonyms,
    required this.audioUrl,
    required this.sources,
    required this.wordnikUrl,
  });

  factory Word.fromJson(Json json) {
    List<String> strings(String key) => (json[key] as List<dynamic>? ?? const []).cast<String>();
    final links = json['links'] as Map<String, dynamic>?;
    return Word(
      id: json['id'] as String,
      word: json['word'] as String,
      date: json['date'] as String,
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
    );
  }

  final String id;
  @override
  final String word;

  /// ISO date (`yyyy-MM-dd`) this word was featured.
  final String date;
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

  DateTime get day => parseIsoDate(date);
  String get shortDefinition => definitions.isEmpty ? '' : definitions.first.text;

  Json toJson() => {
        'id': id,
        'word': word,
        'date': date,
        'partOfSpeech': partOfSpeech,
        'phonetic': phonetic,
        'definitions': definitions.map((d) => d.toJson()).toList(),
        'examples': examples,
        'synonyms': synonyms,
        'antonyms': antonyms,
        'audioUrl': audioUrl,
        'sources': sources.map((s) => s.apiName).toList(),
        'links': {'wordnik': wordnikUrl},
      };

  @override
  bool operator ==(Object other) => other is Word && other.id == id && other.date == date;

  @override
  int get hashCode => Object.hash(id, date);
}

/// One page of the archive.
@immutable
class WordPage {
  const WordPage({required this.words, required this.page, required this.totalPages, required this.total});

  final List<Word> words;
  final int page;
  final int totalPages;
  final int total;

  bool get hasMore => page < totalPages;
}
