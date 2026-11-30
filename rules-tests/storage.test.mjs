// Storage security rules tests (#3, #8): owner only, images only, under 5 MB.
import { readFileSync } from 'node:fs';
import { after, before, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import { ref, uploadBytes } from 'firebase/storage';

let env;
before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-mental-zen',
    storage: { rules: readFileSync(new URL('../storage.rules', import.meta.url), 'utf8') },
  });
});
after(async () => env.cleanup());

const storage = (uid) => (uid ? env.authenticatedContext(uid) : env.unauthenticatedContext()).storage();
const bytes = (n) => new Uint8Array(n);

test('owner can upload a small image to their folder', async () => {
  await assertSucceeds(uploadBytes(ref(storage('alice'), 'users/alice/p.jpg'), bytes(1000), { contentType: 'image/jpeg' }));
});

test('another user cannot upload to my folder', async () => {
  await assertFails(uploadBytes(ref(storage('bob'), 'users/alice/p.jpg'), bytes(1000), { contentType: 'image/jpeg' }));
});

test('signed out upload is denied', async () => {
  await assertFails(uploadBytes(ref(storage(null), 'users/alice/p.jpg'), bytes(1000), { contentType: 'image/jpeg' }));
});

test('non image files are rejected', async () => {
  await assertFails(uploadBytes(ref(storage('alice'), 'users/alice/a.pdf'), bytes(1000), { contentType: 'application/pdf' }));
});

test('files of 5 MB or more are rejected', async () => {
  await assertFails(uploadBytes(ref(storage('alice'), 'users/alice/big.jpg'), bytes(5 * 1024 * 1024), { contentType: 'image/jpeg' }));
});
