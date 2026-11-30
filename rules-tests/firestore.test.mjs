// Firestore security rules tests (#3). Covers authorized, unauthorized,
// invalid and boundary cases for every collection the app uses.
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import { deleteDoc, doc, getDoc, setDoc } from 'firebase/firestore';

let env;
const ME = 'alice';
const OTHER = 'bob';

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-mental-zen',
    firestore: { rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8') },
  });
});
after(async () => env.cleanup());
beforeEach(async () => env.clearFirestore());

const db = (uid) => (uid ? env.authenticatedContext(uid) : env.unauthenticatedContext()).firestore();
const mood = (score, extra = {}) => ({ score, tags: [], note: '', date: '2026-11-30', ...extra });

describe('moods', () => {
  test('owner can create, read, update and delete their mood', async () => {
    const ref = doc(db(ME), `users/${ME}/moods/2026-11-30`);
    await assertSucceeds(setDoc(ref, mood(4)));
    await assertSucceeds(getDoc(ref));
    await assertSucceeds(setDoc(ref, mood(2)));
    await assertSucceeds(deleteDoc(ref));
  });

  test('another user cannot read or write my moods', async () => {
    await env.withSecurityRulesDisabled(async (c) =>
      setDoc(doc(c.firestore(), `users/${ME}/moods/2026-11-30`), mood(3)));
    await assertFails(getDoc(doc(db(OTHER), `users/${ME}/moods/2026-11-30`)));
    await assertFails(setDoc(doc(db(OTHER), `users/${ME}/moods/2026-11-30`), mood(5)));
  });

  test('signed out users are denied', async () => {
    await assertFails(getDoc(doc(db(null), `users/${ME}/moods/2026-11-30`)));
    await assertFails(setDoc(doc(db(null), `users/${ME}/moods/2026-11-30`), mood(3)));
  });

  test('boundary scores 1 and 5 are allowed', async () => {
    await assertSucceeds(setDoc(doc(db(ME), `users/${ME}/moods/2026-11-29`), mood(1)));
    await assertSucceeds(setDoc(doc(db(ME), `users/${ME}/moods/2026-11-30`), mood(5)));
  });

  test('invalid scores are rejected', async () => {
    for (const bad of [0, 6, -1, '3', 3.5, null]) {
      await assertFails(setDoc(doc(db(ME), `users/${ME}/moods/2026-11-30`), mood(bad)));
    }
  });

  test('doc id must be a yyyy-MM-dd date', async () => {
    await assertFails(setDoc(doc(db(ME), `users/${ME}/moods/today`), mood(3)));
    await assertFails(setDoc(doc(db(ME), `users/${ME}/moods/2026-1-5`), mood(3)));
  });

  test('note over 500 characters is rejected, 500 is allowed', async () => {
    const ref = doc(db(ME), `users/${ME}/moods/2026-11-30`);
    await assertSucceeds(setDoc(ref, mood(3, { note: 'x'.repeat(500) })));
    await assertFails(setDoc(ref, mood(3, { note: 'x'.repeat(501) })));
  });
});

describe('journal entries', () => {
  const entry = (title, body) => ({ title, body, moodScore: null, imageUrl: null });

  test('owner can write and read entries', async () => {
    const ref = doc(db(ME), `users/${ME}/entries/e1`);
    await assertSucceeds(setDoc(ref, entry('Lab day', 'Finished it')));
    await assertSucceeds(getDoc(ref));
  });

  test('another user cannot read my entries', async () => {
    await env.withSecurityRulesDisabled(async (c) =>
      setDoc(doc(c.firestore(), `users/${ME}/entries/e1`), entry('Private', 'secret')));
    await assertFails(getDoc(doc(db(OTHER), `users/${ME}/entries/e1`)));
  });

  test('title over 120 and body over 20000 characters are rejected', async () => {
    const ref = doc(db(ME), `users/${ME}/entries/e1`);
    await assertSucceeds(setDoc(ref, entry('t'.repeat(120), 'b'.repeat(20000))));
    await assertFails(setDoc(ref, entry('t'.repeat(121), 'ok')));
    await assertFails(setDoc(ref, entry('ok', 'b'.repeat(20001))));
  });
});

describe('favorites, prompts and reminders', () => {
  test('owner can use each allowed subcollection', async () => {
    for (const sub of ['favorites', 'prompts', 'reminders']) {
      await assertSucceeds(setDoc(doc(db(ME), `users/${ME}/${sub}/x`), { a: 1 }));
    }
  });

  test('unknown subcollections are denied', async () => {
    await assertFails(setDoc(doc(db(ME), `users/${ME}/hacks/x`), { a: 1 }));
  });

  test('another user cannot read my prompt ratings', async () => {
    await assertFails(getDoc(doc(db(OTHER), `users/${ME}/prompts/2026-11-30`)));
  });
});

describe('resources', () => {
  test('signed in users can read, nobody can write', async () => {
    await assertSucceeds(getDoc(doc(db(ME), 'resources/r1')));
    await assertFails(setDoc(doc(db(ME), 'resources/r1'), { title: 'spam' }));
  });

  test('signed out users cannot read', async () => {
    await assertFails(getDoc(doc(db(null), 'resources/r1')));
  });
});
