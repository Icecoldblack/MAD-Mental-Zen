import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../data/providers.dart';
import '../models/mood.dart';
import '../services/analytics_service.dart';

/// Screen 4: Mood Check In (#5).
/// One mood per day on a 1 to 5 scale with optional tags and a note.
/// If today is already logged, the form loads it and saving updates it.
class MoodCheckInScreen extends ConsumerStatefulWidget {
  const MoodCheckInScreen({super.key});

  @override
  ConsumerState<MoodCheckInScreen> createState() => _MoodCheckInScreenState();
}

class _MoodCheckInScreenState extends ConsumerState<MoodCheckInScreen> {
  int? _score;
  final Set<String> _tags = {};
  final _note = TextEditingController();
  bool _loadedExisting = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _fillFrom(Mood? existing) {
    if (_loadedExisting || existing == null) return;
    _loadedExisting = true;
    _score = existing.score;
    _tags
      ..clear()
      ..addAll(existing.tags);
    _note.text = existing.note;
  }

  Future<void> _save(bool alreadyLogged) async {
    if (_score == null) {
      setState(() => _error = 'Pick how you feel first.');
      return;
    }
    final uid = ref.read(uidProvider).valueOrNull;
    if (uid == null) {
      setState(() => _error = 'You are signed out. Sign in again.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final mood = Mood(
        date: DateTime.now(),
        score: _score!,
        tags: _tags.toList(),
        note: _note.text.trim(),
      );
      await ref.read(moodRepositoryProvider).save(uid, mood);
      Analytics.moodLogged(score: mood.score, tagCount: mood.tags.length, update: alreadyLogged);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(alreadyLogged ? 'Check in updated.' : 'Check in saved.')),
      );
      if (context.canPop()) context.pop();
    } catch (_) {
      setState(() => _error = 'Could not save. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(todayMoodProvider);
    final existing = today.valueOrNull;
    _fillFrom(existing);
    final alreadyLogged = existing != null;
    final dateLabel = DateFormat('EEE, MMM d').format(DateTime.now());

    return Scaffold(
      appBar: AppBar(title: const Text('Mood Check In')),
      body: today.isLoading && !_loadedExisting
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text('How do you feel today?  ($dateLabel)',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 16),
                MoodScale(
                  selected: _score,
                  onSelected: (s) => setState(() {
                    _score = s;
                    _error = null;
                  }),
                ),
                const SizedBox(height: 24),
                Text('Tags (optional)', style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final t in Mood.allowedTags)
                      FilterChip(
                        label: Text(t),
                        selected: _tags.contains(t),
                        onSelected: (on) => setState(() => on ? _tags.add(t) : _tags.remove(t)),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _note,
                  maxLines: 3,
                  maxLength: 500,
                  decoration: const InputDecoration(
                    labelText: 'Note (optional)',
                    hintText: 'Anything on your mind?',
                  ),
                ),
                if (alreadyLogged)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text('Already logged today. Saving will update it.'),
                  ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(_error!,
                        style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ),
                FilledButton(
                  onPressed: _saving ? null : () => _save(alreadyLogged),
                  child: _saving
                      ? const SizedBox(
                          height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(alreadyLogged ? 'Update check in' : 'Save check in'),
                ),
              ],
            ),
    );
  }
}

/// The 1 to 5 row of mood buttons. Each has a screen reader label
/// like "Mood 4 of 5, Good" so the scale is accessible.
class MoodScale extends StatelessWidget {
  const MoodScale({super.key, required this.selected, required this.onSelected});
  final int? selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        for (var s = 1; s <= 5; s++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Semantics(
                button: true,
                selected: selected == s,
                label: 'Mood $s of 5, ${Mood.labels[s]}',
                excludeSemantics: true,
                child: InkWell(
                  key: Key('mood-$s'),
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onSelected(s),
                  child: Container(
                    height: 84,
                    decoration: BoxDecoration(
                      color: selected == s ? scheme.primary : null,
                      border: Border.all(color: scheme.outline, width: 2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('$s',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: selected == s ? scheme.onPrimary : null,
                            )),
                        Text(Mood.labels[s]!,
                            style: TextStyle(
                              fontSize: 12,
                              color: selected == s ? scheme.onPrimary : null,
                            )),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
