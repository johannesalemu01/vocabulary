import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/basics.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/states.dart';
import '../../words/data/word.dart';
import '../favorites_providers.dart';

class SavedScreen extends ConsumerWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = ref.watch(favoritesProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          children: [
            ScreenHeader(
              title: 'Saved',
              subtitle: words.isEmpty
                  ? 'Words you love, kept on this phone'
                  : '${words.length} ${words.length == 1 ? 'word' : 'words'} you love',
            ),
            const SizedBox(height: 32),
            for (final (index, word) in words.indexed) ...[
              FadeRise.staggered(index.clamp(0, 6), child: _SavedCard(word: word)),
              const SizedBox(height: 16),
            ],
            if (words.isEmpty)
              const MessageState(
                icon: LucideIcons.bookmark,
                title: 'Nothing saved yet',
                message: 'Tap the bookmark on any word to keep it here. Saved words work offline.',
              )
            else ...[
              const SizedBox(height: 16),
              const _Hint(),
            ],
          ],
        ),
      ),
    );
  }
}

class _SavedCard extends ConsumerWidget {
  const _SavedCard({required this.word});

  final Word word;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.text;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => context.push('/word/${word.date}'),
      child: Ink(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: c.surfaceRaised,
          border: Border.all(color: c.hairline),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MicroLabel(formatShortDate(word.day)),
            const SizedBox(height: 12),
            Text(word.word, style: t.displayLarge),
            const SizedBox(height: 6),
            Text.rich(
              TextSpan(
                children: [
                  if (word.partOfSpeech != null) TextSpan(text: '${word.partOfSpeech}  ', style: t.partOfSpeech),
                  TextSpan(text: word.shortDefinition),
                ],
              ),
              style: t.secondary,
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CircleIconButton(
                  icon: LucideIcons.volume2,
                  size: 40,
                  iconSize: 18,
                  semanticLabel: 'Play ${word.word}',
                  onPressed: () => ref.read(audioServiceProvider).play(url: word.audioUrl, text: word.word),
                ),
                CircleIconButton(
                  icon: Icons.bookmark_rounded,
                  style: CircleIconStyle.accent,
                  size: 40,
                  iconSize: 18,
                  semanticLabel: 'Remove ${word.word} from saved',
                  onPressed: () async {
                    await ref.read(favoritesProvider.notifier).toggle(word);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text('Removed “${word.word}”'),
                          action: SnackBarAction(
                            label: 'Undo',
                            textColor: c.accentTint,
                            onPressed: () => ref.read(favoritesProvider.notifier).toggle(word),
                          ),
                        ),
                      );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(20)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.bookmark, size: 20, color: c.subtle),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Tap the bookmark on any word to keep it here. Saved words work offline.',
              style: context.text.secondary.copyWith(color: c.subtle),
            ),
          ),
        ],
      ),
    );
  }
}
