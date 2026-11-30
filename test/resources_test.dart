import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/models/resource.dart';
import 'package:mental_zen/screens/resources_screen.dart';

void main() {
  group('filterResources', () {
    test('All keeps every resource with crisis ones first', () {
      final all = filterResources(wellnessResources, null);
      expect(all.length, wellnessResources.length);
      expect(all.first.isCrisis, isTrue);
    });

    test('category filter only keeps that category', () {
      final sleep = filterResources(wellnessResources, 'Sleep');
      expect(sleep, isNotEmpty);
      expect(sleep.every((r) => r.category == 'Sleep'), isTrue);
    });

    test('every resource lists a source and an https link', () {
      for (final r in wellnessResources) {
        expect(r.source, isNotEmpty);
        expect(r.url.startsWith('https://'), isTrue, reason: r.id);
      }
    });
  });

  group('ResourcesView', () {
    Widget host({String? category, bool savedOnly = false, Set<String> saved = const {},
            void Function(String, bool)? onToggle}) =>
        MaterialApp(
          home: Scaffold(
            body: ResourcesView(
              category: category,
              savedOnly: savedOnly,
              saved: saved,
              onCategory: (_) {},
              onSavedOnly: () {},
              onToggleSave: onToggle ?? (_, __) {},
            ),
          ),
        );

    testWidgets('988 crisis card shows on every filter', (tester) async {
      for (final c in [null, 'Sleep', 'Breathing']) {
        await tester.pumpWidget(host(category: c));
        expect(find.byKey(const Key('crisis-card')), findsOneWidget);
      }
      await tester.pumpWidget(host(savedOnly: true));
      expect(find.byKey(const Key('crisis-card')), findsOneWidget);
    });

    testWidgets('Saved filter shows empty message when nothing saved', (tester) async {
      await tester.pumpWidget(host(savedOnly: true));
      expect(find.textContaining('Nothing saved yet'), findsOneWidget);
    });

    testWidgets('Saved filter shows only saved resources', (tester) async {
      await tester.pumpWidget(host(savedOnly: true, saved: {'sleep-habits'}));
      expect(find.text('Wind down before bed'), findsOneWidget);
      expect(find.text('Handling exam stress'), findsNothing);
    });

    testWidgets('tapping the bookmark asks to save that resource', (tester) async {
      String? id;
      bool? save;
      await tester.pumpWidget(host(category: 'Sleep', onToggle: (i, s) {
        id = i;
        save = s;
      }));
      await tester.tap(find.byIcon(Icons.bookmark_border).first);
      expect(id, 'sleep-habits');
      expect(save, isTrue);
    });

    testWidgets('non clinical disclosure is visible', (tester) async {
      await tester.pumpWidget(host());
      // The screen has two scrollables (the chip row and the list), so drag
      // the list itself instead of letting the tester guess which to scroll.
      await tester.dragUntilVisible(
        find.textContaining('not a medical or crisis service'),
        find.byType(ListView),
        const Offset(0, -300),
      );
      expect(find.textContaining('not a medical or crisis service'), findsOneWidget);
    });
  });
}
