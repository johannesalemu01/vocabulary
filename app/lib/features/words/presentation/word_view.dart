import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/highlight.dart';
import '../../../core/widgets/basics.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/motion.dart';
import '../../favorites/favorites_providers.dart';
import '../data/word.dart';

/// The word, its pronunciation, definitions, example and related words. Shared by Today, the
/// archive detail screen and dictionary results.
class WordView extends ConsumerWidget {
  const WordView({super.key, required this.word, this.label = 'Word of the day', this.onWordTap});

  final WordContent word;
  final String label;

  /// When set, synonyms and antonyms become buttons that call it (to look them up).
  final ValueChanged<String>? onWordTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.text;
    var stagger = 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FadeRise.staggered(stagger++, child: _Hero(word: word, label: label)),
        const SizedBox(height: 24),
        FadeRise.staggered(stagger++, child: _Pronunciation(word: word)),
        const SizedBox(height: 32),
        Divider(color: c.hairline, height: 1),
        const SizedBox(height: 32),
        if (word.definitions.isNotEmpty)
          FadeRise.staggered(
            stagger++,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const MicroLabel('Definitions'),
                const SizedBox(height: 16),
                for (final (index, definition) in word.definitions.indexed) ...[
                  if (index > 0) const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 26,
                        child: Text(
                          '${index + 1}.',
                          style: t.listWord.copyWith(fontSize: 18, height: 1.45, color: c.subtle),
                        ),
                      ),
                      Expanded(child: Text(definition.text, style: t.body)),
                    ],
                  ),
                ],
                const SizedBox(height: 32),
              ],
            ),
          ),
        if (word.examples.isNotEmpty)
          FadeRise.staggered(stagger++, child: _ExampleCard(word: word)),
        if (word.synonyms.isNotEmpty) ...[
          const MicroLabel('Synonyms'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final synonym in word.synonyms)
                WordChip(
                  synonym,
                  onTap: onWordTap == null ? null : () => onWordTap!(synonym),
                  semanticLabel: onWordTap == null ? null : 'Look up $synonym',
                ),
            ],
          ),
          const SizedBox(height: 24),
        ],
        if (word.antonyms.isNotEmpty) ...[
          const MicroLabel('Antonyms'),
          const SizedBox(height: 8),
          if (onWordTap == null)
            Text(word.antonyms.join(' · '), style: t.secondary.copyWith(color: c.subtle))
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final antonym in word.antonyms)
                  WordChip(antonym, onTap: () => onWordTap!(antonym), semanticLabel: 'Look up $antonym'),
              ],
            ),
          const SizedBox(height: 24),
        ],
        if (word.examples.length > 1) ...[
          const MicroLabel('More examples'),
          const SizedBox(height: 12),
          for (final example in word.examples.skip(1)) ...[
            Text.rich(
              TextSpan(
                children: highlightWord(
                  example,
                  word.word,
                  emphasis: TextStyle(fontWeight: FontWeight.w500, color: c.ink),
                ),
              ),
              style: t.secondary,
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 14),
        ],
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.word, required this.label});

  final WordContent word;
  final String label;

  @override
  Widget build(BuildContext context) {
    final word = this.word;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MicroLabel(label),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(word.word, style: context.text.hero),
                ),
              ),
            ),
            // Only words of the day can be saved; they're what the Saved tab and quizzes track.
            if (word is Word) ...[const SizedBox(width: 12), _SaveButton(word: word)],
          ],
        ),
      ],
    );
  }
}

class _SaveButton extends ConsumerWidget {
  const _SaveButton({required this.word});

  final Word word;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(isFavoriteProvider(word.id));
    return CircleIconButton(
      icon: saved ? Icons.bookmark_rounded : LucideIcons.bookmark,
      color: saved ? context.colors.accent : null,
      semanticLabel: saved ? 'Remove from saved' : 'Save word',
      onPressed: () async {
        final nowSaved = await ref.read(favoritesProvider.notifier).toggle(word);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(nowSaved ? 'Saved “${word.word}”' : 'Removed from saved'),
              duration: const Duration(seconds: 2),
            ),
          );
      },
    );
  }
}

class _Pronunciation extends ConsumerWidget {
  const _Pronunciation({required this.word});

  final WordContent word;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 8,
      children: [
        CircleIconButton(
          icon: LucideIcons.volume2,
          style: CircleIconStyle.accent,
          semanticLabel: 'Play pronunciation',
          onPressed: () => ref.read(audioServiceProvider).play(url: word.audioUrl, text: word.word),
        ),
        if (word.phonetic != null) Text(word.phonetic!, style: context.text.body.copyWith(color: c.muted)),
        if (word.partOfSpeech != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
            decoration: BoxDecoration(
              border: Border.all(color: c.hairline),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(word.partOfSpeech!, style: context.text.partOfSpeech),
          ),
      ],
    );
  }
}

class _ExampleCard extends StatelessWidget {
  const _ExampleCard({required this.word});

  final WordContent word;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Padding(
      padding: const EdgeInsets.only(bottom: 32),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(20)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const MicroLabel('In a sentence'),
            const SizedBox(height: 12),
            Text.rich(
              TextSpan(
                children: [
                  const TextSpan(text: '“'),
                  ...highlightWord(
                    word.examples.first,
                    word.word,
                    emphasis: TextStyle(fontStyle: FontStyle.italic, color: c.accent),
                  ),
                  const TextSpan(text: '”'),
                ],
              ),
              style: t.quote,
            ),
          ],
        ),
      ),
    );
  }
}

/// Credits the providers behind a word, as their terms require.
class WordAttribution extends StatelessWidget {
  const WordAttribution({super.key, required this.word});

  final WordContent word;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final parts = <String>[
      if (word.sources.any((source) => source.isMerriamWebster)) 'Definitions & audio from Merriam-Webster',
      if (word.sources.contains(WordSource.freeDictionary)) 'Wiktionary (CC BY-SA)',
      if (word.sources.contains(WordSource.wordnik)) 'Word pick by Wordnik',
    ];
    if (parts.isEmpty && word.wordnikUrl == null) return const SizedBox.shrink();
    return Column(
      children: [
        if (parts.isNotEmpty)
          Text(
            parts.join(' · '),
            textAlign: TextAlign.center,
            style: context.text.micro.copyWith(letterSpacing: 0, fontWeight: FontWeight.w400),
          ),
        if (word.wordnikUrl != null)
          TextButton.icon(
            onPressed: () => launchUrl(Uri.parse(word.wordnikUrl!), mode: LaunchMode.externalApplication),
            icon: Icon(LucideIcons.externalLink, size: 14, color: c.accent),
            label: Text('See “${word.word}” on Wordnik'),
          ),
      ],
    );
  }
}
