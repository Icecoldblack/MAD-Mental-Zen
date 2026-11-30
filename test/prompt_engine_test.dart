import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/ai/prompt_bank.dart';
import 'package:mental_zen/ai/prompt_engine.dart';
import 'package:mental_zen/models/mood.dart';

void main() {
  final today = DateTime(2026, 12, 1, 9);
  Mood m(int daysAgo, int score, [List<String> tags = const []]) =>
      Mood(date: DateTime(2026, 12, 1 - daysAgo), score: score, tags: tags);

  test('fewer than 5 check ins falls back to the baseline prompt', () {
    final s = PromptEngine.suggest([m(0, 2), m(1, 3)], today);
    expect(s.kind, SuggestionKind.baseline);
    expect(s.prompt, baselinePrompt);
    expect(s.reason, contains('Not enough data'));
  });

  test('three very low days in a row shows support instead of a prompt', () {
    final s = PromptEngine.suggest([m(0, 1), m(1, 1), m(2, 1), m(3, 3), m(4, 3)], today);
    expect(s.kind, SuggestionKind.crisis);
    expect(s.prompt, isEmpty);
  });

  test('crisis guard wins even with fewer than 5 check ins', () {
    final s = PromptEngine.suggest([m(0, 1), m(1, 1), m(2, 1)], today);
    expect(s.kind, SuggestionKind.crisis);
  });

  test('low days tagged Sleep pick a sleep prompt with a reason', () {
    final s = PromptEngine.suggest(
      [m(0, 2, ['Sleep']), m(1, 3), m(2, 2, ['Sleep']), m(3, 3), m(4, 3)],
      today,
    );
    expect(s.kind, SuggestionKind.ai);
    expect(s.category, PromptCategory.sleep);
    expect(s.reason, 'Your mood dipped on 2 days tagged Sleep.');
    expect(promptBank[PromptCategory.sleep], contains(s.prompt));
  });

  test('moods older than 14 days are ignored', () {
    final old = [for (var d = 20; d < 30; d++) m(d, 1, ['Sleep'])];
    final s = PromptEngine.suggest(old, today);
    expect(s.kind, SuggestionKind.baseline);
  });

  test('same inputs give the same prompt (reproducible)', () {
    final moods = [for (var d = 0; d < 7; d++) m(d, 4)];
    expect(PromptEngine.suggest(moods, today).prompt, PromptEngine.suggest(moods, today).prompt);
  });

  test('every category has prompts and the bank is not empty', () {
    for (final c in PromptCategory.values) {
      expect(promptBank[c], isNotEmpty, reason: c.name);
    }
  });
}
