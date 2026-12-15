import 'package:flutter/painting.dart';

/// Matches the word and simple inflections ("assuage" → "assuaged", "assuaging").
RegExp wordFormPattern(String word) {
  final lower = word.toLowerCase();
  final stem = lower.length > 4 && lower.endsWith('e') ? lower.substring(0, lower.length - 1) : lower;
  return RegExp('\\b${RegExp.escape(stem)}\\w*', caseSensitive: false);
}

/// Splits [text] into spans, styling every form of [word] with [emphasis].
List<TextSpan> highlightWord(String text, String word, {required TextStyle emphasis}) {
  final spans = <TextSpan>[];
  var cursor = 0;
  for (final match in wordFormPattern(word).allMatches(text)) {
    if (match.start > cursor) spans.add(TextSpan(text: text.substring(cursor, match.start)));
    spans.add(TextSpan(text: match.group(0), style: emphasis));
    cursor = match.end;
  }
  if (cursor < text.length) spans.add(TextSpan(text: text.substring(cursor)));
  return spans;
}
