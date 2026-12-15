import 'package:flutter/foundation.dart';

import '../../../core/storage/local_store.dart';
import '../../../core/utils/dates.dart';

@immutable
class StreakStats {
  const StreakStats({required this.current, required this.best, required this.activeToday});

  static const empty = StreakStats(current: 0, best: 0, activeToday: false);

  final int current;
  final int best;
  final bool activeToday;
}

/// A day counts when the user opened that day's word or finished a quiz. Stored locally only.
class StreakRepository {
  StreakRepository(this._store, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final LocalStore _store;
  final DateTime Function() _clock;

  Future<void> markActive() async {
    final key = isoDate(_clock());
    if (_store.activity.get(key) != true) await _store.activity.put(key, true);
  }

  StreakStats stats() => computeStreak(
        _store.activity.keys.cast<String>().map(parseIsoDate),
        today: dateOnly(_clock()),
      );
}

/// A streak survives until the end of the day after the last active day, so missing "today" so
/// far doesn't reset it to zero.
StreakStats computeStreak(Iterable<DateTime> activeDays, {required DateTime today}) {
  final days = activeDays.map(dateOnly).toSet().toList()..sort();
  if (days.isEmpty) return StreakStats.empty;

  var best = 1;
  var run = 1;
  for (var i = 1; i < days.length; i++) {
    run = _daysBetween(days[i - 1], days[i]) == 1 ? run + 1 : 1;
    if (run > best) best = run;
  }

  final last = days.last;
  final gap = _daysBetween(last, today);
  final current = gap <= 1 ? run : 0;
  return StreakStats(current: current, best: best, activeToday: gap == 0);
}

// Calendar-day difference that ignores daylight-saving shifts.
int _daysBetween(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
