// Pure Dart: everything about the Daily Challenge that doesn't need Flutter.

import 'constants.dart';
import 'level_spec.dart';

/// A calendar day as an integer, e.g. 2026-11-25 -> 20261125.
int dateKeyOf(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

DateTime dateFromKey(int key) =>
    DateTime(key ~/ 10000, (key ~/ 100) % 100, key % 100);

/// The day before [key]. (Built from y/m/d, so daylight-saving changes can't
/// skip or repeat a day.)
int previousDateKey(int key) {
  final d = dateFromKey(key);
  return dateKeyOf(DateTime(d.year, d.month, d.day - 1));
}

/// Days since 2024-01-01 (UTC, so time zones don't matter). Used for seeding.
int dayNumber(int key) {
  final d = dateFromKey(key);
  return DateTime.utc(
    d.year,
    d.month,
    d.day,
  ).difference(DateTime.utc(2024, 1, 1)).inDays;
}

/// Seed for a given day. Kept in a small range on purpose (see the generator).
int dailySeedKey(int key) => 100000 + dayNumber(key);

/// Difficulty follows the week: easy on Monday, hardest at the weekend, which
/// also gets taller bottles.
LevelSpec dailySpec(int key) {
  final weekday = dateFromKey(key).weekday; // 1 = Monday ... 7 = Sunday
  const colorsByWeekday = [5, 6, 7, 7, 8, 8, 9];
  return LevelSpec(
    level: 0,
    colors: colorsByWeekday[weekday - 1],
    empties: 2,
    capacity: weekday >= 6 ? 5 : kDefaultCapacity,
    mix: 1.0,
  );
}

/// Coins for finishing a day's challenge: more for a longer streak (up to a
/// week), plus a bonus for three stars.
int dailyCoins({required int streak, required int stars}) {
  final s = streak < 1 ? 1 : streak;
  final bonus = (s - 1) > 6 ? 6 : (s - 1);
  return 30 + 10 * bonus + (stars >= 3 ? 10 : 0);
}
