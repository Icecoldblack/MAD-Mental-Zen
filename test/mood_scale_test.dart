import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/screens/mood_check_in_screen.dart';

void main() {
  Widget host(int? selected, ValueChanged<int> onSelected) => MaterialApp(
        home: Scaffold(body: MoodScale(selected: selected, onSelected: onSelected)),
      );

  testWidgets('shows all five moods with labels', (tester) async {
    await tester.pumpWidget(host(null, (_) {}));
    for (final label in ['Awful', 'Low', 'Okay', 'Good', 'Great']) {
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets('tapping a mood reports its score', (tester) async {
    int? picked;
    await tester.pumpWidget(host(null, (s) => picked = s));
    await tester.tap(find.byKey(const Key('mood-4')));
    expect(picked, 4);
  });

  testWidgets('each mood has a screen reader label', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(host(2, (_) {}));
    expect(find.bySemanticsLabel('Mood 2 of 5, Low'), findsOneWidget);
    expect(find.bySemanticsLabel('Mood 5 of 5, Great'), findsOneWidget);
    handle.dispose();
  });
}
