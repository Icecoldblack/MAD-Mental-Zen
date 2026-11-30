import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/models/mood.dart';
import 'package:mental_zen/models/trends.dart';
import 'package:mental_zen/screens/trends_screen.dart';

Mood _m(int day, int score, [List<String> tags = const []]) =>
    Mood(date: DateTime(2026, 11, day), score: score, tags: tags);

void main() {
  final today = DateTime(2026, 11, 30, 9);

  group('MoodTrends.build', () {
    test('series is oldest first with null gaps for missed days', () {
      final t = MoodTrends.build([_m(30, 4), _m(28, 2)], today, days: 3);
      expect(t.series, [2, null, 4]);
      expect(t.loggedCount, 2);
    });

    test('needs at least 5 check ins before showing trends', () {
      final four = MoodTrends.build([for (var d = 27; d <= 30; d++) _m(d, 3)], today);
      final five = MoodTrends.build([for (var d = 26; d <= 30; d++) _m(d, 3)], today);
      expect(four.hasEnoughData, isFalse);
      expect(five.hasEnoughData, isTrue);
    });

    test('average ignores missed days', () {
      final t = MoodTrends.build([_m(30, 5), _m(29, 3)], today);
      expect(t.average, 4.0);
    });

    test('low days by tag counts only scores of 1 or 2, most common first', () {
      final t = MoodTrends.build([
        _m(30, 1, ['School', 'Sleep']),
        _m(29, 2, ['School']),
        _m(28, 5, ['School']),
      ], today);
      expect(t.lowDaysByTag.first.key, 'School');
      expect(t.lowDaysByTag.first.value, 2);
      expect(t.lowDaysByTag.last.key, 'Sleep');
    });

    test('moods outside the range are left out', () {
      final t = MoodTrends.build([_m(1, 1)], today, days: 7);
      expect(t.loggedCount, 0);
      expect(t.average, isNull);
    });
  });

  group('TrendsView', () {
    Widget host(MoodTrends t) => MaterialApp(
          home: Scaffold(body: TrendsView(trends: t, days: 7, onDaysChanged: (_) {})),
        );

    testWidgets('shows not enough data message and disclaimer', (tester) async {
      await tester.pumpWidget(host(MoodTrends.build([_m(30, 3)], today)));
      expect(find.byKey(const Key('not-enough-data')), findsOneWidget);
      expect(find.byKey(const Key('mood-chart')), findsNothing);
      expect(find.textContaining('Not a diagnosis'), findsOneWidget);
    });

    testWidgets('shows chart and average with enough data', (tester) async {
      final t = MoodTrends.build([for (var d = 24; d <= 30; d++) _m(d, 4)], today);
      await tester.pumpWidget(host(t));
      expect(find.byKey(const Key('mood-chart')), findsOneWidget);
      expect(find.textContaining('Average mood: 4.0'), findsOneWidget);
    });
  });
}
