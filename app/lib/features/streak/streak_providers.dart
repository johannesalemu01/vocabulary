import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import 'data/streak_repository.dart';

final streakRepositoryProvider = Provider<StreakRepository>(
  (ref) => StreakRepository(ref.watch(localStoreProvider)),
);

final streakProvider = NotifierProvider<StreakNotifier, StreakStats>(StreakNotifier.new);

class StreakNotifier extends Notifier<StreakStats> {
  @override
  StreakStats build() => ref.watch(streakRepositoryProvider).stats();

  Future<void> markActive() async {
    final repository = ref.read(streakRepositoryProvider);
    await repository.markActive();
    state = repository.stats();
  }
}
