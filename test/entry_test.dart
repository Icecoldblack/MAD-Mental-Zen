import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/models/entry.dart';
import 'package:mental_zen/screens/journal_screen.dart';

void main() {
  group('JournalEntry', () {
    test('displayTitle falls back to first line of body, then Untitled', () {
      expect(JournalEntry(id: 'a', title: ' Lab day ').displayTitle, 'Lab day');
      expect(JournalEntry(id: 'b', body: 'First line\nsecond').displayTitle, 'First line');
      expect(JournalEntry(id: 'c').displayTitle, 'Untitled');
    });

    test('long first line is shortened', () {
      final e = JournalEntry(id: 'd', body: 'x' * 60);
      expect(e.displayTitle.length, 43);
    });

    test('search matches title or body, ignoring case', () {
      final e = JournalEntry(id: 'e', title: 'Exam week', body: 'Felt calm after the GYM');
      expect(e.matches('exam'), isTrue);
      expect(e.matches('gym'), isTrue);
      expect(e.matches('pizza'), isFalse);
      expect(e.matches('  '), isTrue);
    });

    test('isEmpty ignores whitespace', () {
      expect(JournalEntry(id: 'f', title: '  ', body: '\n').isEmpty, isTrue);
      expect(JournalEntry(id: 'g', body: 'hi').isEmpty, isFalse);
    });

    test('copyWith keeps the photo unless it is cleared', () {
      final e = JournalEntry(id: 'p', title: 'T', imageUrl: 'https://x/p.jpg');
      expect(e.copyWith(body: 'new').imageUrl, 'https://x/p.jpg');
      expect(e.copyWith(clearImage: true).imageUrl, isNull);
    });

    test('round trips through a Firestore map', () {
      final e = JournalEntry(id: 'h', title: 'T', body: 'B', moodScore: 4);
      final back = JournalEntry.fromMap('h', e.toMap());
      expect(back.title, 'T');
      expect(back.body, 'B');
      expect(back.moodScore, 4);
    });
  });

  group('JournalList', () {
    Widget host(List<JournalEntry> entries, {bool searching = false}) => MaterialApp(
          home: Scaffold(body: JournalList(entries: entries, searching: searching)),
        );

    testWidgets('shows empty state when there are no entries', (tester) async {
      await tester.pumpWidget(host([]));
      expect(find.text('No entries yet. Tap New entry on Home to write one.'), findsOneWidget);
    });

    testWidgets('shows no results message while searching', (tester) async {
      await tester.pumpWidget(host([], searching: true));
      expect(find.text('No entries match your search.'), findsOneWidget);
    });

    testWidgets('lists entries with title and mood', (tester) async {
      await tester.pumpWidget(host([
        JournalEntry(id: '1', title: 'Finally finished the lab', moodScore: 4),
        JournalEntry(id: '2', title: 'Long day at work', moodScore: 2),
      ]));
      expect(find.text('Finally finished the lab'), findsOneWidget);
      expect(find.text('Long day at work'), findsOneWidget);
      expect(find.textContaining('Mood 4'), findsOneWidget);
    });
  });
}
