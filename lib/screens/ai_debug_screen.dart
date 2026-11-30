import 'package:flutter/material.dart';

import '../ai/prompt_engine.dart';
import '../models/mood.dart';
import '../widgets/prompt_card.dart';

/// Debug only panel for the demo (#13): change 14 days of mood inputs and
/// watch the engine's features, choice and reason update live.
class AiDebugScreen extends StatefulWidget {
  const AiDebugScreen({super.key});

  @override
  State<AiDebugScreen> createState() => _AiDebugScreenState();
}

class _AiDebugScreenState extends State<AiDebugScreen> {
  static const _tags = ['Sleep', 'School', 'Work', 'Social'];

  /// Index = days ago. Score 0 means no check in that day.
  final _scores = List<int>.filled(14, 0);
  final _dayTags = List<Set<String>>.generate(14, (_) => <String>{});

  void _preset(String name) {
    setState(() {
      for (var i = 0; i < 14; i++) {
        _scores[i] = 0;
        _dayTags[i].clear();
      }
      switch (name) {
        case 'Sleep lows':
          const s = [2, 3, 2, 3, 3, 4, 3, 3];
          for (var i = 0; i < s.length; i++) {
            _scores[i] = s[i];
          }
          _dayTags[0].add('Sleep');
          _dayTags[2].add('Sleep');
        case 'Declining':
          const s = [2, 2, 3, 2, 2, 3, 2, 4, 4, 4, 4, 3, 4, 4];
          for (var i = 0; i < s.length; i++) {
            _scores[i] = s[i];
          }
        case 'Rising':
          const s = [4, 4, 4, 4, 3, 4, 3, 2, 2, 2, 2, 3, 2, 2];
          for (var i = 0; i < s.length; i++) {
            _scores[i] = s[i];
          }
        case 'Not enough data':
          _scores[0] = 3;
          _scores[1] = 4;
        case 'Crisis guard':
          const s = [1, 1, 1, 3, 3];
          for (var i = 0; i < s.length; i++) {
            _scores[i] = s[i];
          }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final moods = [
      for (var i = 0; i < 14; i++)
        if (_scores[i] > 0)
          Mood(
            date: DateTime(today.year, today.month, today.day - i),
            score: _scores[i],
            tags: _dayTags[i].toList(),
          ),
    ];
    final f = MoodFeatures.from(moods, today);
    final s = PromptEngine.fromFeatures(f, today);

    return Scaffold(
      appBar: AppBar(title: const Text('AI logic debug panel')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final p in ['Sleep lows', 'Declining', 'Rising', 'Not enough data', 'Crisis guard', 'Clear'])
                ActionChip(label: Text(p), onPressed: () => _preset(p)),
            ],
          ),
          const SizedBox(height: 12),
          _WhatItSees(features: f, suggestion: s),
          const SizedBox(height: 8),
          PromptCard(suggestion: s, rating: null, onRate: (_) {}),
          const SizedBox(height: 12),
          Text('Mood for each day', style: Theme.of(context).textTheme.titleSmall),
          Text('Slide to set a score from 1 to 5. All the way left means no check in. '
              'Tap the tag icon to add tags.',
              style: Theme.of(context).textTheme.bodySmall),
          for (var i = 0; i < 14; i++)
            Row(
              children: [
                SizedBox(width: 72, child: Text(i == 0 ? 'Today' : i == 1 ? 'Yesterday' : '$i days ago')),
                Expanded(
                  child: Slider(
                    value: _scores[i].toDouble(),
                    max: 5,
                    divisions: 5,
                    label: _scores[i] == 0 ? 'none' : '${_scores[i]}',
                    onChanged: (v) => setState(() => _scores[i] = v.round()),
                  ),
                ),
                SizedBox(
                  width: 44,
                  child: Text(_scores[i] == 0 ? 'none' : '${_scores[i]}',
                      textAlign: TextAlign.center),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Tags',
                  icon: Badge(
                    isLabelVisible: _dayTags[i].isNotEmpty,
                    label: Text('${_dayTags[i].length}'),
                    child: const Icon(Icons.label_outline),
                  ),
                  itemBuilder: (_) => [
                    for (final t in _tags)
                      CheckedPopupMenuItem(value: t, checked: _dayTags[i].contains(t), child: Text(t)),
                  ],
                  onSelected: (t) => setState(
                    () => _dayTags[i].contains(t) ? _dayTags[i].remove(t) : _dayTags[i].add(t),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Plain language summary of what the engine looked at and what it decided.
class _WhatItSees extends StatelessWidget {
  const _WhatItSees({required this.features, required this.suggestion});
  final MoodFeatures features;
  final PromptSuggestion suggestion;

  String get _trend {
    final t = features.trend;
    if (t == null) return 'Need check ins in both weeks to compare';
    if (t <= -PromptEngine.trendThreshold) return 'Lower this week (down ${(-t).toStringAsFixed(1)})';
    if (t >= PromptEngine.trendThreshold) return 'Higher this week (up ${t.toStringAsFixed(1)})';
    return 'About the same';
  }

  String get _swings {
    final v = features.volatility;
    if (features.logged < 2) return 'Not enough check ins';
    if (v >= PromptEngine.volatilityThreshold) return 'A lot of ups and downs';
    if (v >= 0.7) return 'Some ups and downs';
    return 'Steady';
  }

  String get _tags {
    if (features.lowTagCounts.isEmpty) return 'None';
    final list = features.lowTagCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return list.map((e) => '${e.key} (${e.value} day${e.value == 1 ? '' : 's'})').join(', ');
  }

  String get _decision => switch (suggestion.kind) {
        SuggestionKind.crisis => 'Show support resources instead of a prompt',
        SuggestionKind.baseline => 'Not enough data, so use the daily prompt',
        SuggestionKind.ai => 'Pick a ${suggestion.category.name} prompt',
      };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget row(IconData icon, String label, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20),
              const SizedBox(width: 10),
              SizedBox(width: 120, child: Text(label, style: text.labelLarge)),
              Expanded(child: Text(value)),
            ],
          ),
        );

    return Card(
      key: const Key('debug-features'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('What the AI looks at', style: text.titleSmall),
            const SizedBox(height: 6),
            row(Icons.event_available, 'Check ins',
                '${features.logged} of the last 14 days (needs ${PromptEngine.minLogs})'),
            row(Icons.trending_flat, 'This week vs last', _trend),
            row(Icons.ssid_chart, 'Mood swings', _swings),
            row(Icons.label_outline, 'Tags on low days', _tags),
            const Divider(),
            row(Icons.lightbulb_outline, 'Decision', _decision),
          ],
        ),
      ),
    );
  }
}
