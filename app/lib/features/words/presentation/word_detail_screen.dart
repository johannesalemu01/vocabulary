import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_text.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/states.dart';
import '../../dictionary/dictionary_providers.dart';
import '../../quiz/presentation/quiz_button.dart';
import '../words_providers.dart';
import 'word_view.dart';

/// A past word opened from the archive or saved list.
class WordDetailScreen extends ConsumerWidget {
  const WordDetailScreen({super.key, required this.date});

  final String date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final word = ref.watch(wordByDateProvider(date));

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
                    onPressed: () => context.canPop() ? context.pop() : context.go('/archive'),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    formatLongDate(parseIsoDate(date)),
                    style: context.text.secondary.copyWith(fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            Expanded(
              child: switch (word) {
                AsyncValue(:final value?) => ListView(
                    padding: const EdgeInsets.fromLTRB(24, 32, 24, 40),
                    children: [
                      if (value.fromCache) ...[
                        const Align(alignment: Alignment.centerLeft, child: OfflineBanner()),
                        const SizedBox(height: 24),
                      ],
                      WordView(
                        word: value.value,
                        label: 'From the archive',
                        onWordTap: (word) => context.push(dictionaryEntryPath(word)),
                      ),
                      const SizedBox(height: 16),
                      QuizButton(word: value.value, label: 'Take the quiz'),
                      const SizedBox(height: 24),
                      WordAttribution(word: value.value),
                    ],
                  ),
                AsyncValue(:final error?) => ErrorState(
                    error: error,
                    onRetry: () => ref.invalidate(wordByDateProvider(date)),
                  ),
                _ => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonBox(width: 240, height: 64, radius: 16),
                        SizedBox(height: 28),
                        SkeletonBox(height: 18),
                        SizedBox(height: 10),
                        SkeletonBox(width: 200, height: 18),
                      ],
                    ),
                  ),
              },
            ),
          ],
        ),
      ),
    );
  }
}
