import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/providers.dart';
import '../models/resource.dart';
import '../services/analytics_service.dart';

/// Screen 8: Resources (#9). Category filters, a Saved filter, the 988 crisis
/// card always on top, sources on every card, and a non clinical note.
class ResourcesScreen extends ConsumerStatefulWidget {
  const ResourcesScreen({super.key});

  @override
  ConsumerState<ResourcesScreen> createState() => _ResourcesScreenState();
}

class _ResourcesScreenState extends ConsumerState<ResourcesScreen> {
  String? _category; // null = All
  bool _savedOnly = false;

  Future<void> _toggleSave(String id, bool save) async {
    final uid = ref.read(uidProvider).valueOrNull;
    if (uid == null) return;
    try {
      await ref.read(favoritesRepositoryProvider).setSaved(uid, id, save);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update saved resources.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(favoritesProvider).valueOrNull ?? const <String>{};
    return Scaffold(
      appBar: AppBar(title: const Text('Resources')),
      body: ResourcesView(
        category: _category,
        savedOnly: _savedOnly,
        saved: saved,
        onCategory: (c) => setState(() {
          _category = c;
          _savedOnly = false;
        }),
        onSavedOnly: () => setState(() {
          _savedOnly = true;
          _category = null;
        }),
        onToggleSave: _toggleSave,
      ),
    );
  }
}

/// The screen body, separate so it can be widget tested without Firebase.
class ResourcesView extends StatelessWidget {
  const ResourcesView({
    super.key,
    required this.category,
    required this.savedOnly,
    required this.saved,
    required this.onCategory,
    required this.onSavedOnly,
    required this.onToggleSave,
  });

  final String? category;
  final bool savedOnly;
  final Set<String> saved;
  final ValueChanged<String?> onCategory;
  final VoidCallback onSavedOnly;
  final void Function(String id, bool save) onToggleSave;

  @override
  Widget build(BuildContext context) {
    var list = filterResources(wellnessResources, category)
        .where((r) => r.id != crisisResource.id)
        .toList();
    if (savedOnly) list = list.where((r) => saved.contains(r.id)).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _chip('All', category == null && !savedOnly, () => onCategory(null)),
              for (final c in WellnessResource.categories)
                _chip(c, category == c, () => onCategory(c)),
              _chip('Saved', savedOnly, onSavedOnly),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const _CrisisCard(),
        const SizedBox(height: 12),
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              savedOnly ? 'Nothing saved yet. Tap the bookmark on a resource to save it.' : 'No resources here.',
              textAlign: TextAlign.center,
            ),
          ),
        for (final r in list)
          _ResourceCard(
            resource: r,
            saved: saved.contains(r.id),
            onToggle: () => onToggleSave(r.id, !saved.contains(r.id)),
          ),
        const SizedBox(height: 16),
        Text(
          'Mental Zen is not a medical or crisis service. These resources are for general '
          'wellbeing and do not replace professional care.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(label: Text(label), selected: selected, onSelected: (_) => onTap()),
      );
}

Future<void> _open(BuildContext context, String url) async {
  final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not open $url')));
  }
}

class _CrisisCard extends StatelessWidget {
  const _CrisisCard();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      key: const Key('crisis-card'),
      color: scheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(crisisResource.title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(color: scheme.onErrorContainer)),
            const SizedBox(height: 6),
            Text(crisisResource.summary, style: TextStyle(color: scheme.onErrorContainer)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: () => _open(context, 'tel:988'),
                  icon: const Icon(Icons.call),
                  label: const Text('Call 988'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _open(context, 'sms:988'),
                  icon: const Icon(Icons.sms_outlined),
                  label: const Text('Text 988'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ResourceCard extends StatelessWidget {
  const _ResourceCard({required this.resource, required this.saved, required this.onToggle});
  final WellnessResource resource;
  final bool saved;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
        title: Text(resource.title),
        subtitle: Text('${resource.summary}\n${resource.category}  |  Source: ${resource.source}'),
        isThreeLine: true,
        onTap: () {
          Analytics.resourceOpened(resource.id);
          _open(context, resource.url);
        },
        trailing: IconButton(
          tooltip: saved ? 'Remove from saved' : 'Save',
          icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border),
          onPressed: onToggle,
        ),
      ),
    );
  }
}
