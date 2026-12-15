import 'package:flutter_test/flutter_test.dart';
import 'package:worddaily/features/streak/data/streak_repository.dart';

void main() {
  final today = DateTime(2026, 12, 15);
  DateTime daysAgo(int n) => today.subtract(Duration(days: n));

  test('no activity means no streak', () {
    final stats = computeStreak(const [], today: today);
    expect(stats.current, 0);
    expect(stats.best, 0);
    expect(stats.activeToday, isFalse);
  });

  test('counts consecutive days ending today', () {
    final stats = computeStreak([daysAgo(2), daysAgo(1), today], today: today);
    expect(stats.current, 3);
    expect(stats.best, 3);
    expect(stats.activeToday, isTrue);
  });

  test('a streak survives until the end of the next day', () {
    final stats = computeStreak([daysAgo(2), daysAgo(1)], today: today);
    expect(stats.current, 2);
    expect(stats.activeToday, isFalse);
  });

  test('a missed day resets the current streak but keeps the best', () {
    final stats = computeStreak(
      [daysAgo(10), daysAgo(9), daysAgo(8), daysAgo(7), daysAgo(3), daysAgo(2)],
      today: today,
    );
    expect(stats.current, 0);
    expect(stats.best, 4);
  });

  test('duplicate entries and times of day are ignored', () {
    final stats = computeStreak(
      [today.add(const Duration(hours: 9)), today.add(const Duration(hours: 20)), daysAgo(1)],
      today: today,
    );
    expect(stats.current, 2);
  });

  test('daylight-saving changes do not break a streak', () {
    final march = DateTime(2026, 3, 30);
    final stats = computeStreak([DateTime(2026, 3, 28), DateTime(2026, 3, 29), march], today: march);
    expect(stats.current, 3);
  });
}
