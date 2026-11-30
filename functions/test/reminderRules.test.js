const assert = require('node:assert/strict');
const { test } = require('node:test');
const { currentStreak, decideReminder, inQuietHours, localTime } = require('../lib/reminderRules');

const on = { enabled: true, hour: 20, minute: 30, quietStart: 22, quietEnd: 8, maxPerDay: 1, skipIfLogged: true };
const monday9pm = { hour: 21, minute: 0, weekday: 1, dateKey: '2026-11-30' };
const decide = (s, local, { logged = false, sent = 0 } = {}) =>
  decideReminder({ settings: s, local, loggedToday: logged, sentToday: sent });

test('sends when enabled, due, not logged and under the cap', () => {
  assert.equal(decide(on, monday9pm).send, true);
});

test('suppression reasons match the app', () => {
  assert.equal(decide({ ...on, enabled: false }, monday9pm).reason, 'Reminders are turned off.');
  assert.equal(decide(on, monday9pm, { logged: true }).reason, 'You already logged today.');
  assert.equal(decide(on, monday9pm, { sent: 1 }).reason, 'You reached your daily reminder limit.');
  assert.equal(decide(on, { ...monday9pm, hour: 20, minute: 29 }).reason, 'It is not reminder time yet.');
  assert.equal(decide({ ...on, days: [2, 3] }, monday9pm).reason, 'Today is not one of your reminder days.');
});

test('quiet hours win and wrap past midnight', () => {
  assert.equal(decide({ ...on, hour: 21, quietStart: 21, quietEnd: 7 }, { ...monday9pm, hour: 22 }).send, false);
  assert.equal(inQuietHours(on, 23), true);
  assert.equal(inQuietHours(on, 3), true);
  assert.equal(inQuietHours(on, 8), false);
});

test('local time uses the saved UTC offset (New York is -300 minutes)', () => {
  // 02:00 UTC on Tue Dec 1 is 21:00 Mon Nov 30 in New York.
  const l = localTime(new Date('2026-12-01T02:00:00Z'), -300);
  assert.deepEqual(l, { hour: 21, minute: 0, weekday: 1, dateKey: '2026-11-30' });
});

test('streak counts back from today, or from yesterday if today is missing', () => {
  assert.equal(currentStreak(['2026-11-30', '2026-11-29', '2026-11-28'], '2026-11-30'), 3);
  assert.equal(currentStreak(['2026-11-29', '2026-11-28'], '2026-11-30'), 2);
  assert.equal(currentStreak(['2026-11-30', '2026-11-28'], '2026-11-30'), 1);
  assert.equal(currentStreak(['2026-12-01', '2026-11-30'], '2026-12-01'), 2);
  assert.equal(currentStreak([], '2026-11-30'), 0);
});
