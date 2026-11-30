import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/ai/prompt_bank.dart';
import 'package:mental_zen/ai/prompt_engine.dart';
import 'package:mental_zen/models/mood.dart';

/// Featured AI Logic evaluation (#14).
/// Runs the engine and the fixed prompt baseline on 20 hand labeled mood
/// histories and reports relevance@1: the share of cases where the chosen
/// prompt category matches the expected one.
void main() {
  final evalDate = DateTime(2026, 12, 1, 12);
  final data = jsonDecode(File('test/fixtures/ai_eval_cases.json').readAsStringSync())
      as Map<String, dynamic>;
  final cases = (data['cases'] as List).cast<Map<String, dynamic>>();

  List<Mood> history(Map<String, dynamic> c) => [
        for (final h in (c['history'] as List).cast<Map<String, dynamic>>())
          Mood(
            date: DateTime(evalDate.year, evalDate.month, evalDate.day - (h['daysAgo'] as int)),
            score: h['score'] as int,
            tags: List<String>.from(h['tags'] as List),
          ),
      ];

  test('engine beats the fixed prompt baseline on relevance@1', () {
    var engineHits = 0;
    var baselineHits = 0;
    final misses = <String>[];
    for (final c in cases) {
      final expected = c['expected'] as String;
      final s = PromptEngine.suggest(history(c), evalDate);
      if (s.category.name == expected) {
        engineHits++;
      } else {
        misses.add('${c['id']}: picked ${s.category.name}, expected $expected');
      }
      // The baseline always shows the same general prompt.
      if (expected == PromptCategory.general.name) baselineHits++;
    }
    final n = cases.length;
    // ignore: avoid_print
    print('AI eval on $n cases: engine relevance@1 = ${(engineHits / n * 100).round()}% '
        '($engineHits/$n), baseline = ${(baselineHits / n * 100).round()}% ($baselineHits/$n)');
    for (final m in misses) {
      // ignore: avoid_print
      print('  miss -> $m');
    }

    expect(n, 20);
    expect(engineHits, greaterThan(baselineHits));
    expect(engineHits / n, greaterThanOrEqualTo(0.8));
  });

  test('known failure case is reported, not hidden', () {
    final lonely = cases.firstWhere((c) => c['id'] == 'lonely_untagged');
    final s = PromptEngine.suggest(history(lonely), evalDate);
    // Without tags the engine cannot tell low mood is social, so it falls back
    // to gratitude. Documented in the README as the main limitation.
    expect(s.category, PromptCategory.gratitude);
  });
}
