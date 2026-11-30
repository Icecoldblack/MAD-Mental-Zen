/// Daily check in reminder settings at users/{uid}/reminders/daily (#11).
class ReminderSettings {
  const ReminderSettings({
    this.enabled = false,
    this.hour = 20,
    this.minute = 30,
    this.days = const {1, 2, 3, 4, 5, 6, 7},
    this.quietStart = 22,
    this.quietEnd = 8,
    this.maxPerDay = 1,
    this.skipIfLogged = true,
  });

  final bool enabled;
  final int hour;
  final int minute;

  /// Weekdays to remind on, 1 = Monday ... 7 = Sunday.
  final Set<int> days;

  /// Quiet hours, start and end hour (0 to 23). May wrap past midnight.
  final int quietStart;
  final int quietEnd;
  final int maxPerDay;
  final bool skipIfLogged;

  bool inQuietHours(int h) => quietStart == quietEnd
      ? false
      : quietStart < quietEnd
          ? h >= quietStart && h < quietEnd
          : h >= quietStart || h < quietEnd;

  ReminderSettings copyWith({
    bool? enabled,
    int? hour,
    int? minute,
    Set<int>? days,
    int? quietStart,
    int? quietEnd,
    int? maxPerDay,
    bool? skipIfLogged,
  }) =>
      ReminderSettings(
        enabled: enabled ?? this.enabled,
        hour: hour ?? this.hour,
        minute: minute ?? this.minute,
        days: days ?? this.days,
        quietStart: quietStart ?? this.quietStart,
        quietEnd: quietEnd ?? this.quietEnd,
        maxPerDay: maxPerDay ?? this.maxPerDay,
        skipIfLogged: skipIfLogged ?? this.skipIfLogged,
      );

  Map<String, dynamic> toMap() => {
        'enabled': enabled,
        'hour': hour,
        'minute': minute,
        'days': days.toList()..sort(),
        'quietStart': quietStart,
        'quietEnd': quietEnd,
        'maxPerDay': maxPerDay,
        'skipIfLogged': skipIfLogged,
      };

  factory ReminderSettings.fromMap(Map<String, dynamic>? m) {
    if (m == null) return const ReminderSettings();
    return ReminderSettings(
      enabled: m['enabled'] as bool? ?? false,
      hour: m['hour'] as int? ?? 20,
      minute: m['minute'] as int? ?? 30,
      days: Set<int>.from(m['days'] as List? ?? const [1, 2, 3, 4, 5, 6, 7]),
      quietStart: m['quietStart'] as int? ?? 22,
      quietEnd: m['quietEnd'] as int? ?? 8,
      maxPerDay: m['maxPerDay'] as int? ?? 1,
      skipIfLogged: m['skipIfLogged'] as bool? ?? true,
    );
  }
}

/// Why a reminder would or would not be sent right now. The same rules are
/// used by the scheduled Cloud Function (#12), so the app can explain
/// suppressed reminders without guessing.
class ReminderDecision {
  const ReminderDecision(this.send, this.reason);
  final bool send;
  final String reason;
}

ReminderDecision decideReminder({
  required ReminderSettings settings,
  required DateTime now,
  required bool loggedToday,
  required int sentToday,
}) {
  if (!settings.enabled) return const ReminderDecision(false, 'Reminders are turned off.');
  if (!settings.days.contains(now.weekday)) {
    return const ReminderDecision(false, 'Today is not one of your reminder days.');
  }
  if (settings.skipIfLogged && loggedToday) {
    return const ReminderDecision(false, 'You already logged today.');
  }
  if (sentToday >= settings.maxPerDay) {
    return const ReminderDecision(false, 'You reached your daily reminder limit.');
  }
  if (settings.inQuietHours(now.hour)) {
    return const ReminderDecision(false, 'It is during your quiet hours.');
  }
  final due = now.hour > settings.hour || (now.hour == settings.hour && now.minute >= settings.minute);
  if (!due) return const ReminderDecision(false, 'It is not reminder time yet.');
  return const ReminderDecision(true, 'Reminder will be sent.');
}
