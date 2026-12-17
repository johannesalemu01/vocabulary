import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/basics.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/states.dart';
import '../../words/presentation/word_view.dart';
import '../data/dictionary_entry.dart';
import '../dictionary_providers.dart';

/// One dictionary result, opened from the Dictionary tab or by tapping a synonym anywhere.
class EntryScreen extends ConsumerWidget {
  const EntryScreen({super.key, required this.term});

  final String term;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lookup = ref.watch(lookupProvider(term));
    void lookUp(String word) => context.push(dictionaryEntryPath(word));

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: Row(
                children: [
                  CircleIconButton(
                    icon: LucideIcons.arrowLeft,
                    semanticLabel: 'Back',
                    onPressed: () => context.canPop() ? context.pop() : context.go('/dictionary'),
                  ),
                  const SizedBox(width: 16),
                  Text('Dictionary', style: context.text.secondary.copyWith(fontWeight: FontWeight.w500)),
                ],
              ),
            ),
            Expanded(
              child: switch (lookup) {
                AsyncValue(:final value?) => ListView(
                    padding: const EdgeInsets.fromLTRB(24, 32, 24, 40),
                    children: [
                      if (value.fromCache) ...[
                        const Align(alignment: Alignment.centerLeft, child: OfflineBanner()),
                        const SizedBox(height: 24),
                      ],
                      WordView(
                        word: value.value,
                        label: value.value.featuredDate == null ? 'Dictionary' : 'Was a word of the day',
                        onWordTap: lookUp,
                      ),
                      if (value.value.featuredDate case final date?) ...[
                        const SizedBox(height: 8),
                        PillButton(
                          label: 'Open ${formatLongDate(parseIsoDate(date))}',
                          style: PillButtonStyle.secondary,
                          onPressed: () => context.push('/word/$date'),
                        ),
                      ],
                      const SizedBox(height: 24),
                      WordAttribution(word: value.value),
                    ],
                  ),
                AsyncValue(error: final WordNotFoundException missing) => _NotFound(
                    term: missing.term,
                    suggestions: missing.suggestions,
                    onSuggestion: (word) => context.pushReplacement(dictionaryEntryPath(word)),
                  ),
                AsyncValue(:final error?) => ErrorState(
                    error: error,
                    onRetry: () => ref.invalidate(lookupProvider(term)),
                  ),
                _ => const _EntrySkeleton(),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _NotFound extends StatelessWidget {
  const _NotFound({required this.term, required this.suggestions, required this.onSuggestion});

  final String term;
  final List<String> suggestions;
  final ValueChanged<String> onSuggestion;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 48, 24, 40),
      children: [
        FadeRise(
          child: Column(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(color: c.surface, shape: BoxShape.circle),
                child: Icon(LucideIcons.searchX, size: 26, color: c.subtle),
              ),
              const SizedBox(height: 20),
              Text(
                'No definition found',
                textAlign: TextAlign.center,
                style: context.text.displayLarge.copyWith(fontSize: 28),
              ),
              const SizedBox(height: 8),
              Text(
                suggestions.isEmpty
                    ? 'We couldn’t find “$term”. Check the spelling and try again.'
                    : 'We couldn’t find “$term”. Did you mean one of these?',
                textAlign: TextAlign.center,
                style: context.text.secondary,
              ),
            ],
          ),
        ),
        if (suggestions.isNotEmpty) ...[
          const SizedBox(height: 28),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final suggestion in suggestions)
                WordChip(suggestion, onTap: () => onSuggestion(suggestion), semanticLabel: 'Look up $suggestion'),
            ],
          ),
        ],
      ],
    );
  }
}

class _EntrySkeleton extends StatelessWidget {
  const _EntrySkeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Looking up the word',
      child: const Padding(
        padding: EdgeInsets.fromLTRB(24, 32, 24, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBox(width: 90, height: 12),
            SizedBox(height: 14),
            SkeletonBox(width: 240, height: 64, radius: 16),
            SizedBox(height: 28),
            Row(
              children: [
                SkeletonBox(width: 44, height: 44, radius: 22),
                SizedBox(width: 12),
                SkeletonBox(width: 120, height: 18),
              ],
            ),
            SizedBox(height: 40),
            SkeletonBox(height: 18),
            SizedBox(height: 10),
            SkeletonBox(width: 220, height: 18),
            SizedBox(height: 32),
            SkeletonBox(height: 140, radius: 20),
          ],
        ),
      ),
    );
  }
}
