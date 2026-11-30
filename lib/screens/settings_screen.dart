import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/providers.dart';
import '../data/sample_data.dart';
import '../services/auth_service.dart';
import '../services/crash_reporting.dart';
import '../services/emulators.dart';

/// Screen 10: Settings / privacy. Export and delete data come in #12.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = AuthService.instance.currentUser;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.person),
            title: Text(user?.displayName ?? 'Signed in'),
            subtitle: Text(user?.email ?? ''),
          ),
          ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: const Text('Reminders'),
            onTap: () => context.push('/reminders'),
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Sign out'),
            onTap: () => AuthService.instance.signOut(),
          ),
          const Divider(),
          ListTile(
            leading: Icon(Icons.delete_forever_outlined, color: Theme.of(context).colorScheme.error),
            title: Text('Delete all my data',
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
            subtitle: const Text('Removes every entry, mood, setting and your account'),
            onTap: () => _confirmDeleteAll(context),
          ),
          if (kDebugMode) ...[
            const Divider(),
            ListTile(
              leading: const Icon(Icons.tune),
              title: const Text('AI logic debug panel (debug only)'),
              subtitle: const Text('Change mood inputs and watch the prompt choice update'),
              onTap: () => context.push('/debug/ai'),
            ),
            ListTile(
              leading: const Icon(Icons.bug_report_outlined),
              title: const Text('Force a test crash (debug only)'),
              subtitle: const Text('Android only. Reopen the app, then check the Crashlytics console'),
              onTap: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text('Crash the app?'),
                    content: const Text('The app will close right away so Crashlytics can record a test crash.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                      FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Crash')),
                    ],
                  ),
                );
                if (ok == true) forceTestCrash();
              },
            ),
            ListTile(
              leading: const Icon(Icons.science_outlined),
              title: const Text('Add sample moods (debug only)'),
              subtitle: const Text('Fills the last 2 weeks so Trends has data to show'),
              onTap: () async {
                final messenger = ScaffoldMessenger.of(context);
                final uid = ref.read(uidProvider).valueOrNull;
                if (uid == null) return;
                try {
                  final n = await addSampleMoods(ref.read(moodRepositoryProvider), uid);
                  messenger.showSnackBar(SnackBar(content: Text('Added $n sample moods. Open Trends.')));
                } catch (_) {
                  messenger.showSnackBar(const SnackBar(content: Text('Could not add sample moods.')));
                }
              },
            ),
          ],
        ],
      ),
    );
  }
}

Future<void> _confirmDeleteAll(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Delete all your data?'),
      content: const Text(
        'This permanently deletes every journal entry, mood check in, reminder setting, '
        'saved resource and your account. This cannot be undone.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Theme.of(c).colorScheme.error),
          onPressed: () => Navigator.pop(c, true),
          child: const Text('Delete everything'),
        ),
      ],
    ),
  );
  if (ok != true) return;
  try {
    await AuthService.instance.deleteAllMyData();
    messenger.showSnackBar(const SnackBar(content: Text('All your data was deleted.')));
  } catch (e) {
    messenger.showSnackBar(SnackBar(
      content: Text(useEmulators
          ? 'Could not delete your data. Try again.'
          : 'Deleting data runs on a Cloud Function. Start the app with the emulators '
              '(see README) to use it.'),
    ));
  }
}
