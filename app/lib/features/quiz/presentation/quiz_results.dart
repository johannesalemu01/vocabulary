import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/basics.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/motion.dart';
import '../../streak/streak_providers.dart';
import '../data/quiz.dart';

class QuizResults extends ConsumerWidget {
  const QuizResults({
    super.key,
    required this.quiz,
    required this.answers,
    required this.score,
    required this.onDone,
    required this.onRetake,
  });

  final Quiz quiz;
  final List<int> answers;
  final int score;
  final VoidCallback onDone;
  final VoidCallback onRetake;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.text;
    final total = quiz.questions.length;
    final streak = ref.watch(streakProvider);
    final missed = [
      for (var i = 0; i < answers.length; i++)
        if (answers[i] != quiz.questions[i].correctIndex) (question: quiz.questions[i], answer: answers[i]),
    ];

    final ratio = total == 0 ? 0.0 : score / total;
    final headline = switch (ratio) {
      1.0 => 'Flawless.',
      >= 0.8 => 'Beautifully done.',
      >= 0.6 => 'Nicely done.',
      _ => 'Keep going.',
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: CircleIconButton(icon: LucideIcons.x, semanticLabel: 'Close quiz', onPressed: onDone),
        ),
        const SizedBox(height: 24),
        const Center(child: MicroLabel('Quiz complete')),
        const SizedBox(height: 32),
        FadeRise(
          child: Center(
            child: Semantics(
              label: 'Score $score out of $total',
              excludeSemantics: true,
              child: SizedBox(
                width: 180,
                height: 180,
                child: CustomPaint(
                  painter: _ScoreRing(progress: ratio, track: c.hairline, fill: c.accent),
                  child: Center(
                    child: Text(
                      '$score/$total',
                      style: t.hero.copyWith(fontSize: total >= 10 ? 64 : 84, height: 1),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 32),
        FadeRise.staggered(1, child: Text(headline, textAlign: TextAlign.center, style: t.displayLarge)),
        const SizedBox(height: 10),
        FadeRise.staggered(
          2,
          child: Text.rich(
            textAlign: TextAlign.center,
            quiz.isReview
                ? TextSpan(text: 'You reviewed ${quiz.words.length} ${quiz.words.length == 1 ? 'word' : 'words'}.')
                : TextSpan(
                    children: [
                      TextSpan(text: ratio >= 0.6 ? 'You know ' : 'Give '),
                      TextSpan(
                        text: quiz.words.first,
                        style: const TextStyle(fontFamily: AppFonts.display, fontStyle: FontStyle.italic, fontSize: 19),
                      ),
                      TextSpan(text: ratio >= 0.6 ? ' now.' : ' another look, then try again.'),
                    ],
                  ),
            style: t.body.copyWith(color: c.muted),
          ),
        ),
        const SizedBox(height: 32),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            StreakPill(days: streak.current, large: true),
            if (streak.activeToday) ...[
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: c.accentTint, borderRadius: BorderRadius.circular(999)),
                child: Text(
                  'Today counts',
                  style: t.caption.copyWith(color: c.accent, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ],
        ),
        if (missed.isNotEmpty) ...[
          const SizedBox(height: 48),
          const MicroLabel('Review'),
          const SizedBox(height: 12),
          for (final item in missed) ...[
            _MissedCard(question: item.question, answer: item.answer),
            const SizedBox(height: 12),
          ],
        ],
        const SizedBox(height: 36),
        PillButton(label: 'Done', onPressed: onDone),
        const SizedBox(height: 12),
        PillButton(label: 'Retake quiz', style: PillButtonStyle.secondary, onPressed: onRetake),
      ],
    );
  }
}

class _MissedCard extends StatelessWidget {
  const _MissedCard({required this.question, required this.answer});

  final QuizQuestion question;
  final int answer;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    Widget line({required bool correct, required String text}) => Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: correct ? c.successTint : c.errorTint,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(correct ? LucideIcons.check : LucideIcons.x, size: 20, color: correct ? c.success : c.error),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  text,
                  semanticsLabel: correct ? 'Correct answer: $text' : 'Your answer: $text',
                  style: t.body.copyWith(
                    height: 1.35,
                    color: correct ? c.success : c.error,
                    fontWeight: correct ? FontWeight.w500 : FontWeight.w400,
                    decoration: correct ? null : TextDecoration.lineThrough,
                    decorationColor: c.error.withValues(alpha: 0.5),
                  ),
                ),
              ),
            ],
          ),
        );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        border: Border.all(color: c.hairline),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(question.type.label, style: t.caption),
          const SizedBox(height: 6),
          Text(question.prompt, style: t.secondary.copyWith(color: c.ink)),
          const SizedBox(height: 12),
          line(correct: false, text: question.options[answer]),
          const SizedBox(height: 8),
          line(correct: true, text: question.correctAnswer),
        ],
      ),
    );
  }
}

class _ScoreRing extends CustomPainter {
  const _ScoreRing({required this.progress, required this.track, required this.fill});

  final double progress;
  final Color track;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 6.0;
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(stroke / 2);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(arcRect, 0, math.pi * 2, false, base..color = track);
    if (progress > 0) {
      canvas.drawArc(arcRect, -math.pi / 2, math.pi * 2 * progress, false, base..color = fill);
    }
  }

  @override
  bool shouldRepaint(_ScoreRing old) => old.progress != progress || old.track != track || old.fill != fill;
}
