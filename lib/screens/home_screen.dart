import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/providers.dart';
import '../models/mood.dart';
import '../services/analytics_service.dart';
import '../widgets/prompt_card.dart';

/// Screen 3: Home dashboard. Today's mood card and streak (#5).
/// Also shows the AI reflective prompt card (#13).
/// Keeps prompt_shown to one Analytics event per prompt per day.
String? _lastShownKey;

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayMoodProvider);
    final recent = ref.watch(recentMoodsProvider).valueOrNull ?? const [];
    final streak = currentStreak(recent, DateTime.now());
    final suggestion = ref.watch(promptSuggestionProvider);
    if (suggestion != null) {
      final key = '${Mood.dateKey(DateTime.now())}-${suggestion.kind.name}-${suggestion.category.name}';
      if (key != _lastShownKey) {
        _lastShownKey = key;
        Analytics.promptShown(kind: suggestion.kind.name, category: suggestion.category.name);
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Home')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          today.when(
            loading: () => const Card(child: ListTile(title: Text('Loading today...'))),
            error: (_, __) => const Card(
              child: ListTile(title: Text('Could not load today. Pull to retry later.')),
            ),
            data: (mood) => _TodayCard(mood: mood),
          ),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.local_fire_department_outlined),
            title: Text(streak == 0
                ? 'No streak yet. Log today to start one.'
                : 'Streak: $streak day${streak == 1 ? '' : 's'} of check ins'),
          ),
          if (suggestion != null && ref.watch(remotePromptCardEnabledProvider))
            PromptCard(
              suggestion: suggestion,
              rating: ref.watch(promptRatingProvider).valueOrNull,
              onRate: (helpful) async {
                final uid = ref.read(uidProvider).valueOrNull;
                if (uid == null) return;
                try {
                  await ref.read(promptFeedbackRepositoryProvider).rate(uid, suggestion, helpful);
                  Analytics.promptRated(category: suggestion.category.name, helpful: helpful);
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Could not save your rating.')),
                    );
                  }
                }
              },
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => context.push('/entry/new'),
                  icon: const Icon(Icons.edit),
                  label: const Text('New entry'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => context.go('/trends'),
                  icon: const Icon(Icons.show_chart),
                  label: const Text('View trends'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.mood});
  final Mood? mood;

  @override
  Widget build(BuildContext context) {
    final logged = mood != null;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Text(logged ? 'Today: ${mood!.score} of 5, ${Mood.labels[mood!.score]}' : 'How are you today?'),
        subtitle: logged && mood!.tags.isNotEmpty ? Text(mood!.tags.join(', ')) : null,
        trailing: FilledButton(
          onPressed: () => context.push('/mood'),
          child: Text(logged ? 'Edit' : 'Log mood'),
        ),
      ),
    );
  }
}
