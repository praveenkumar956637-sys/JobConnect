import { readFileSync } from 'node:fs';
import { cert, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';

const [keyPath, email, action = 'grant'] = process.argv.slice(2);

if (!keyPath || !email || !['grant', 'revoke'].includes(action)) {
  console.error('Usage: node set_admin.mjs <service-account-key.json> <email> [grant|revoke]');
  process.exit(1);
}

try {
  const key = JSON.parse(readFileSync(keyPath, 'utf8'));
  initializeApp({ credential: cert(key) });

  const auth = getAuth();
  const user = await auth.getUserByEmail(email);

  const claims = { ...(user.customClaims ?? {}) };
  if (action === 'grant') {
    claims.admin = true;
  } else {
    delete claims.admin;
  }
  await auth.setCustomUserClaims(user.uid, claims);

  console.log(`${action === 'grant' ? 'Granted' : 'Revoked'} admin for ${email} (uid ${user.uid}).`);
  console.log('The user must sign out and sign in again, or restart the app, to receive the change.');
} catch (error) {
  console.error('Failed:', error.message);
  process.exit(1);
}