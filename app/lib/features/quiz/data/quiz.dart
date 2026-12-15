import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';

enum QuizType {
  definitionToWord('DEFINITION_TO_WORD', 'Which word fits'),
  wordToDefinition('WORD_TO_DEFINITION', 'What it means'),
  synonym('SYNONYM', 'Synonym'),
  fillInBlank('FILL_IN_BLANK', 'Fill in the blank'),
  listenAndChoose('LISTEN_AND_CHOOSE', 'Listen and choose');

  const QuizType(this.apiName, this.label);
  final String apiName;
  final String label;

  static QuizType fromApi(String value) =>
      values.firstWhere((type) => type.apiName == value, orElse: () => definitionToWord);
}

@immutable
class QuizQuestion {
  const QuizQuestion({
    required this.id,
    required this.wordId,
    required this.word,
    required this.type,
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.explanation,
    required this.audioUrl,
    required this.speakText,
  });

  factory QuizQuestion.fromJson(Json json, {String? word}) => QuizQuestion(
        id: json['id'] as String,
        wordId: json['wordId'] as String,
        word: json['word'] as String? ?? word ?? '',
        type: QuizType.fromApi(json['type'] as String),
        prompt: json['prompt'] as String,
        options: (json['options'] as List<dynamic>).cast<String>(),
        correctIndex: json['correctIndex'] as int,
        explanation: json['explanation'] as String? ?? '',
        audioUrl: json['audioUrl'] as String?,
        speakText: json['speakText'] as String?,
      );

  final String id;
  final String wordId;

  /// The word this question practises; review quizzes mix several words.
  final String word;
  final QuizType type;
  final String prompt;
  final List<String> options;
  final int correctIndex;
  final String explanation;

  /// For listen-and-choose: our hosted recording, or null to speak [speakText] on device.
  final String? audioUrl;
  final String? speakText;

  String get correctAnswer => options[correctIndex];
}

/// A playable set of questions: either one day's quiz or the weekly review.
@immutable
class Quiz {
  const Quiz({required this.questions, required this.words, this.wordId});

  factory Quiz.forWordJson(Json json) {
    final word = json['word'] as Map<String, dynamic>;
    final name = word['word'] as String;
    return Quiz(
      wordId: word['id'] as String,
      words: [name],
      questions: (json['questions'] as List<dynamic>)
          .map((item) => QuizQuestion.fromJson(item as Json, word: name))
          .toList(growable: false),
    );
  }

  factory Quiz.reviewJson(Json json) => Quiz(
        words: (json['words'] as List<dynamic>).map((item) => (item as Json)['word'] as String).toList(),
        questions: (json['questions'] as List<dynamic>)
            .map((item) => QuizQuestion.fromJson(item as Json))
            .toList(growable: false),
      );

  final List<QuizQuestion> questions;

  /// The words covered, for the results screen.
  final List<String> words;

  /// Set for a single day's quiz, null for the review.
  final String? wordId;

  bool get isReview => wordId == null;
}
