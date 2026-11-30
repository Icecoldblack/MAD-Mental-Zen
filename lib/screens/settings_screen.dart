import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/providers.dart';
import '../data/sample_data.dart';
import '../services/auth_service.dart';
import '../services/crash_reporting.dart';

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
