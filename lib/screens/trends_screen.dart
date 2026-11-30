import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/providers.dart';
import '../models/trends.dart';

/// Screen 7: Trends (#10). 7 or 30 day mood chart with gaps for missed days,
/// low days by tag, and a clear non diagnostic note.
class TrendsScreen extends ConsumerStatefulWidget {
  const TrendsScreen({super.key});

  @override
  ConsumerState<TrendsScreen> createState() => _TrendsScreenState();
}

class _TrendsScreenState extends ConsumerState<TrendsScreen> {
  int _days = 7;

  @override
  Widget build(BuildContext context) {
    final moods = ref.watch(recentMoodsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Trends')),
      body: moods.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, __) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Could not load your moods.\n\n$e', textAlign: TextAlign.center),
          ),
        ),
        data: (list) => TrendsView(
          trends: MoodTrends.build(list, DateTime.now(), days: _days),
          days: _days,
          onDaysChanged: (d) => setState(() => _days = d),
        ),
      ),
    );
  }
}

/// Everything below the app bar, separate so it can be tested without Firebase.
class TrendsView extends StatelessWidget {
  const TrendsView({super.key, required this.trends, required this.days, required this.onDaysChanged});
  final MoodTrends trends;
  final int days;
  final ValueChanged<int> onDaysChanged;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 7, label: Text('7 days')),
            ButtonSegment(value: 30, label: Text('30 days')),
          ],
          selected: {days},
          onSelectionChanged: (s) => onDaysChanged(s.first),
        ),
        const SizedBox(height: 16),
        if (!trends.hasEnoughData)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Not enough data yet. Trends appear after ${MoodTrends.minLogs} check ins in this '
                'range (you have ${trends.loggedCount}).',
                key: const Key('not-enough-data'),
              ),
            ),
          )
        else ...[
          Text(
            'Average mood: ${trends.average!.toStringAsFixed(1)} of 5  '
            '(${trends.loggedCount} of $days days logged)',
            style: text.titleSmall,
          ),
          const SizedBox(height: 8),
          Semantics(
            label: 'Mood chart for the last $days days. Average ${trends.average!.toStringAsFixed(1)}.',
            child: SizedBox(
              height: 220,
              child: CustomPaint(
                key: const Key('mood-chart'),
                painter: MoodChartPainter(
                  series: trends.series,
                  line: Theme.of(context).colorScheme.primary,
                  grid: Theme.of(context).colorScheme.outlineVariant,
                  label: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text('Gaps are days without a check in.', style: text.bodySmall),
          const SizedBox(height: 24),
          Text('Low days by tag', style: text.titleSmall),
          const SizedBox(height: 8),
          if (trends.lowDaysByTag.isEmpty)
            const Text('No low days with tags in this range.')
          else
            for (final e in trends.lowDaysByTag)
              _TagBar(tag: e.key, count: e.value, max: trends.lowDaysByTag.first.value),
        ],
        const SizedBox(height: 24),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Not a diagnosis. These trends are for your own reflection only. '
              'If you are struggling, see Resources or call or text 988.',
            ),
          ),
        ),
      ],
    );
  }
}

class _TagBar extends StatelessWidget {
  const _TagBar({required this.tag, required this.count, required this.max});
  final String tag;
  final int count;
  final int max;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            SizedBox(width: 70, child: Text(tag)),
            Expanded(
              child: LinearProgressIndicator(value: count / max, minHeight: 14),
            ),
            SizedBox(width: 56, child: Text('  $count day${count == 1 ? '' : 's'}')),
          ],
        ),
      );
}

/// Draws the mood line. A null value breaks the line, so missed days show
/// as gaps instead of being treated as zero.
class MoodChartPainter extends CustomPainter {
  MoodChartPainter({required this.series, required this.line, required this.grid, required this.label});
  final List<int?> series;
  final Color line;
  final Color grid;
  final Color label;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 28.0, bottom = 8.0, top = 8.0;
    final w = size.width - left - 8;
    final h = size.height - top - bottom;
    double y(int score) => top + h - (score - 1) / 4 * h;
    double x(int i) => left + (series.length == 1 ? w / 2 : i * w / (series.length - 1));

    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var s = 1; s <= 5; s++) {
      canvas.drawLine(Offset(left, y(s)), Offset(size.width - 8, y(s)), gridPaint);
      final tp = TextPainter(
        text: TextSpan(text: '$s', style: TextStyle(color: label, fontSize: 11)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(4, y(s) - tp.height / 2));
    }

    final linePaint = Paint()
      ..color = line
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    final dot = Paint()..color = line;
    Path? path;
    for (var i = 0; i < series.length; i++) {
      final v = series[i];
      if (v == null) {
        if (path != null) canvas.drawPath(path, linePaint);
        path = null;
        continue;
      }
      final p = Offset(x(i), y(v));
      if (path == null) {
        path = Path()..moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawCircle(p, series.length > 10 ? 3 : 5, dot);
    }
    if (path != null) canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(MoodChartPainter old) => old.series != series || old.line != line;
}
