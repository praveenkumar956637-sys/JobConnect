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

const feedback = (o = {}) => ({
  uid: 'u1',
  email: 'asha@example.com',
  name: 'Asha Kumar',
  category: 'suggestion',
  message: 'Please add dark mode to the app.',
  status: 'new',
  createdAt: serverTimestamp(),
  ...o,
});

before(async () => {
  // Own project name: test files run at the same time and must not share data.
  env = await initializeTestEnvironment({
    projectId: 'demo-jobconnect-feedback',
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

async function seed() {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'feedback/f1'), feedback({ createdAt: Timestamp.now() }));
  });
}

describe('feedback: create', () => {
  it('lets a signed-in user send feedback as themselves', async () => {
    await assertSucceeds(setDoc(doc(user('u1'), 'feedback/f1'), feedback()));
  });
  it('denies signed-out and someone else’s uid', async () => {
    await assertFails(setDoc(doc(anon(), 'feedback/f1'), feedback()));
    await assertFails(setDoc(doc(user('u2'), 'feedback/f1'), feedback()));
  });
  it('denies an unknown category, a short or a huge message', async () => {
    await assertFails(setDoc(doc(user('u1'), 'feedback/f1'), feedback({ category: 'spam' })));
    await assertFails(setDoc(doc(user('u1'), 'feedback/f1'), feedback({ message: 'short' })));
    await assertFails(setDoc(doc(user('u1'), 'feedback/f1'), feedback({ message: 'x'.repeat(2001) })));
  });
  it('denies a status other than new, extra fields and a fake time', async () => {
    await assertFails(setDoc(doc(user('u1'), 'feedback/f1'), feedback({ status: 'reviewed' })));
    await assertFails(setDoc(doc(user('u1'), 'feedback/f1'), feedback({ isAdmin: true })));
    await assertFails(setDoc(doc(user('u1'), 'feedback/f1'), feedback({ createdAt: Timestamp.now() })));
  });
});

describe('feedback: read, update, delete', () => {
  it('lets only an admin read feedback', async () => {
    await seed();
    await assertSucceeds(getDoc(doc(admin(), 'feedback/f1')));
    await assertFails(getDoc(doc(user('u1'), 'feedback/f1')));
    await assertFails(getDoc(doc(anon(), 'feedback/f1')));
  });
  it('lets an admin mark it reviewed, but change nothing else', async () => {
    await seed();
    await assertSucceeds(updateDoc(doc(admin(), 'feedback/f1'), { status: 'reviewed' }));
    await assertFails(updateDoc(doc(admin(), 'feedback/f1'), { message: 'Changed text here.' }));
    await assertFails(updateDoc(doc(admin(), 'feedback/f1'), { status: 'deleted' }));
  });
  it('denies users editing and anyone deleting', async () => {
    await seed();
    await assertFails(updateDoc(doc(user('u1'), 'feedback/f1'), { status: 'reviewed' }));
    await assertFails(deleteDoc(doc(user('u1'), 'feedback/f1')));
    await assertFails(deleteDoc(doc(admin(), 'feedback/f1')));
  });
});