import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/buttons.dart';
import '../../words/data/word.dart';
import '../quiz_providers.dart';

/// "Take today's quiz · 5 questions →". Watching the quiz here also caches it for offline use.
class QuizButton extends ConsumerWidget {
  const QuizButton({super.key, required this.word, this.label = "Take today's quiz"});

  final Word word;
  final String label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final quiz = ref.watch(quizProvider(word.id));
    final best = ref.watch(bestScoreProvider(word.id));
    final count = quiz.value?.value.questions.length;

    final detail = best != null
        ? 'Best ${best.score}/${best.total}'
        : count != null
            ? '$count questions'
            : null;

    return PillButton(
      label: best != null ? 'Retake the quiz' : label,
      alignStart: true,
      onPressed: quiz.hasError && count == null ? null : () => context.push('/quiz/${word.id}'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (detail != null)
            Text(detail, style: TextStyle(fontSize: 13, color: c.actionForeground.withValues(alpha: 0.6))),
          const SizedBox(width: 8),
          Icon(LucideIcons.arrowRight, size: 18, color: c.actionForeground.withValues(alpha: 0.6)),
        ],
      ),
    );
  }
}
