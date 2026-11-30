import 'mood.dart';

/// Pure trend math for the Trends screen (#10). No Flutter or Firebase here,
/// so it is easy to unit test.
class MoodTrends {
  MoodTrends._(this.days, this.series, this.lowDaysByTag, this.loggedCount);

  /// Minimum check ins before we show any trend. Fewer would be misleading.
  static const minLogs = 5;

  /// A score of 1 or 2 counts as a low day.
  static const lowThreshold = 2;

  final int days;

  /// One value per day, oldest first. null means no check in that day (a gap).
  final List<int?> series;

  /// How many low days had each tag, most common first.
  final List<MapEntry<String, int>> lowDaysByTag;

  final int loggedCount;

  bool get hasEnoughData => loggedCount >= minLogs;

  double? get average {
    final vals = series.whereType<int>().toList();
    if (vals.isEmpty) return null;
    return vals.reduce((a, b) => a + b) / vals.length;
  }

  factory MoodTrends.build(List<Mood> moods, DateTime today, {int days = 7}) {
    final byKey = {for (final m in moods) m.id: m};
    final start = DateTime(today.year, today.month, today.day).subtract(Duration(days: days - 1));
    final series = <int?>[];
    final tagCounts = <String, int>{};
    var logged = 0;
    for (var i = 0; i < days; i++) {
      final d = DateTime(start.year, start.month, start.day + i);
      final m = byKey[Mood.dateKey(d)];
      series.add(m?.score);
      if (m == null) continue;
      logged++;
      if (m.score <= lowThreshold) {
        for (final t in m.tags) {
          tagCounts[t] = (tagCounts[t] ?? 0) + 1;
        }
      }
    }
    final tags = tagCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return MoodTrends._(days, series, tags, logged);
  }
}
