import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/basics.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/states.dart';
import '../../dictionary/dictionary_providers.dart';
import '../../quiz/presentation/quiz_button.dart';
import '../../streak/streak_providers.dart';
import '../words_providers.dart';
import 'word_view.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayWordProvider);
    final streak = ref.watch(streakProvider);

    Future<void> refresh() => ref.refresh(todayWordProvider.future).then((_) {}, onError: (_) {});

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: refresh,
          color: context.colors.accent,
          child: switch (today) {
            AsyncValue(:final value?) => _TodayContent(
                // The word's own date, so an older word is never presented as today's.
                header: _Header(streak: streak.current, date: value.value.day),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (value.fromCache) ...[
                      const Align(alignment: Alignment.centerLeft, child: OfflineBanner()),
                      const SizedBox(height: 24),
                    ] else if (value.value.date.compareTo(isoDate(DateTime.now().toUtc())) < 0) ...[
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: NoticePill(
                          icon: LucideIcons.clock,
                          text: "Today's word isn't ready yet · showing the latest",
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                    WordView(word: value.value, onWordTap: (word) => context.push(dictionaryEntryPath(word))),
                    const SizedBox(height: 16),
                    QuizButton(word: value.value),
                    const SizedBox(height: 24),
                    WordAttribution(word: value.value),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            AsyncValue(:final error?) => _TodayContent(
                header: _Header(streak: streak.current),
                fill: true,
                child: error is ApiException && error.kind == ApiErrorKind.notFound
                    ? MessageState(
                        icon: LucideIcons.sparkles,
                        title: 'Your first word is on its way',
                        message: 'A new word arrives every morning. Pull down to check again.',
                        actionLabel: 'Check again',
                        onAction: () => ref.invalidate(todayWordProvider),
                      )
                    : ErrorState(error: error, onRetry: () => ref.invalidate(todayWordProvider)),
              ),
            _ => _TodayContent(header: _Header(streak: streak.current), child: const _TodaySkeleton()),
          },
        ),
      ),
    );
  }
}

class _TodayContent extends StatelessWidget {
  const _TodayContent({required this.header, required this.child, this.fill = false});

  final Widget header;
  final Widget child;
  final bool fill;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
          sliver: SliverToBoxAdapter(child: header),
        ),
        if (fill)
          SliverFillRemaining(hasScrollBody: false, child: child)
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
            sliver: SliverToBoxAdapter(child: child),
          ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.streak, this.date});

  final int streak;

  /// The shown word's date; today while it's loading.
  final DateTime? date;

  @override
  Widget build(BuildContext context) {
    return FadeRise(
      child: Row(
        children: [
          Expanded(
            child: Text(
              formatLongDate(date ?? DateTime.now()),
              style: context.text.secondary.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
          StreakPill(days: streak),
        ],
      ),
    );
  }
}

class _TodaySkeleton extends StatelessWidget {
  const _TodaySkeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: "Loading today's word",
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBox(width: 110, height: 12),
          SizedBox(height: 14),
          SkeletonBox(width: 260, height: 64, radius: 16),
          SizedBox(height: 28),
          Row(
            children: [
              SkeletonBox(width: 44, height: 44, radius: 22),
              SizedBox(width: 12),
              SkeletonBox(width: 120, height: 18),
            ],
          ),
          SizedBox(height: 40),
          SkeletonBox(width: 90, height: 12),
          SizedBox(height: 16),
          SkeletonBox(height: 18),
          SizedBox(height: 10),
          SkeletonBox(width: 220, height: 18),
          SizedBox(height: 32),
          SkeletonBox(height: 140, radius: 20),
        ],
      ),
    );
  }
}
