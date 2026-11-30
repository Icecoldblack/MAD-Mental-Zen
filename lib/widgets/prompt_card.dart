import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../ai/prompt_engine.dart';

/// Home card for the Featured AI Logic (#13). Labeled as AI suggested, shows
/// why the prompt was picked, and asks if it was helpful. In the crisis case
/// it shows support options instead of a prompt.
class PromptCard extends StatelessWidget {
  const PromptCard({
    super.key,
    required this.suggestion,
    required this.rating,
    required this.onRate,
  });

  final PromptSuggestion suggestion;
  final bool? rating;
  final ValueChanged<bool> onRate;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    if (suggestion.kind == SuggestionKind.crisis) {
      return Card(
        key: const Key('prompt-crisis'),
        color: scheme.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Checking in on you', style: text.titleMedium),
              const SizedBox(height: 6),
              Text(suggestion.reason),
              const SizedBox(height: 6),
              const Text('If you are struggling, call or text 988 any time.'),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => context.go('/resources'),
                child: const Text('Open support resources'),
              ),
            ],
          ),
        ),
      );
    }

    final isAi = suggestion.kind == SuggestionKind.ai;
    return Card(
      key: const Key('prompt-card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(isAi ? Icons.auto_awesome : Icons.edit_note, size: 18),
                const SizedBox(width: 6),
                Text(isAi ? 'Reflective prompt (AI suggested)' : 'Daily prompt',
                    style: text.labelLarge),
              ],
            ),
            const SizedBox(height: 10),
            Text('"${suggestion.prompt}"', style: text.titleMedium),
            const SizedBox(height: 10),
            Text('Why you are seeing this: ${suggestion.reason}',
                style: text.bodySmall?.copyWith(fontStyle: FontStyle.italic)),
            const SizedBox(height: 8),
            Row(
              children: [
                const Text('Helpful?'),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Yes'),
                  selected: rating == true,
                  onSelected: (_) => onRate(true),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('No'),
                  selected: rating == false,
                  onSelected: (_) => onRate(false),
                ),
              ],
            ),
            TextButton.icon(
              onPressed: () => context.push('/entry/new'),
              icon: const Icon(Icons.edit),
              label: const Text('Write about it'),
            ),
          ],
        ),
      ),
    );
  }
}
