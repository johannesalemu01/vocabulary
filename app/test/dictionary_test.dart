import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:mocktail/mocktail.dart';
import 'package:worddaily/core/network/api_client.dart';
import 'package:worddaily/core/storage/local_store.dart';
import 'package:worddaily/features/dictionary/data/dictionary_entry.dart';
import 'package:worddaily/features/dictionary/data/dictionary_repository.dart';
import 'package:worddaily/features/words/data/word.dart';

class _MockApi extends Mock implements ApiClient {}

Json _sereneJson({Json? featured}) => {
      'word': 'serene',
      'partOfSpeech': 'adjective',
      'phonetic': '/səˈriːn/',
      'definitions': [
        {'text': 'calm and peaceful', 'partOfSpeech': 'adjective', 'source': 'MW_LEARNERS'},
      ],
      'examples': ['The lake was serene at dawn.'],
      'synonyms': ['calm', 'tranquil'],
      'antonyms': ['agitated'],
      'audioUrl': 'https://media.merriam-webster.com/audio/prons/en/us/mp3/s/seren01.mp3',
      'sources': ['MW_LEARNERS', 'FREE_DICTIONARY'],
      'links': {'wordnik': null},
      'featured': featured,
    };

void main() {
  group('DictionaryEntry', () {
    test('parses the API shape and survives a cache round trip', () {
      final entry = DictionaryEntry.fromJson(_sereneJson(featured: {'date': '2026-12-15', 'wordId': 'w1'}));
      expect(entry.word, 'serene');
      expect(entry.definitions.single.text, 'calm and peaceful');
      expect(entry.sources, [WordSource.mwLearners, WordSource.freeDictionary]);
      expect(entry.featuredDate, '2026-12-15');

      final copy = DictionaryEntry.fromJson(entry.toJson());
      expect(copy.synonyms, entry.synonyms);
      expect(copy.audioUrl, entry.audioUrl);
      expect(copy.featuredDate, '2026-12-15');
      expect(DictionaryEntry.fromJson(_sereneJson()).featuredDate, isNull);
    });
  });

  group('DictionaryRepository', () {
    late Directory dir;
    late LocalStore store;
    late _MockApi api;
    late DictionaryRepository repository;
    var now = DateTime.utc(2026, 12, 17, 8);

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('worddaily_test');
      store = await LocalStore.openAt(dir.path);
      api = _MockApi();
      repository = DictionaryRepository(api, store, clock: () => now);
    });

    tearDown(() async {
      await Hive.close();
      await dir.delete(recursive: true);
    });

    test('cleans and validates search terms like the backend', () {
      expect(DictionaryRepository.normalize('  Ice   Cream '), 'ice cream');
      expect(DictionaryRepository.normalize('don’t'), "don't");
      expect(DictionaryRepository.isValid('serene'), isTrue);
      expect(DictionaryRepository.isValid('café'), isTrue);
      expect(DictionaryRepository.isValid('42'), isFalse);
      expect(DictionaryRepository.isValid('a/b'), isFalse);
      expect(DictionaryRepository.isValid('x' * 41), isFalse);
    });

    test('keeps every result, so it opens offline later', () async {
      when(() => api.getData('/dictionary/serene')).thenAnswer((_) async => _sereneJson());
      final online = await repository.lookup('Serene');
      expect(online.fromCache, isFalse);

      when(() => api.getData('/dictionary/serene'))
          .thenThrow(const ApiException(ApiErrorKind.offline, 'offline'));
      final offline = await repository.lookup('serene');
      expect(offline.fromCache, isTrue);
      expect(offline.value.word, 'serene');
      expect(repository.cached('SERENE')?.definitions.single.text, 'calm and peaceful');
    });

    test('encodes phrases in the request path', () async {
      when(() => api.getData(any())).thenAnswer((_) async => _sereneJson());
      await repository.lookup('ice cream');
      verify(() => api.getData('/dictionary/ice%20cream')).called(1);
    });

    test('turns a miss into WordNotFoundException with suggestions', () async {
      when(() => api.getData('/dictionary/assauge')).thenThrow(
        const ApiException(
          ApiErrorKind.notFound,
          'No definition found',
          statusCode: 404,
          code: 'NOT_FOUND',
          details: {
            'suggestions': ['assuage', 'assault'],
          },
        ),
      );
      expect(
        () => repository.lookup('assauge'),
        throwsA(isA<WordNotFoundException>().having((e) => e.suggestions, 'suggestions', ['assuage', 'assault'])),
      );
    });

    test('rethrows when offline and the word was never looked up', () async {
      when(() => api.getData(any())).thenThrow(const ApiException(ApiErrorKind.offline, 'offline'));
      expect(() => repository.lookup('serene'), throwsA(isA<ApiException>()));
    });

    test('recent searches: newest first, no duplicates, removable', () async {
      await repository.addRecent('serene');
      now = now.add(const Duration(minutes: 1));
      await repository.addRecent('candor');
      now = now.add(const Duration(minutes: 1));
      await repository.addRecent('Serene');
      expect(repository.recentSearches(), ['serene', 'candor']);

      await repository.removeRecent('serene');
      expect(repository.recentSearches(), ['candor']);
      await repository.clearRecent();
      expect(repository.recentSearches(), isEmpty);
    });
  });
}
