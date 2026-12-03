// Mental Zen Cloud Functions (#12).
// Runs on the Firebase emulator: the project is on the free Spark plan,
// which cannot deploy functions. See README "Cloud Functions".

// firebase-admin is loaded lazily (on first use, not at startup) so the
// emulator can read the function list quickly, even on slow disks.
let _admin;
function admin() {
  if (!_admin) {
    const { initializeApp } = require('firebase-admin/app');
    initializeApp();
    const { FieldValue, getFirestore } = require('firebase-admin/firestore');
    _admin = {
      db: getFirestore(),
      FieldValue,
      auth: () => require('firebase-admin/auth').getAuth(),
      messaging: () => require('firebase-admin/messaging').getMessaging(),
      storage: () => require('firebase-admin/storage').getStorage(),
    };
  }
  return _admin;
}
const { onDocumentWritten } = require('firebase-functions/v2/firestore');
const { HttpsError, onCall, onRequest } = require('firebase-functions/v2/https');
const { onSchedule } = require('firebase-functions/v2/scheduler');
const logger = require('firebase-functions/logger');

const { currentStreak, decideReminder, localTime } = require('./lib/reminderRules');


/**
 * 1) onMoodWrite: when a mood is created, changed or deleted, recompute the
 * user's check in streak on the server and store it at users/{uid}.stats.
 */
exports.onMoodWrite = onDocumentWritten('users/{uid}/moods/{day}', async (event) => {
  const { db, FieldValue } = admin();
  const { uid } = event.params;
  const snap = await db.collection(`users/${uid}/moods`).select().get();
  const keys = snap.docs.map((d) => d.id);
  const todayKey = new Date().toISOString().slice(0, 10);
  const streak = currentStreak(keys, todayKey);
  await db.doc(`users/${uid}`).set(
    { stats: { streak, totalCheckIns: keys.length, updatedAt: FieldValue.serverTimestamp() } },
    { merge: true },
  );
  logger.info('Updated streak', { uid, streak });
});

/** Shared reminder pass used by the schedule and the emulator test endpoint. */
async function runReminderPass(nowUtc = new Date()) {
  const { db, FieldValue, messaging } = admin();
  const settingsDocs = await db.collectionGroup('reminders').where('enabled', '==', true).get();
  const results = [];

  for (const doc of settingsDocs.docs) {
    if (doc.id !== 'daily') continue;
    const uid = doc.ref.parent.parent.id;
    const s = doc.data();
    const local = localTime(nowUtc, s.timezoneOffsetMinutes);
    const sentToday = s.lastSentDate === local.dateKey ? s.sentCount || 0 : 0;
    const mood = await db.doc(`users/${uid}/moods/${local.dateKey}`).get();
    const decision = decideReminder({ settings: s, local, loggedToday: mood.exists, sentToday });

    let delivered = 0;
    if (decision.send && Array.isArray(s.tokens) && s.tokens.length) {
      try {
        const res = await messaging().sendEachForMulticast({
          tokens: s.tokens,
          notification: {
            title: 'Time for your daily check in',
            body: 'How are you feeling today? It takes 10 seconds.',
          },
          data: { route: '/mood' },
        });
        delivered = res.successCount;
        // Drop tokens that are no longer valid.
        const bad = res.responses
          .map((r, i) => (!r.success && r.error?.code === 'messaging/registration-token-not-registered' ? s.tokens[i] : null))
          .filter(Boolean);
        await doc.ref.set(
          {
            lastSentDate: local.dateKey,
            sentCount: sentToday + 1,
            ...(bad.length ? { tokens: FieldValue.arrayRemove(...bad) } : {}),
          },
          { merge: true },
        );
      } catch (e) {
        logger.warn('Send failed', { uid, error: e.message });
      }
    }
    results.push({ uid, ...decision, delivered });
  }
  logger.info('Reminder pass done', { checked: results.length, sent: results.filter((r) => r.send).length });
  return results;
}

/**
 * 2) sendDailyReminders: every 15 minutes, send each user their daily check in
 * reminder when the rules allow it (time, weekdays, quiet hours, cap, skip if
 * already logged).
 */
exports.sendDailyReminders = onSchedule('every 15 minutes', async () => {
  await runReminderPass();
});

/**
 * Emulator only: run the reminder pass now and return every decision, so the
 * demo can show who gets a reminder and why others are skipped.
 * Visit http://127.0.0.1:5001/<project>/us-central1/runRemindersNow
 */
exports.runRemindersNow = onRequest(async (req, res) => {
  if (process.env.FUNCTIONS_EMULATOR !== 'true') {
    res.status(404).send('Not available');
    return;
  }
  res.json(await runReminderPass());
});

/**
 * 3) deleteUserData: called from Settings. Deletes every Firestore document
 * under users/{uid}, the user's photos in Storage, then the Auth account.
 */
exports.deleteUserData = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError('unauthenticated', 'Sign in first.');
  const { db, auth, storage } = admin();

  await db.recursiveDelete(db.doc(`users/${uid}`));
  try {
    await storage().bucket().deleteFiles({ prefix: `users/${uid}/` });
  } catch (e) {
    logger.warn('Storage cleanup skipped', { uid, error: e.message });
  }
  await auth().deleteUser(uid);
  logger.info('Deleted user data', { uid });
  return { deleted: true };
});
