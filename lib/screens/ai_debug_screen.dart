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
    String fmt(double? v) => v == null ? 'n/a' : v.toStringAsFixed(2);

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
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                'Inputs used: ${f.logged} check ins in 14 days\n'
                'Last 7 days avg: ${fmt(f.recentAvg)}   Prior 7 avg: ${fmt(f.priorAvg)}\n'
                'Trend: ${fmt(f.trend)}   Volatility: ${fmt(f.volatility)}\n'
                'Low day tags: ${f.lowTagCounts.isEmpty ? 'none' : f.lowTagCounts}\n'
                'Result: ${s.kind.name} / ${s.category.name}',
                key: const Key('debug-features'),
              ),
            ),
          ),
          PromptCard(suggestion: s, rating: null, onRate: (_) {}),
          const SizedBox(height: 12),
          Text('Days (0 = no check in)', style: Theme.of(context).textTheme.titleSmall),
          for (var i = 0; i < 14; i++)
            Row(
              children: [
                SizedBox(width: 64, child: Text(i == 0 ? 'Today' : '$i d ago')),
                Expanded(
                  child: Slider(
                    value: _scores[i].toDouble(),
                    max: 5,
                    divisions: 5,
                    label: _scores[i] == 0 ? 'none' : '${_scores[i]}',
                    onChanged: (v) => setState(() => _scores[i] = v.round()),
                  ),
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
