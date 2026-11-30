import '../models/mood.dart';
import 'mood_repository.dart';

/// Debug only: fills the last [days] days with realistic sample moods so the
/// Trends chart can be demoed (#10). Never shown in release builds.
/// Leaves out two days on purpose so the chart shows gaps.
Future<int> addSampleMoods(MoodRepository repo, String uid, {int days = 14}) async {
  const scores = <int>[4, 3, 2, 3, 4, 5, 2, 1, 3, 4, 4, 2, 3, 5];
  const tags = <List<String>>[
    ['Social'], ['School'], ['School', 'Sleep'], ['Work'], [], ['Social'], ['School'],
    ['Sleep', 'School'], ['Work'], ['Social'], [], ['School'], ['Sleep'], ['Social'],
  ];
  final today = DateTime.now();
  var added = 0;
  for (var i = 1; i <= days; i++) {
    if (i == 4 || i == 9) continue; // gaps
    final day = DateTime(today.year, today.month, today.day - i);
    final n = (i - 1) % scores.length;
    await repo.save(
      uid,
      Mood(date: day, score: scores[n], tags: tags[n], note: 'Sample data'),
    );
    added++;
  }
  return added;
}
