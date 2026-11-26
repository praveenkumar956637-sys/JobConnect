import { readFileSync } from 'node:fs';
import { test, before, after, beforeEach } from 'node:test';
import {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} from '@firebase/rules-unit-testing';
import { doc, getDoc, setDoc, serverTimestamp } from 'firebase/firestore';

let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-jobconnect-jobs',
    firestore: { rules: readFileSync('firestore.rules', 'utf8') },
  });
});

after(async () => {
  await env.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'companies', 'c1'), {
      name: 'TCS', industry: 'IT', location: 'Mumbai', description: 'x',
      isDemo: false, verificationStatus: 'verified', published: true,
      createdAt: new Date(), updatedAt: new Date(),
    });
  });
});

const admin = () => env.authenticatedContext('admin1', { admin: true }).firestore();
const user = () => env.authenticatedContext('user1').firestore();

// The shape the app writes (see Job.toMap + the repository timestamps).
const job = (extra = {}) => ({
  companyId: 'c1',
  title: 'Software Engineer',
  description: 'A real posting description that is long enough.',
  responsibilities: [],
  location: 'Chennai',
  workArrangement: 'onsite',
  employmentType: 'full_time',
  salaryMin: null,
  salaryMax: null,
  requiredSkills: ['Java'],
  experienceRequired: '0-2 years',
  status: 'published',
  isDemo: false,
  createdAt: serverTimestamp(),
  updatedAt: serverTimestamp(),
  ...extra,
});

test('an admin can save an imported job with an official link', async () => {
  await assertSucceeds(
    setDoc(doc(admin(), 'jobs', 'j1'),
      job({ applyUrl: 'https://www.tcs.com/careers/jobs/1', sourceVerified: true })),
  );
});

test('a job with no link still saves (existing behaviour)', async () => {
  await assertSucceeds(setDoc(doc(admin(), 'jobs', 'j2'), job()));
});

test('the job link must be https', async () => {
  await assertFails(setDoc(doc(admin(), 'jobs', 'j3'),
    job({ applyUrl: 'http://www.tcs.com/jobs/1' })));
  await assertFails(setDoc(doc(admin(), 'jobs', 'j4'),
    job({ applyUrl: 'javascript:alert(1)' })));
});

test('the job link cannot be longer than 500 characters', async () => {
  await assertFails(setDoc(doc(admin(), 'jobs', 'j5'),
    job({ applyUrl: 'https://example.com/' + 'a'.repeat(500) })));
});

test('sourceVerified must be true or false', async () => {
  await assertFails(setDoc(doc(admin(), 'jobs', 'j6'),
    job({ applyUrl: 'https://www.tcs.com/jobs/1', sourceVerified: 'yes' })));
});

test('unknown job fields are still rejected', async () => {
  await assertFails(setDoc(doc(admin(), 'jobs', 'j7'), job({ somethingElse: 1 })));
});

test('a normal user cannot add a job', async () => {
  await assertFails(setDoc(doc(user(), 'jobs', 'j8'),
    job({ applyUrl: 'https://www.tcs.com/jobs/1' })));
});

test('a user can read a published job but not a draft', async () => {
  const base = { createdAt: new Date(), updatedAt: new Date() };
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'jobs', 'pub'),
      { ...job({ applyUrl: 'https://www.tcs.com/jobs/1', sourceVerified: true }), ...base });
    await setDoc(doc(db, 'jobs', 'draft'), { ...job({ status: 'draft' }), ...base });
  });
  await assertSucceeds(getDoc(doc(user(), 'jobs', 'pub')));
  await assertFails(getDoc(doc(user(), 'jobs', 'draft')));
});