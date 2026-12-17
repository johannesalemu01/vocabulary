import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/basics.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/search_field.dart';
import '../../../core/widgets/states.dart';
import '../data/dictionary_repository.dart';
import '../dictionary_providers.dart';

/// Dictionary tab: look up any word, with recent searches underneath.
class DictionaryScreen extends ConsumerStatefulWidget {
  const DictionaryScreen({super.key});

  @override
  ConsumerState<DictionaryScreen> createState() => _DictionaryScreenState();
}

class _DictionaryScreenState extends ConsumerState<DictionaryScreen> {
  final _search = TextEditingController();
  final _focus = FocusNode();
  String? _error;

  @override
  void dispose() {
    _search.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _submit(String raw) {
    if (raw.trim().isEmpty) return;
    if (!DictionaryRepository.isValid(raw)) {
      setState(() => _error = 'Use letters only: a single word or a short phrase.');
      return;
    }
    setState(() => _error = null);
    _search.clear();
    _focus.unfocus();
    context.push(dictionaryEntryPath(raw));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final recent = ref.watch(recentSearchesProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: GestureDetector(
          onTap: _focus.unfocus,
          behavior: HitTestBehavior.translucent,
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(24, 24, 24, 0),
                sliver: SliverToBoxAdapter(
                  child: FadeRise(
                    child: ScreenHeader(title: 'Dictionary', subtitle: 'Look up any English word'),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                sliver: SliverToBoxAdapter(
                  child: SearchField(
                    controller: _search,
                    focusNode: _focus,
                    hintText: 'Type a word',
                    onSubmitted: _submit,
                    onChanged: (_) {
                      if (_error != null) setState(() => _error = null);
                    },
                  ),
                ),
              ),
              if (_error != null)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(40, 10, 24, 0),
                  sliver: SliverToBoxAdapter(
                    child: Semantics(
                      liveRegion: true,
                      child: Text(_error!, style: context.text.caption.copyWith(color: c.error)),
                    ),
                  ),
                ),
              if (recent.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: MessageState(
                    icon: LucideIcons.bookA,
                    title: 'Look up any word',
                    message:
                        'Definitions, pronunciation, examples and synonyms. Words you look up stay available offline.',
                  ),
                )
              else ...[
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 32, 12, 4),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      children: [
                        const Expanded(child: MicroLabel('Recent searches')),
                        TextButton(
                          onPressed: () => ref.read(recentSearchesProvider.notifier).clear(),
                          child: const Text('Clear'),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverList.builder(
                  itemCount: recent.length,
                  itemBuilder: (context, index) => _RecentRow(term: recent[index]),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 32)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentRow extends ConsumerWidget {
  const _RecentRow({required this.term});

  final String term;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.text;
    final definition = ref.watch(dictionaryRepositoryProvider).cached(term)?.definitions.firstOrNull?.text;

    return InkWell(
      onTap: () => context.push(dictionaryEntryPath(term)),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 12, 8, 12),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.hairline))),
        child: Row(
          children: [
            Icon(LucideIcons.history, size: 18, color: c.subtle),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(term, style: t.listWord),
                  if (definition != null)
                    Text(definition, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.secondary),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Remove $term from recent searches',
              icon: Icon(LucideIcons.x, size: 18, color: c.subtle),
              onPressed: () => ref.read(recentSearchesProvider.notifier).remove(term),
            ),
          ],
        ),
      ),
    );
  }
}
