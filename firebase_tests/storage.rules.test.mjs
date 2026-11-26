import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, it } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import { deleteObject, ref, uploadBytes } from 'firebase/storage';

let env;

const anon = () => env.unauthenticatedContext().storage();
const user = () => env.authenticatedContext('u1').storage();
const admin = () => env.authenticatedContext('admin1', { admin: true }).storage();

const path = 'company_logos/c1/logo.png';
const bytes = (n = 10) => new Uint8Array(n);
const png = { contentType: 'image/png' };

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-jobconnect',
    storage: {
      rules: readFileSync(new URL('../storage.rules', import.meta.url), 'utf8'),
    },
  });
});

after(async () => {
  await env.cleanup();
});

beforeEach(async () => {
  await env.clearStorage();
});

describe('company logos', () => {
  it('denies uploads from signed-out users and normal users', async () => {
    await assertFails(uploadBytes(ref(anon(), path), bytes(), png));
    await assertFails(uploadBytes(ref(user(), path), bytes(), png));
  });
  it('lets an admin upload a small png', async () => {
    await assertSucceeds(uploadBytes(ref(admin(), path), bytes(), png));
  });
  it('denies non-image files and files of 2 MB or more', async () => {
    await assertFails(uploadBytes(ref(admin(), 'company_logos/c1/a.txt'), bytes(), { contentType: 'text/plain' }));
    await assertFails(uploadBytes(ref(admin(), path), bytes(2 * 1024 * 1024 + 1), png));
  });
  it('denies uploads outside company_logos', async () => {
    await assertFails(uploadBytes(ref(admin(), 'other/x.png'), bytes(), png));
  });
  it('lets only an admin delete a logo', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await uploadBytes(ref(ctx.storage(), path), bytes(), png);
    });
    await assertFails(deleteObject(ref(user(), path)));
    await assertSucceeds(deleteObject(ref(admin(), path)));
  });
});