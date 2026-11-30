import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../data/providers.dart';
import '../models/entry.dart';

/// Screen 5: Journal list (#6). Newest first, keyword search, empty state.
class JournalScreen extends ConsumerStatefulWidget {
  const JournalScreen({super.key});

  @override
  ConsumerState<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends ConsumerState<JournalScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(entriesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Journal')),
      floatingActionButton: FloatingActionButton(
        tooltip: 'New entry',
        onPressed: () => context.push('/entry/new'),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search entries',
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: entries.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => const _Message(
                icon: Icons.cloud_off,
                text: 'Could not load your journal. Check your connection.',
              ),
              data: (all) => JournalList(
                entries: all.where((e) => e.matches(_query)).toList(),
                searching: _query.trim().isNotEmpty,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The list itself, separate so it can be widget tested without Firebase.
class JournalList extends StatelessWidget {
  const JournalList({super.key, required this.entries, this.searching = false});
  final List<JournalEntry> entries;
  final bool searching;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return _Message(
        icon: searching ? Icons.search_off : Icons.menu_book_outlined,
        text: searching ? 'No entries match your search.' : 'No entries yet. Tap + to write.',
      );
    }
    final fmt = DateFormat('MMM d, yyyy');
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      itemCount: entries.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final e = entries[i];
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              child: Text(e.moodScore?.toString() ?? '-'),
            ),
            title: Text(e.displayTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(
              e.moodScore == null ? fmt.format(e.createdAt) : '${fmt.format(e.createdAt)}  |  Mood ${e.moodScore}',
            ),
            trailing: e.imageUrl != null ? const Icon(Icons.photo_outlined) : null,
            onTap: () => context.push('/entry/${e.id}'),
          ),
        );
      },
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48),
              const SizedBox(height: 12),
              Text(text, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
}
