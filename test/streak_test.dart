import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/data/providers.dart';
import 'package:mental_zen/models/mood.dart';

Mood _m(int y, int mo, int d) => Mood(date: DateTime(y, mo, d), score: 3);

void main() {
  final today = DateTime(2026, 11, 30, 10);

  test('no moods means no streak', () {
    expect(currentStreak([], today), 0);
  });

  test('counts consecutive days ending today', () {
    final moods = [_m(2026, 11, 30), _m(2026, 11, 29), _m(2026, 11, 28)];
    expect(currentStreak(moods, today), 3);
  });

  test('today not logged yet still keeps yesterday streak', () {
    final moods = [_m(2026, 11, 29), _m(2026, 11, 28)];
    expect(currentStreak(moods, today), 2);
  });

  test('a missed day breaks the streak', () {
    final moods = [_m(2026, 11, 30), _m(2026, 11, 28), _m(2026, 11, 27)];
    expect(currentStreak(moods, today), 1);
  });

  test('works across a month boundary', () {
    final moods = [_m(2026, 12, 1), _m(2026, 11, 30)];
    expect(currentStreak(moods, DateTime(2026, 12, 1)), 2);
  });
}
