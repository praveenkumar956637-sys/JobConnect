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

const company = (o = {}) => ({
  name: 'Sample Company',
  industry: 'IT',
  location: 'Chennai',
  description: 'Demo company',
  isDemo: true,
  verificationStatus: 'unverified',
  published: true,
  createdAt: serverTimestamp(),
  updatedAt: serverTimestamp(),
  ...o,
});

const job = (o = {}) => ({
  companyId: 'c1',
  title: 'Flutter Developer (Sample)',
  description: 'Demo job',
  location: 'Chennai',
  workArrangement: 'hybrid',
  employmentType: 'full_time',
  requiredSkills: ['Flutter', 'Dart'],
  experienceRequired: '0-1 years',
  status: 'published',
  isDemo: true,
  createdAt: serverTimestamp(),
  updatedAt: serverTimestamp(),
  ...o,
});

const application = (uid, jobId = 'j1', o = {}) => ({
  jobId,
  companyId: 'c1',
  userId: uid,
  status: 'applied',
  appliedAt: serverTimestamp(),
  statusHistory: [{ status: 'applied', at: Timestamp.now() }],
  ...o,
});

const report = (uid, jobId = 'j1', o = {}) => ({
  jobId,
  reporterUid: uid,
  reason: 'scam',
  createdAt: serverTimestamp(),
  status: 'pending',
  ...o,
});

async function seed(fn) {
  await env.withSecurityRulesDisabled(async (ctx) => fn(ctx.firestore()));
}

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-jobconnect',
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
  await seed(async (db) => {
    await setDoc(doc(db, 'companies/c1'), company());
    await setDoc(doc(db, 'companies/c2'), company({ published: false }));
    await setDoc(doc(db, 'jobs/j1'), job());
    await setDoc(doc(db, 'jobs/j2'), job({ status: 'closed' }));
  });
});

describe('companies', () => {
  it('denies signed-out reads', async () => {
    await assertFails(getDoc(doc(anon(), 'companies/c1')));
  });
  it('lets a signed-in user read a published company', async () => {
    await assertSucceeds(getDoc(doc(user(), 'companies/c1')));
  });
  it('hides unpublished companies from users but not admins', async () => {
    await assertFails(getDoc(doc(user(), 'companies/c2')));
    await assertSucceeds(getDoc(doc(admin(), 'companies/c2')));
  });
  it('denies a user creating a company', async () => {
    await assertFails(setDoc(doc(user(), 'companies/new'), company()));
  });
  it('lets an admin create a valid company', async () => {
    await assertSucceeds(setDoc(doc(admin(), 'companies/new'), company()));
  });
  it('denies an admin creating an invalid company', async () => {
    await assertFails(setDoc(doc(admin(), 'companies/bad'), company({ name: '' })));
    await assertFails(setDoc(doc(admin(), 'companies/bad2'), company({ verificationStatus: 'official' })));
  });
  it('lets an admin update but not a user', async () => {
    const patch = { name: 'Renamed', updatedAt: serverTimestamp() };
    await assertSucceeds(updateDoc(doc(admin(), 'companies/c1'), patch));
    await assertFails(updateDoc(doc(user(), 'companies/c1'), patch));
  });
  it('denies a user deleting a company', async () => {
    await assertFails(deleteDoc(doc(user(), 'companies/c1')));
  });
});

describe('jobs', () => {
  it('shows published jobs to users, but not closed ones', async () => {
    await assertSucceeds(getDoc(doc(user(), 'jobs/j1')));
    await assertFails(getDoc(doc(user(), 'jobs/j2')));
  });
  it('denies a user creating a job, allows an admin', async () => {
    await assertFails(setDoc(doc(user(), 'jobs/j3'), job()));
    await assertSucceeds(setDoc(doc(admin(), 'jobs/j3'), job()));
  });
  it('denies a job for a company that does not exist', async () => {
    await assertFails(setDoc(doc(admin(), 'jobs/j4'), job({ companyId: 'missing' })));
  });
});

describe('applications', () => {
  it('lets a user apply to a published job with their own ID', async () => {
    await assertSucceeds(setDoc(doc(user('u1'), 'applications/u1_j1'), application('u1')));
  });
  it('denies applying as someone else', async () => {
    await assertFails(setDoc(doc(user('u2'), 'applications/u1_j1'), application('u1')));
  });
  it('denies applying to a closed job', async () => {
    await assertFails(setDoc(doc(user('u1'), 'applications/u1_j2'), application('u1', 'j2')));
  });
  it('denies a user choosing their own status', async () => {
    await assertFails(
      setDoc(doc(user('u1'), 'applications/u1_j1'), application('u1', 'j1', { status: 'offered' })),
    );
  });
  it('denies a duplicate application', async () => {
    await seed((db) => setDoc(doc(db, 'applications/u1_j1'), application('u1')));
    await assertFails(setDoc(doc(user('u1'), 'applications/u1_j1'), application('u1')));
  });
  it('lets owner and admin read, but not other users', async () => {
    await seed((db) => setDoc(doc(db, 'applications/u1_j1'), application('u1')));
    await assertSucceeds(getDoc(doc(user('u1'), 'applications/u1_j1')));
    await assertSucceeds(getDoc(doc(admin(), 'applications/u1_j1')));
    await assertFails(getDoc(doc(user('u2'), 'applications/u1_j1')));
  });
  it('denies a user changing their own status', async () => {
    await seed((db) => setDoc(doc(db, 'applications/u1_j1'), application('u1')));
    await assertFails(
      updateDoc(doc(user('u1'), 'applications/u1_j1'), { status: 'offered', updatedAt: serverTimestamp() }),
    );
  });
  it('lets an admin change status and history only', async () => {
    await seed((db) => setDoc(doc(db, 'applications/u1_j1'), application('u1')));
    const ref = doc(admin(), 'applications/u1_j1');
    await assertSucceeds(
      updateDoc(ref, {
        status: 'shortlisted',
        statusHistory: [
          { status: 'applied', at: Timestamp.now() },
          { status: 'shortlisted', at: Timestamp.now() },
        ],
        updatedAt: serverTimestamp(),
      }),
    );
    await assertFails(updateDoc(ref, { userId: 'someone-else' }));
    await assertFails(updateDoc(ref, { status: 'hired' }));
  });
});

describe('saved jobs', () => {
  it('lets a user save a job in their own list', async () => {
    await assertSucceeds(
      setDoc(doc(user('u1'), 'saved_jobs/u1/items/j1'), { jobId: 'j1', savedAt: serverTimestamp() }),
    );
  });
  it('denies writing or reading another user list', async () => {
    await assertFails(
      setDoc(doc(user('u2'), 'saved_jobs/u1/items/j1'), { jobId: 'j1', savedAt: serverTimestamp() }),
    );
    await seed((db) => setDoc(doc(db, 'saved_jobs/u1/items/j1'), { jobId: 'j1', savedAt: Timestamp.now() }));
    await assertFails(getDoc(doc(user('u2'), 'saved_jobs/u1/items/j1')));
    await assertSucceeds(getDoc(doc(user('u1'), 'saved_jobs/u1/items/j1')));
  });
});

describe('job reports', () => {
  it('lets a user report a real job once, as themselves', async () => {
    await assertSucceeds(setDoc(doc(user('u1'), 'job_reports/u1_j1'), report('u1')));
  });
  it('denies reporting as someone else, or with a bad reason', async () => {
    await assertFails(setDoc(doc(user('u2'), 'job_reports/u1_j1'), report('u1')));
    await assertFails(setDoc(doc(user('u1'), 'job_reports/u1_j1'), report('u1', 'j1', { reason: 'rude' })));
  });
  it('hides reports from users and lets admins resolve them', async () => {
    await seed((db) => setDoc(doc(db, 'job_reports/u1_j1'), report('u1')));
    await assertFails(getDoc(doc(user('u1'), 'job_reports/u1_j1')));
    await assertSucceeds(getDoc(doc(admin(), 'job_reports/u1_j1')));
    await assertFails(updateDoc(doc(user('u1'), 'job_reports/u1_j1'), { status: 'resolved' }));
    await assertSucceeds(updateDoc(doc(admin(), 'job_reports/u1_j1'), { status: 'resolved', moderationNote: 'ok' }));
  });
});

describe('default deny', () => {
  it('denies unknown collections to everyone, even admins', async () => {
    await assertFails(setDoc(doc(admin(), 'random/x'), { a: 1 }));
    await assertFails(getDoc(doc(user(), 'random/x')));
  });
});