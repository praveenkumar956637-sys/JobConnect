import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, it } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  deleteDoc,
  doc,
  getDoc,
  serverTimestamp,
  setDoc,
  Timestamp,
  updateDoc,
} from 'firebase/firestore';

let env;

const anon = () => env.unauthenticatedContext().firestore();
const user = (uid = 'u1') => env.authenticatedContext(uid).firestore();
const admin = () => env.authenticatedContext('admin1', { admin: true }).firestore();

const profile = (o = {}) => ({
  name: 'Asha Kumar',
  email: 'asha@example.com',
  role: 'user',
  active: true,
  createdAt: serverTimestamp(),
  updatedAt: serverTimestamp(),
  ...o,
});

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-jobconnect-users',
    firestore: {
      rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8'),
    },
  });
});

after(async () => {
  await env.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
});

async function seedProfile() {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'users/u1'), profile({
      createdAt: Timestamp.now(),
      updatedAt: Timestamp.now(),
    }));
  });
}

describe('user profiles: create', () => {
  it('lets a signed-in user create their own profile', async () => {
    await assertSucceeds(setDoc(doc(user('u1'), 'users/u1'), profile()));
  });
  it('denies a signed-out create', async () => {
    await assertFails(setDoc(doc(anon(), 'users/u1'), profile()));
  });
  it('denies creating a profile for someone else', async () => {
    await assertFails(setDoc(doc(user('u2'), 'users/u1'), profile()));
  });
  it('denies any role other than user', async () => {
    await assertFails(setDoc(doc(user('u1'), 'users/u1'), profile({ role: 'admin' })));
  });
  it('denies an inactive profile and unknown fields', async () => {
    await assertFails(setDoc(doc(user('u1'), 'users/u1'), profile({ active: false })));
    await assertFails(setDoc(doc(user('u1'), 'users/u1'), profile({ isAdmin: true })));
  });
  it('denies too many skills', async () => {
    const skills = Array.from({ length: 51 }, (_, i) => `s${i}`);
    await assertFails(setDoc(doc(user('u1'), 'users/u1'), profile({ skills })));
  });
});

describe('user profiles: read', () => {
  it('lets the owner and an admin read, but not others', async () => {
    await seedProfile();
    await assertSucceeds(getDoc(doc(user('u1'), 'users/u1')));
    await assertSucceeds(getDoc(doc(admin(), 'users/u1')));
    await assertFails(getDoc(doc(user('u2'), 'users/u1')));
    await assertFails(getDoc(doc(anon(), 'users/u1')));
  });
  it('lets a user check for their own missing profile', async () => {
    await assertSucceeds(getDoc(doc(user('u9'), 'users/u9')));
  });
});

describe('user profiles: update and delete', () => {
  it('lets the owner change ordinary fields', async () => {
    await seedProfile();
    await assertSucceeds(
      updateDoc(doc(user('u1'), 'users/u1'), {
        name: 'Asha K',
        phone: '98765',
        skills: ['Flutter', 'Dart'],
        updatedAt: serverTimestamp(),
      }),
    );
  });
  it('denies changing role, active, email or createdAt', async () => {
    await seedProfile();
    const ref = doc(user('u1'), 'users/u1');
    await assertFails(updateDoc(ref, { role: 'admin', updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { active: false, updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { email: 'other@example.com', updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { createdAt: Timestamp.now(), updatedAt: serverTimestamp() }));
  });
  it('denies another user, and an update without a fresh updatedAt', async () => {
    await seedProfile();
    await assertFails(updateDoc(doc(user('u2'), 'users/u1'), { name: 'Hacker', updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(doc(user('u1'), 'users/u1'), { name: 'No timestamp' }));
  });
  it('denies deleting a profile', async () => {
    await seedProfile();
    await assertFails(deleteDoc(doc(user('u1'), 'users/u1')));
    await assertFails(deleteDoc(doc(admin(), 'users/u1')));
  });
});
describe('registration race', () => {
  it('denies overwriting an existing profile with a new create time', async () => {
    await seedProfile();
    await assertFails(setDoc(doc(user('u1'), 'users/u1'), profile({ name: 'Overwrite' })));
  });
  it('lets the owner set their name on a profile the app created first', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'users/u1'), profile({
        name: '',
        createdAt: Timestamp.now(),
        updatedAt: Timestamp.now(),
      }));
    });
    await assertSucceeds(
      updateDoc(doc(user('u1'), 'users/u1'), { name: 'Asha Kumar', updatedAt: serverTimestamp() }),
    );
  });
});