import { readFileSync } from 'node:fs';
import { test, before, after, beforeEach } from 'node:test';
import {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} from '@firebase/rules-unit-testing';
import { doc, getDoc, setDoc, deleteDoc, serverTimestamp } from 'firebase/firestore';

const dataset = JSON.parse(
  readFileSync('assets/data/real_companies.json', 'utf8'),
).companies;

let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-jobconnect-companies',
    firestore: { rules: readFileSync('firestore.rules', 'utf8') },
  });
});

after(async () => {
  await env.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
});

const admin = () => env.authenticatedContext('admin1', { admin: true }).firestore();
const user = () => env.authenticatedContext('user1').firestore();

// Exactly what the app writes for a real company.
function payload(c, extra = {}) {
  return {
    name: c.name,
    industry: c.industry,
    location: c.location,
    description: c.description,
    website: c.website,
    careersUrl: c.careersUrl,
    logoUrl: c.logoUrl ?? null,
    isDemo: false,
    verificationStatus: 'pending',
    published: false,
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
    ...extra,
  };
}

async function seed(id, data) {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'companies', id), data);
  });
}

test('an admin can save all 20 real companies exactly as the app writes them', async () => {
  const db = admin();
  for (const c of dataset) {
    await assertSucceeds(setDoc(doc(db, 'companies', c.id), payload(c)));
  }
});

test('an admin can save a company with no careers link', async () => {
  const p = payload(dataset[0]);
  delete p.careersUrl;
  await assertSucceeds(setDoc(doc(admin(), 'companies', 'real_x'), p));
});

test('a careers link must be https', async () => {
  await assertFails(
    setDoc(doc(admin(), 'companies', 'real_x'),
      payload(dataset[0], { careersUrl: 'http://example.com/jobs' })),
  );
  await assertFails(
    setDoc(doc(admin(), 'companies', 'real_x'),
      payload(dataset[0], { careersUrl: 'javascript:alert(1)' })),
  );
});

test('a careers link cannot be longer than 300 characters', async () => {
  await assertFails(
    setDoc(doc(admin(), 'companies', 'real_x'),
      payload(dataset[0], { careersUrl: 'https://example.com/' + 'a'.repeat(300) })),
  );
});

test('unknown fields are still rejected', async () => {
  await assertFails(
    setDoc(doc(admin(), 'companies', 'real_x'),
      payload(dataset[0], { somethingElse: 'x' })),
  );
});

test('a normal user cannot add, change or delete companies', async () => {
  await seed('real_x', { ...payload(dataset[0], { published: true, createdAt: new Date(), updatedAt: new Date() }) });
  await assertFails(setDoc(doc(user(), 'companies', 'real_new'), payload(dataset[0])));
  await assertFails(deleteDoc(doc(user(), 'companies', 'real_x')));
});

test('a normal user can read only published companies', async () => {
  const base = { createdAt: new Date(), updatedAt: new Date() };
  await seed('pub', payload(dataset[0], { published: true, ...base }));
  await seed('hidden', payload(dataset[1], { published: false, ...base }));
  await assertSucceeds(getDoc(doc(user(), 'companies', 'pub')));
  await assertFails(getDoc(doc(user(), 'companies', 'hidden')));
});

test('an admin can delete a demo company', async () => {
  await seed('demo_c001', payload(dataset[0], { isDemo: true, createdAt: new Date(), updatedAt: new Date() }));
  await assertSucceeds(deleteDoc(doc(admin(), 'companies', 'demo_c001')));
});