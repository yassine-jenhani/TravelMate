/**
 * Creates the single super_admin account if none exists yet.
 * Safe to run several times: if a super_admin already exists, nothing happens.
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

async function main() {
  // 1. Is there already a super admin? (lock document OR any user with the role)
  const [lock, existing] = await Promise.all([
    lockRef.get(),
    db.collection('users').where('role', '==', ROLES.superAdmin).limit(2).get(),
  ]);

  if (existing.size > 1) {
    console.warn(
      'WARNING: more than one super_admin found. Nothing was changed, please review manually.'
    );
    return;
  }
  if (lock.exists || existing.size === 1) {
    const who = existing.size === 1 ? existing.docs[0].data().email : lock.data().email;
    console.log(`A super_admin already exists (${who}). Nothing to do.`);
    return;
  }

  // 2. None exists: make sure the email is not already used by another account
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

  // 3. Create the Auth account
  const user = await auth.createUser({
    email,
    password,
    displayName: name,
    emailVerified: true,
  });

  try {
    // 4. Custom claim, read by the Firestore Security Rules
    await auth.setCustomUserClaims(user.uid, { role: ROLES.superAdmin });

    // 5. Write the lock and the profile together.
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