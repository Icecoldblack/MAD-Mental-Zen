import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/providers.dart';
import '../models/reminder.dart';
import '../services/messaging_service.dart';

/// Screen 9: Reminders (#11). User controlled daily check in reminder with
/// quiet hours, a daily cap, skip if logged, and a plain explanation of
/// whether a reminder would be sent right now.
class RemindersScreen extends ConsumerStatefulWidget {
  const RemindersScreen({super.key});

  @override
  ConsumerState<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends ConsumerState<RemindersScreen> {
  ReminderSettings? _draft;
  bool _saving = false;

  Future<void> _save() async {
    final uid = ref.read(uidProvider).valueOrNull;
    final s = _draft;
    if (uid == null || s == null) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      final repo = ref.read(reminderRepositoryProvider);
      if (s.enabled) {
        final token = await MessagingService.enable();
        if (token == null && MessagingService.supported) {
          messenger.showSnackBar(const SnackBar(
            content: Text('Notifications are blocked. Allow them in your phone settings.'),
          ));
        } else if (token != null) {
          await repo.addToken(uid, token);
        }
      } else {
        await MessagingService.disable();
      }
      await repo.save(uid, s);
      messenger.showSnackBar(const SnackBar(content: Text('Reminder settings saved.')));
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text('Could not save. Try again.')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(reminderSettingsProvider);
    final loggedToday = ref.watch(todayMoodProvider).valueOrNull != null;
    return Scaffold(
      appBar: AppBar(title: const Text('Reminders')),
      body: saved.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('Could not load reminder settings.')),
        data: (s) => ReminderForm(
          settings: _draft ??= s,
          loggedToday: loggedToday,
          saving: _saving,
          onChanged: (n) => setState(() => _draft = n),
          onSave: _save,
        ),
      ),
    );
  }
}

/// The form, separate so it can be widget tested without Firebase.
class ReminderForm extends StatelessWidget {
  const ReminderForm({
    super.key,
    required this.settings,
    required this.loggedToday,
    required this.saving,
    required this.onChanged,
    required this.onSave,
  });

  final ReminderSettings settings;
  final bool loggedToday;
  final bool saving;
  final ValueChanged<ReminderSettings> onChanged;
  final VoidCallback onSave;

  static const _dayNames = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  String _hourLabel(BuildContext context, int h) =>
      TimeOfDay(hour: h, minute: 0).format(context);

  @override
  Widget build(BuildContext context) {
    final s = settings;
    final decision = decideReminder(
      settings: s,
      now: DateTime.now(),
      loggedToday: loggedToday,
      sentToday: 0,
    );
    final time = TimeOfDay(hour: s.hour, minute: s.minute);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SwitchListTile(
          title: const Text('Daily check in reminder'),
          value: s.enabled,
          onChanged: (v) => onChanged(s.copyWith(enabled: v)),
        ),
        if (!MessagingService.supported)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text('Push notifications work on the Android app. Settings still save here.'),
          ),
        ListTile(
          title: const Text('Time'),
          trailing: Text(time.format(context)),
          onTap: () async {
            final t = await showTimePicker(context: context, initialTime: time);
            if (t != null) onChanged(s.copyWith(hour: t.hour, minute: t.minute));
          },
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var d = 1; d <= 7; d++)
                FilterChip(
                  label: Text(_dayNames[d - 1]),
                  selected: s.days.contains(d),
                  showCheckmark: false,
                  onSelected: (on) {
                    final next = {...s.days};
                    on ? next.add(d) : next.remove(d);
                    onChanged(s.copyWith(days: next));
                  },
                ),
            ],
          ),
        ),
        ListTile(
          title: const Text('Quiet hours'),
          subtitle: Text('${_hourLabel(context, s.quietStart)} to ${_hourLabel(context, s.quietEnd)}'),
          trailing: const Icon(Icons.edit_outlined),
          onTap: () async {
            final start = await showTimePicker(
              context: context,
              initialTime: TimeOfDay(hour: s.quietStart, minute: 0),
              helpText: 'Quiet hours start',
            );
            if (start == null || !context.mounted) return;
            final end = await showTimePicker(
              context: context,
              initialTime: TimeOfDay(hour: s.quietEnd, minute: 0),
              helpText: 'Quiet hours end',
            );
            if (end == null) return;
            onChanged(s.copyWith(quietStart: start.hour, quietEnd: end.hour));
          },
        ),
        ListTile(
          title: const Text('Max reminders per day'),
          trailing: DropdownButton<int>(
            value: s.maxPerDay,
            items: const [
              DropdownMenuItem(value: 1, child: Text('1')),
              DropdownMenuItem(value: 2, child: Text('2')),
            ],
            onChanged: (v) => onChanged(s.copyWith(maxPerDay: v)),
          ),
        ),
        SwitchListTile(
          title: const Text('Skip if I already logged today'),
          value: s.skipIfLogged,
          onChanged: (v) => onChanged(s.copyWith(skipIfLogged: v)),
        ),
        const SizedBox(height: 8),
        Card(
          key: const Key('reminder-status'),
          child: ListTile(
            leading: Icon(decision.send ? Icons.notifications_active_outlined : Icons.notifications_paused_outlined),
            title: Text(decision.send ? 'A reminder would be sent now' : 'No reminder right now'),
            subtitle: Text(decision.reason),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: saving ? null : onSave,
          child: saving
              ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Save reminders'),
        ),
      ],
    );
  }
}
