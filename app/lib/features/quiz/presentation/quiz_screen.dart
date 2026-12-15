import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/providers.dart';
import '../../audio/data/audio_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/highlight.dart';
import '../../../core/widgets/basics.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/states.dart';
import '../../streak/streak_providers.dart';
import '../data/quiz.dart';
import '../data/quiz_repository.dart';
import '../quiz_providers.dart';
import 'quiz_results.dart';

/// One question at a time with instant feedback, then the results. [wordId] null = weekly review.
class QuizScreen extends ConsumerWidget {
  const QuizScreen({super.key, required this.wordId});

  final String? wordId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quiz = ref.watch(quizProvider(wordId));
    return Scaffold(
      body: SafeArea(
        child: switch (quiz) {
          AsyncValue(:final value?) when value.value.questions.isEmpty => _Closable(
              child: MessageState(
                icon: LucideIcons.sparkles,
                title: 'Nothing to review yet',
                message: 'Come back after a few days of words and the review will mix them together.',
                actionLabel: 'Back to today',
                onAction: () => context.go('/today'),
              ),
            ),
          AsyncValue(:final value?) => _QuizSession(quiz: value.value),
          AsyncValue(:final error?) => _Closable(
              child: ErrorState(error: error, onRetry: () => ref.invalidate(quizProvider(wordId))),
            ),
          _ => const _Closable(child: Center(child: SkeletonBox(width: 260, height: 120, radius: 20))),
        },
      ),
    );
  }
}

class _Closable extends StatelessWidget {
  const _Closable({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
            child: CircleIconButton(
              icon: LucideIcons.x,
              semanticLabel: 'Close quiz',
              onPressed: () => _close(context),
            ),
          ),
          Expanded(child: child),
        ],
      );
}

void _close(BuildContext context) => context.canPop() ? context.pop() : context.go('/today');

class _QuizSession extends ConsumerStatefulWidget {
  const _QuizSession({required this.quiz});

  final Quiz quiz;

  @override
  ConsumerState<_QuizSession> createState() => _QuizSessionState();
}

class _QuizSessionState extends ConsumerState<_QuizSession> {
  int _index = 0;
  int? _selected;
  final List<int> _answers = [];
  bool _finished = false;

  QuizQuestion get _question => widget.quiz.questions[_index];
  int get _total => widget.quiz.questions.length;

  // Kept so dispose() can stop playback without touching `ref`.
  late final AudioService _audio;

  @override
  void initState() {
    super.initState();
    _audio = ref.read(audioServiceProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) => _autoplay());
  }

  @override
  void dispose() {
    _audio.stop();
    super.dispose();
  }

  void _autoplay() {
    if (mounted && _question.type == QuizType.listenAndChoose) _playPrompt();
  }

  void _playPrompt() {
    final question = _question;
    _audio.play(url: question.audioUrl, text: question.speakText ?? question.word);
  }

  void _answer(int option) {
    if (_selected != null) return;
    final correct = option == _question.correctIndex;
    if (correct) {
      HapticFeedback.lightImpact();
    } else {
      HapticFeedback.mediumImpact();
    }
    setState(() {
      _selected = option;
      _answers.add(option);
    });
  }

  Future<void> _next() async {
    if (_index + 1 < _total) {
      setState(() {
        _index++;
        _selected = null;
      });
      _autoplay();
      return;
    }
    final score = _score;
    final wordId = widget.quiz.wordId;
    if (wordId != null) {
      await ref.read(quizRepositoryProvider).recordScore(wordId, QuizScore(score: score, total: _total));
      ref.invalidate(bestScoreProvider(wordId));
    }
    await ref.read(streakProvider.notifier).markActive();
    if (mounted) setState(() => _finished = true);
  }

  void _restart() {
    setState(() {
      _index = 0;
      _selected = null;
      _answers.clear();
      _finished = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _autoplay());
  }

  int get _score {
    var score = 0;
    for (var i = 0; i < _answers.length; i++) {
      if (_answers[i] == widget.quiz.questions[i].correctIndex) score++;
    }
    return score;
  }

  @override
  Widget build(BuildContext context) {
    if (_finished) {
      return QuizResults(
        quiz: widget.quiz,
        answers: List.unmodifiable(_answers),
        score: _score,
        onDone: () => _close(context),
        onRetake: _restart,
      );
    }

    final question = _question;
    final answered = _selected != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
          child: Row(
            children: [
              CircleIconButton(icon: LucideIcons.x, semanticLabel: 'Close quiz', onPressed: () => _close(context)),
              Expanded(
                child: Center(child: SegmentedProgress(total: _total, filled: _index + (answered ? 1 : 0))),
              ),
              SizedBox(
                width: 44,
                child: Text(
                  '${_index + 1} / $_total',
                  textAlign: TextAlign.right,
                  style: context.text.caption.copyWith(fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: ListView(
              key: ValueKey(question.id + _index.toString()),
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
              children: [
                FadeRise(child: _Prompt(question: question, onListen: _playPrompt)),
                const SizedBox(height: 32),
                for (final (i, option) in question.options.indexed) ...[
                  if (i > 0) const SizedBox(height: 12),
                  _OptionTile(
                    letter: String.fromCharCode(65 + i),
                    label: option,
                    state: _optionState(i),
                    onTap: answered ? null : () => _answer(i),
                  ),
                ],
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          alignment: Alignment.bottomCenter,
          child: answered
              ? _FeedbackSheet(
                  question: question,
                  correct: _selected == question.correctIndex,
                  isLast: _index + 1 == _total,
                  onNext: _next,
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  _OptionState _optionState(int i) {
    final selected = _selected;
    if (selected == null) return _OptionState.idle;
    if (i == _question.correctIndex) return _OptionState.correct;
    if (i == selected) return _OptionState.wrong;
    return _OptionState.faded;
  }
}

class _Prompt extends StatelessWidget {
  const _Prompt({required this.question, required this.onListen});

  final QuizQuestion question;
  final VoidCallback onListen;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MicroLabel(question.type.label),
        const SizedBox(height: 16),
        if (question.type == QuizType.listenAndChoose) ...[
          Row(
            children: [
              CircleIconButton(
                icon: LucideIcons.volume2,
                style: CircleIconStyle.accent,
                size: 72,
                iconSize: 30,
                semanticLabel: 'Play the word',
                onPressed: onListen,
              ),
              const SizedBox(width: 16),
              Expanded(child: Text('Tap to listen again', style: t.caption)),
            ],
          ),
          const SizedBox(height: 24),
          Text(question.prompt, style: t.prompt),
        ] else if (question.type == QuizType.fillInBlank)
          Text.rich(TextSpan(children: _blankSpans(question.prompt, c.ink)), style: t.prompt)
        else
          Text(question.prompt, style: t.prompt),
      ],
    );
  }

  // Draws the "_____" gap as an underline rather than literal underscores.
  static List<InlineSpan> _blankSpans(String prompt, Color color) {
    final parts = prompt.split(RegExp('_{3,}'));
    return [
      for (var i = 0; i < parts.length; i++) ...[
        TextSpan(text: parts[i]),
        if (i < parts.length - 1)
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: Semantics(
              label: 'blank',
              child: Container(
                width: 96,
                height: 1,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                color: color,
              ),
            ),
          ),
      ],
    ];
  }
}

enum _OptionState { idle, correct, wrong, faded }

class _OptionTile extends StatelessWidget {
  const _OptionTile({required this.letter, required this.label, required this.state, required this.onTap});

  final String letter;
  final String label;
  final _OptionState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (background, border, badge, badgeForeground) = switch (state) {
      _OptionState.correct => (c.successTint, c.success, c.success, c.background),
      _OptionState.wrong => (c.errorTint, c.error, c.error, c.background),
      _ => (Colors.transparent, c.hairline, c.surface, c.ink),
    };
    final semantic = switch (state) {
      _OptionState.correct => 'Correct answer: $label',
      _OptionState.wrong => 'Your answer, incorrect: $label',
      _ => 'Option $letter: $label',
    };

    return AnimatedOpacity(
      opacity: state == _OptionState.faded ? 0.5 : 1,
      duration: const Duration(milliseconds: 200),
      child: Pressable(
        onTap: onTap,
        semanticLabel: semantic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: border),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 28,
                height: 28,
                decoration: BoxDecoration(color: badge, borderRadius: BorderRadius.circular(8)),
                alignment: Alignment.center,
                child: switch (state) {
                  _OptionState.correct => Icon(LucideIcons.check, size: 18, color: badgeForeground),
                  _OptionState.wrong => Icon(LucideIcons.x, size: 18, color: badgeForeground),
                  _ => Text(
                      letter,
                      style: TextStyle(
                        fontFamily: AppFonts.body,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: badgeForeground,
                      ),
                    ),
                },
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  label,
                  style: context.text.body.copyWith(fontWeight: FontWeight.w500, height: 1.35),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeedbackSheet extends StatelessWidget {
  const _FeedbackSheet({
    required this.question,
    required this.correct,
    required this.isLast,
    required this.onNext,
  });

  final QuizQuestion question;
  final bool correct;
  final bool isLast;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final tone = correct ? c.success : c.error;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        decoration: BoxDecoration(
          color: correct ? c.successTint : c.errorTint,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(correct ? LucideIcons.circleCheck : LucideIcons.circleX, size: 22, color: tone),
                const SizedBox(width: 8),
                Text(
                  correct ? 'Correct' : 'Not quite',
                  style: t.body.copyWith(fontWeight: FontWeight.w600, color: tone),
                ),
              ],
            ),
            if (question.explanation.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text.rich(
                TextSpan(
                  children: highlightWord(
                    question.explanation,
                    question.word,
                    emphasis: const TextStyle(
                      fontFamily: AppFonts.display,
                      fontStyle: FontStyle.italic,
                      fontSize: 21,
                    ),
                  ),
                ),
                style: t.body,
              ),
            ],
            const SizedBox(height: 24),
            PillButton(label: isLast ? 'See results' : 'Next question', onPressed: onNext),
          ],
        ),
      ),
    );
  }
}
