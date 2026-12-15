import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/basics.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/states.dart';
import '../../favorites/favorites_providers.dart';
import '../../words/data/word.dart';
import '../archive_providers.dart';

class ArchiveScreen extends ConsumerStatefulWidget {
  const ArchiveScreen({super.key});

  @override
  ConsumerState<ArchiveScreen> createState() => _ArchiveScreenState();
}

class _ArchiveScreenState extends ConsumerState<ArchiveScreen> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _search.text = ref.read(archiveQueryProvider);
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.position.extentAfter < 400) ref.read(archiveProvider.notifier).loadMore();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      ref.read(archiveQueryProvider.notifier).set(value);
    });
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final archive = ref.watch(archiveProvider);
    final query = ref.watch(archiveQueryProvider);
    final total = archive.value?.total;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: context.colors.accent,
          onRefresh: () => ref.refresh(archiveProvider.future).then((_) {}, onError: (_) {}),
          child: CustomScrollView(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                sliver: SliverToBoxAdapter(
                  child: ScreenHeader(
                    title: 'Archive',
                    subtitle: total == null || query.isNotEmpty
                        ? ' '
                        : '$total ${total == 1 ? 'word' : 'words'} so far',
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                sliver: SliverToBoxAdapter(child: _SearchField(controller: _search, onChanged: _onQueryChanged)),
              ),
              if (query.isEmpty && (archive.value?.words.length ?? 0) >= 2)
                const SliverPadding(
                  padding: EdgeInsets.fromLTRB(24, 16, 24, 0),
                  sliver: SliverToBoxAdapter(child: _ReviewCard()),
                ),
              if (archive.value?.fromCache ?? false)
                const SliverPadding(
                  padding: EdgeInsets.fromLTRB(24, 12, 24, 0),
                  sliver: SliverToBoxAdapter(child: Align(alignment: Alignment.centerLeft, child: OfflineBanner())),
                ),
              ...switch (archive) {
                AsyncValue(:final value?) when value.words.isEmpty => [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: query.isEmpty
                          ? const MessageState(
                              icon: LucideIcons.library,
                              title: 'No words yet',
                              message: 'Each day’s word lands here, so you can look back any time.',
                            )
                          : MessageState(
                              icon: LucideIcons.search,
                              title: 'No matches',
                              message: 'Nothing in your archive matches “$query”.',
                            ),
                    ),
                  ],
                AsyncValue(:final value?) => _groupedSlivers(value),
                AsyncValue(:final error?) => [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: ErrorState(error: error, onRetry: () => ref.invalidate(archiveProvider)),
                    ),
                  ],
                _ => [
                    SliverList.separated(
                      itemCount: 6,
                      separatorBuilder: (_, _) => const SizedBox(height: 20),
                      itemBuilder: (_, _) => const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 24),
                        child: Row(
                          children: [
                            SkeletonBox(width: 44, height: 44),
                            SizedBox(width: 16),
                            Expanded(child: SkeletonBox(height: 44)),
                          ],
                        ),
                      ),
                    ),
                  ],
              },
              const SliverToBoxAdapter(child: SizedBox(height: 32)),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _groupedSlivers(ArchiveState state) {
    final groups = <String, List<Word>>{};
    for (final word in state.words) {
      groups.putIfAbsent(formatMonthYear(word.day), () => []).add(word);
    }
    return [
      for (final MapEntry(key: month, value: words) in groups.entries) ...[
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
          sliver: SliverToBoxAdapter(child: MicroLabel(month)),
        ),
        SliverList.builder(
          itemCount: words.length,
          itemBuilder: (context, index) => FadeRise(child: ArchiveRow(word: words[index])),
        ),
      ],
      if (state.loadingMore)
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2))),
          ),
        ),
      if (state.loadMoreFailed)
        SliverToBoxAdapter(
          child: Center(
            child: TextButton(
              onPressed: () => ref.read(archiveProvider.notifier).loadMore(),
              child: const Text('Couldn’t load more. Tap to retry'),
            ),
          ),
        ),
    ];
  }
}

/// Entry point to the weekly review quiz, which mixes the last 7 days of words.
class _ReviewCard extends StatelessWidget {
  const _ReviewCard();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Pressable(
      onTap: () => context.push('/quiz/review'),
      semanticLabel: 'Start the weekly review quiz',
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: c.accentTint, borderRadius: BorderRadius.circular(20)),
        child: Row(
          children: [
            Icon(LucideIcons.refreshCw, size: 22, color: c.accent),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Weekly review', style: t.body.copyWith(fontWeight: FontWeight.w600, height: 1.3)),
                  Text('A quick quiz mixing the last 7 days', style: t.caption.copyWith(color: c.muted)),
                ],
              ),
            ),
            Icon(LucideIcons.arrowRight, size: 20, color: c.accent),
          ],
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      height: 48,
      padding: const EdgeInsets.only(left: 16, right: 4),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(24)),
      child: Row(
        children: [
          Icon(LucideIcons.search, size: 20, color: c.subtle),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              style: context.text.secondary.copyWith(color: c.ink),
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: 'Search words or synonyms',
                hintStyle: context.text.secondary.copyWith(color: c.subtle),
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            IconButton(
              tooltip: 'Clear search',
              icon: Icon(LucideIcons.x, size: 18, color: c.subtle),
              onPressed: () {
                controller.clear();
                onChanged('');
              },
            ),
        ],
      ),
    );
  }
}

/// Date block, word, one-line definition and a saved marker.
class ArchiveRow extends ConsumerWidget {
  const ArchiveRow({super.key, required this.word});

  final Word word;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.text;
    final saved = ref.watch(isFavoriteProvider(word.id));
    final day = word.day;

    return InkWell(
      onTap: () => context.push('/word/${word.date}'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.hairline))),
        child: Row(
          children: [
            SizedBox(
              width: 48,
              child: Column(
                children: [
                  Text('${day.day}', style: t.listWord.copyWith(fontSize: 28, height: 1)),
                  const SizedBox(height: 2),
                  Text(formatWeekdayShort(day), style: t.micro.copyWith(letterSpacing: 0.5)),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(word.word, style: t.listWord),
                  if (word.shortDefinition.isNotEmpty)
                    Text(
                      word.shortDefinition,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.secondary,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            if (saved)
              Icon(Icons.bookmark_rounded, size: 20, color: c.accent, semanticLabel: 'Saved')
            else
              Icon(LucideIcons.chevronRight, size: 20, color: c.subtle),
          ],
        ),
      ),
    );
  }
}
