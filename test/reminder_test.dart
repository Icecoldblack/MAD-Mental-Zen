import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/models/reminder.dart';
import 'package:mental_zen/screens/reminders_screen.dart';

void main() {
  const on = ReminderSettings(enabled: true, hour: 20, minute: 30);
  final monday9pm = DateTime(2026, 11, 30, 21, 0); // Monday

  ReminderDecision decide(ReminderSettings s, DateTime now, {bool logged = false, int sent = 0}) =>
      decideReminder(settings: s, now: now, loggedToday: logged, sentToday: sent);

  test('sends when enabled, due, not logged and under the limit', () {
    expect(decide(on, monday9pm).send, isTrue);
  });

  test('off means no reminder', () {
    final d = decide(const ReminderSettings(), monday9pm);
    expect(d.send, isFalse);
    expect(d.reason, contains('off'));
  });

  test('skips when already logged today', () {
    expect(decide(on, monday9pm, logged: true).reason, 'You already logged today.');
  });

  test('respects the daily cap', () {
    expect(decide(on, monday9pm, sent: 1).send, isFalse);
  });

  test('not before the reminder time', () {
    expect(decide(on, DateTime(2026, 11, 30, 20, 29)).send, isFalse);
    expect(decide(on, DateTime(2026, 11, 30, 20, 30)).send, isTrue);
  });

  test('quiet hours win even when due', () {
    final late = on.copyWith(hour: 21, quietStart: 21, quietEnd: 7);
    expect(decide(late, DateTime(2026, 11, 30, 22, 0)).reason, 'It is during your quiet hours.');
  });

  test('quiet hours that wrap past midnight', () {
    const s = ReminderSettings(quietStart: 22, quietEnd: 8);
    expect(s.inQuietHours(23), isTrue);
    expect(s.inQuietHours(3), isTrue);
    expect(s.inQuietHours(8), isFalse);
    expect(s.inQuietHours(21), isFalse);
  });

  test('only on chosen weekdays', () {
    final weekdays = on.copyWith(days: {1, 2, 3, 4, 5});
    expect(decide(weekdays, DateTime(2026, 12, 5, 21)).send, isFalse); // Saturday
    expect(decide(weekdays, monday9pm).send, isTrue);
  });

  test('round trips through a Firestore map', () {
    final s = on.copyWith(days: {1, 3}, maxPerDay: 2);
    final back = ReminderSettings.fromMap(s.toMap());
    expect(back.days, {1, 3});
    expect(back.maxPerDay, 2);
    expect(back.enabled, isTrue);
  });

  group('ReminderForm', () {
    Widget host(ReminderSettings s, ValueChanged<ReminderSettings> onChanged) => MaterialApp(
          home: Scaffold(
            body: ReminderForm(
              settings: s,
              loggedToday: false,
              saving: false,
              onChanged: onChanged,
              onSave: () {},
            ),
          ),
        );

    testWidgets('explains why no reminder is sent when turned off', (tester) async {
      await tester.pumpWidget(host(const ReminderSettings(), (_) {}));
      expect(find.text('No reminder right now'), findsOneWidget);
      expect(find.text('Reminders are turned off.'), findsOneWidget);
    });

    testWidgets('turning the switch on reports enabled settings', (tester) async {
      ReminderSettings? changed;
      await tester.pumpWidget(host(const ReminderSettings(), (s) => changed = s));
      await tester.tap(find.text('Daily check in reminder'));
      expect(changed?.enabled, isTrue);
    });

    testWidgets('tapping a weekday removes it', (tester) async {
      ReminderSettings? changed;
      await tester.pumpWidget(host(const ReminderSettings(), (s) => changed = s));
      await tester.tap(find.widgetWithText(FilterChip, 'W'));
      expect(changed?.days.contains(3), isFalse);
    });
  });
}
