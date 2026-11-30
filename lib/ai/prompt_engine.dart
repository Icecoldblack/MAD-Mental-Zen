import 'dart:math';

import '../models/mood.dart';
import 'prompt_bank.dart';

/// What kind of suggestion came back.
enum SuggestionKind {
  /// Chosen by the scorer from mood patterns.
  ai,

  /// Not enough data, so the fixed baseline prompt is shown.
  baseline,

  /// Several very low days in a row: show support resources, no prompt.
  crisis,
}

class PromptSuggestion {
  const PromptSuggestion({
    required this.kind,
    required this.category,
    required this.prompt,
    required this.reason,
  });

  final SuggestionKind kind;
  final PromptCategory category;
  final String prompt;

  /// Plain language "why you are seeing this".
  final String reason;
}

/// The pattern features the engine looks at. Built only from mood scores,
/// tags and dates. Journal text is never an input.
class MoodFeatures {
  const MoodFeatures({
    required this.logged,
    required this.recentAvg,
    required this.priorAvg,
    required this.volatility,
    required this.lowTagCounts,
    required this.recentLows,
  });

  /// Check ins in the 14 day window.
  final int logged;

  /// Average of the last 7 days (null if none logged).
  final double? recentAvg;

  /// Average of days 8 to 14 (null if none logged).
  final double? priorAvg;

  /// Standard deviation of scores in the window.
  final double volatility;

  /// Tag counts on low days (score 1 or 2).
  final Map<String, int> lowTagCounts;

  /// Scores of the most recent check ins, newest first (up to 3).
  final List<int> recentLows;

  double? get trend => (recentAvg != null && priorAvg != null) ? recentAvg! - priorAvg! : null;

  static MoodFeatures from(List<Mood> moods, DateTime today, {int window = 14}) {
    final start = DateTime(today.year, today.month, today.day).subtract(Duration(days: window - 1));
    final inWindow = moods.where((m) {
      final d = DateTime(m.date.year, m.date.month, m.date.day);
      return !d.isBefore(start) && !d.isAfter(DateTime(today.year, today.month, today.day));
    }).toList()
      ..sort((a, b) => b.id.compareTo(a.id)); // newest first

    final cut = DateTime(today.year, today.month, today.day).subtract(const Duration(days: 6));
    final recent = inWindow.where((m) => !m.date.isBefore(cut)).map((m) => m.score).toList();
    final prior = inWindow.where((m) => m.date.isBefore(cut)).map((m) => m.score).toList();
    final all = inWindow.map((m) => m.score).toList();

    double? avg(List<int> xs) => xs.isEmpty ? null : xs.reduce((a, b) => a + b) / xs.length;
    final mean = avg(all) ?? 0;
    final variance =
        all.isEmpty ? 0.0 : all.map((s) => pow(s - mean, 2)).reduce((a, b) => a + b) / all.length;

    final tags = <String, int>{};
    for (final m in inWindow.where((m) => m.score <= 2)) {
      for (final t in m.tags) {
        tags[t] = (tags[t] ?? 0) + 1;
      }
    }

    return MoodFeatures(
      logged: inWindow.length,
      recentAvg: avg(recent),
      priorAvg: avg(prior),
      volatility: sqrt(variance),
      lowTagCounts: tags,
      recentLows: inWindow.take(3).map((m) => m.score).toList(),
    );
  }
}

/// Featured AI Logic (#13): a bounded, explainable rule based scorer that
/// picks a reflective prompt category from mood patterns.
///
/// Rules, checked in order:
///  1. Crisis guard: the 3 most recent check ins are all 1 -> no prompt,
///     show support resources.
///  2. Fewer than [minLogs] check ins -> baseline prompt.
///  3. A tag on 2+ low days -> Sleep tag: sleep, School/Work: stress,
///     Social: social.
///  4. Mood dropped by 0.75+ (last 7 days vs the 7 before) -> stress.
///  5. Mood rose by 0.75+, or recent average 4+ -> wins.
///  6. Volatility (std dev) 1.3+ -> stress.
///  7. Otherwise -> gratitude.
class PromptEngine {
  static const minLogs = 5;
  static const tagThreshold = 2;
  static const trendThreshold = 0.75;
  static const volatilityThreshold = 1.3;

  static PromptSuggestion suggest(List<Mood> moods, DateTime today) =>
      fromFeatures(MoodFeatures.from(moods, today), today);

  static PromptSuggestion fromFeatures(MoodFeatures f, DateTime today) {
    if (f.recentLows.length == 3 && f.recentLows.every((s) => s == 1)) {
      return const PromptSuggestion(
        kind: SuggestionKind.crisis,
        category: PromptCategory.general,
        prompt: '',
        reason: 'Your last few check ins were very low. You do not have to handle this alone.',
      );
    }
    if (f.logged < minLogs) {
      return PromptSuggestion(
        kind: SuggestionKind.baseline,
        category: PromptCategory.general,
        prompt: baselinePrompt,
        reason: 'Not enough data yet (${f.logged} of $minLogs check ins), so this is the daily prompt.',
      );
    }

    final (category, reason) = _choose(f);
    final options = promptBank[category]!;
    final dayOfYear = today.difference(DateTime(today.year)).inDays;
    return PromptSuggestion(
      kind: SuggestionKind.ai,
      category: category,
      prompt: options[dayOfYear % options.length],
      reason: reason,
    );
  }

  static (PromptCategory, String) _choose(MoodFeatures f) {
    final tags = f.lowTagCounts.entries.where((e) => e.value >= tagThreshold).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (tags.isNotEmpty) {
      final top = tags.first;
      final why = 'Your mood dipped on ${top.value} days tagged ${top.key}.';
      switch (top.key) {
        case 'Sleep':
          return (PromptCategory.sleep, why);
        case 'School':
        case 'Work':
          return (PromptCategory.stress, why);
        case 'Social':
          return (PromptCategory.social, why);
      }
    }
    final trend = f.trend;
    if (trend != null && trend <= -trendThreshold) {
      return (PromptCategory.stress, 'Your mood has been lower this week than last week.');
    }
    if ((trend != null && trend >= trendThreshold) || (f.recentAvg ?? 0) >= 4) {
      return (PromptCategory.wins, 'Your mood has been good or rising lately.');
    }
    if (f.volatility >= volatilityThreshold) {
      return (PromptCategory.stress, 'Your mood has been going up and down a lot.');
    }
    return (PromptCategory.gratitude, 'Your mood has been steady, so here is a gratitude prompt.');
  }
}
