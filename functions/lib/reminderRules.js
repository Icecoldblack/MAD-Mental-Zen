// Reminder rules (#11, #12). Same logic as lib/models/reminder.dart in the
// app, so the server sends exactly when the app's status card says it will.

/** Local time for a user from their saved UTC offset in minutes. */
function localTime(nowUtc, offsetMinutes) {
  const t = new Date(nowUtc.getTime() + (offsetMinutes || 0) * 60000);
  const jsDay = t.getUTCDay(); // 0 = Sunday
  return {
    hour: t.getUTCHours(),
    minute: t.getUTCMinutes(),
    weekday: jsDay === 0 ? 7 : jsDay, // 1 = Monday ... 7 = Sunday, like Dart
    dateKey: t.toISOString().slice(0, 10), // yyyy-MM-dd
  };
}

function inQuietHours(s, hour) {
  const start = s.quietStart ?? 22;
  const end = s.quietEnd ?? 8;
  if (start === end) return false;
  return start < end ? hour >= start && hour < end : hour >= start || hour < end;
}

/**
 * Decide whether to send a reminder now.
 * @returns {{send: boolean, reason: string}}
 */
function decideReminder({ settings: s, local, loggedToday, sentToday }) {
  if (!s || !s.enabled) return { send: false, reason: 'Reminders are turned off.' };
  const days = s.days || [1, 2, 3, 4, 5, 6, 7];
  if (!days.includes(local.weekday)) {
    return { send: false, reason: 'Today is not one of your reminder days.' };
  }
  if ((s.skipIfLogged ?? true) && loggedToday) {
    return { send: false, reason: 'You already logged today.' };
  }
  if (sentToday >= (s.maxPerDay ?? 1)) {
    return { send: false, reason: 'You reached your daily reminder limit.' };
  }
  if (inQuietHours(s, local.hour)) return { send: false, reason: 'It is during your quiet hours.' };
  const h = s.hour ?? 20;
  const m = s.minute ?? 30;
  const due = local.hour > h || (local.hour === h && local.minute >= m);
  if (!due) return { send: false, reason: 'It is not reminder time yet.' };
  return { send: true, reason: 'Reminder will be sent.' };
}

/** Days in a row with a check in, counting back from today (or yesterday). */
function currentStreak(dateKeys, todayKey) {
  const logged = new Set(dateKeys);
  const day = new Date(`${todayKey}T00:00:00Z`);
  const key = () => day.toISOString().slice(0, 10);
  if (!logged.has(key())) day.setUTCDate(day.getUTCDate() - 1);
  let streak = 0;
  while (logged.has(key())) {
    streak++;
    day.setUTCDate(day.getUTCDate() - 1);
  }
  return streak;
}

module.exports = { localTime, inQuietHours, decideReminder, currentStreak };
