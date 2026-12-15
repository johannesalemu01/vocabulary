import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:worddaily/core/utils/highlight.dart';
import 'package:worddaily/features/quiz/data/quiz.dart';
import 'package:worddaily/features/words/data/word.dart';

void main() {
  final json = <String, dynamic>{
    'id': 'w1',
    'word': 'assuage',
    'date': '2026-12-15',
    'partOfSpeech': 'verb',
    'phonetic': '/əˈsweɪdʒ/',
    'definitions': [
      {'text': 'to make an unpleasant feeling less severe', 'source': 'MW_LEARNERS', 'partOfSpeech': 'verb'},
    ],
    'examples': ["The company tried to assuage investors' fears."],
    'synonyms': ['ease', 'soothe'],
    'antonyms': ['aggravate'],
    'audioUrl': 'http://localhost:3000/media/audio/2026-12-15-assuage.mp3',
    'sources': ['MW_LEARNERS', 'FREE_DICTIONARY', 'SEED', 'SOMETHING_NEW'],
    'links': {'wordnik': null},
    'createdAt': '2026-12-15T13:06:43.306Z',
  };

  test('Word parses the API shape and survives a cache round trip', () {
    final word = Word.fromJson(json);
    expect(word.word, 'assuage');
    expect(word.day, DateTime(2026, 12, 15));
    expect(word.shortDefinition, startsWith('to make'));
    // Unknown sources from a newer backend are ignored rather than crashing.
    expect(word.sources, [WordSource.mwLearners, WordSource.freeDictionary, WordSource.seed]);

    final roundTrip = Word.fromJson(word.toJson());
    expect(roundTrip.toJson(), word.toJson());
  });

  test('highlightWord emphasises inflected forms', () {
    const emphasis = TextStyle(fontStyle: FontStyle.italic);
    final spans = highlightWord('She assuaged their fears, assuaging everyone.', 'assuage', emphasis: emphasis);
    final emphasised = spans.where((span) => span.style == emphasis).map((span) => span.text).toList();
    expect(emphasised, ['assuaged', 'assuaging']);
    expect(spans.map((span) => span.text).join(), 'She assuaged their fears, assuaging everyone.');
  });

  test('Quiz parses a day quiz and a review quiz', () {
    final question = {
      'id': 'q1',
      'wordId': 'w1',
      'type': 'FILL_IN_BLANK',
      'prompt': 'The company tried to _____ fears.',
      'options': ['juxtapose', 'ameliorate', 'assuage', 'obfuscate'],
      'correctIndex': 2,
      'explanation': '“Assuage” fits.',
      'audioUrl': null,
      'speakText': null,
    };
    final day = Quiz.forWordJson({'word': json, 'questions': [question]});
    expect(day.isReview, isFalse);
    expect(day.questions.single.correctAnswer, 'assuage');
    expect(day.questions.single.word, 'assuage');
    expect(day.questions.single.type, QuizType.fillInBlank);

    final review = Quiz.reviewJson({
      'days': 7,
      'words': [
        {'id': 'w1', 'word': 'assuage', 'date': '2026-12-15'},
      ],
      'questions': [
        {...question, 'word': 'assuage'},
      ],
    });
    expect(review.isReview, isTrue);
    expect(review.words, ['assuage']);
  });
}
