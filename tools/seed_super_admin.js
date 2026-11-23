/**
 * Creates the single super_admin account if none exists yet.
 * Safe to run several times: if a live super_admin already exists, nothing happens.
 * Leftovers whose Auth account was deleted by hand are cleaned up automatically.
 *
 * Required environment variables:
 *   GOOGLE_APPLICATION_CREDENTIALS  path to the service account JSON key
 *   SUPER_ADMIN_EMAIL
 *   SUPER_ADMIN_PASSWORD            at least 12 characters
 * Optional:
 *   SUPER_ADMIN_NAME                defaults to "Super Admin"
 */
const { initializeApp, applicationDefault } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');

// Must match the values of the UserRole enum in lib/models/user_role.dart
const ROLES = {
  traveler: 'traveler',
  admin: 'admin',
  superAdmin: 'super_admin',
  destinationProvider: 'destination_provider',
};

const email = process.env.SUPER_ADMIN_EMAIL;
const password = process.env.SUPER_ADMIN_PASSWORD;
const name = process.env.SUPER_ADMIN_NAME || 'Super Admin';

if (!process.env.GOOGLE_APPLICATION_CREDENTIALS) {
  console.error('Set GOOGLE_APPLICATION_CREDENTIALS to the path of your service account key.');
  process.exit(1);
}
if (!email || !password) {
  console.error('Set SUPER_ADMIN_EMAIL and SUPER_ADMIN_PASSWORD first.');
  process.exit(1);
}
if (password.length < 12) {
  console.error('Use a password of at least 12 characters.');
  process.exit(1);
}

initializeApp({ credential: applicationDefault() });
const auth = getAuth();
const db = getFirestore();

// Lock document: guarantees there can never be two super admins,
// even if the script is run twice at the same time.
const lockRef = db.collection('meta').doc('superAdmin');

async function accountExists(uid) {
  try {
    await auth.getUser(uid);
    return true;
  } catch (e) {
    if (e.code === 'auth/user-not-found') return false;
    throw e;
  }
}

async function main() {
  const [lock, existing] = await Promise.all([
    lockRef.get(),
    db.collection('users').where('role', '==', ROLES.superAdmin).limit(2).get(),
  ]);

  // 1. Ignore (and clean up) leftovers whose Auth account no longer exists
  let lockActive = lock.exists;
  if (lockActive && !(await accountExists(lock.data().uid))) {
    console.log('Removing a stale lock (its account no longer exists).');
    await lockRef.delete();
    lockActive = false;
  }

  const liveAdmins = [];
  for (const doc of existing.docs) {
    if (await accountExists(doc.id)) {
      liveAdmins.push(doc);
    } else {
      console.log(`Removing a stale profile (${doc.id}): its account no longer exists.`);
      await doc.ref.delete();
    }
  }

  // 2. Is there still a live super admin?
  if (liveAdmins.length > 1) {
    console.warn(
      'WARNING: more than one super_admin found. Nothing was changed, please review manually.'
    );
    return;
  }
  if (lockActive || liveAdmins.length === 1) {
    const who =
      liveAdmins.length === 1 ? liveAdmins[0].data().email : lock.data().email;
    console.log(`A super_admin already exists (${who}). Nothing to do.`);
    return;
  }

  // 3. None exists: make sure the email is not already used by another account
  try {
    await auth.getUserByEmail(email);
    console.error(
      `An account with ${email} already exists and is not a super_admin.\n` +
        'Choose another email, or delete that account first.'
    );
    process.exit(1);
  } catch (e) {
    if (e.code !== 'auth/user-not-found') throw e;
  }

  // 4. Create the Auth account
  const user = await auth.createUser({
    email,
    password,
    displayName: name,
    emailVerified: true,
  });

  try {
    // 5. Custom claim, read by the Firestore Security Rules
    await auth.setCustomUserClaims(user.uid, { role: ROLES.superAdmin });

    // 6. Write the lock and the profile together.
    //    batch.create() fails if the lock already exists.
    const batch = db.batch();
    batch.create(lockRef, {
      uid: user.uid,
      email,
      createdAt: FieldValue.serverTimestamp(),
    });
    batch.set(db.collection('users').doc(user.uid), {
      uid: user.uid,
      name,
      email,
      photoUrl: '',
      preferredLanguage: 'en',
      themeMode: 'light',
      role: ROLES.superAdmin,
      createdAt: FieldValue.serverTimestamp(),
    });
    await batch.commit();

    console.log(`super_admin created: ${email} (uid ${user.uid})`);
  } catch (err) {
    // Roll back so we never leave a half-created account behind
    await auth.deleteUser(user.uid).catch(() => {});
    throw err;
  }
}

main()
  .then(() => process.exit(0))
  .catch((err) => {
    console.error('Seeding failed:', err.message);
    process.exit(1);
  });