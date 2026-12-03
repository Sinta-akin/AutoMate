const admin = require('firebase-admin');

/**
 * Initializes Firebase Admin SDK (Firestore + Auth + Storage).
 *
 * If Firebase environment variables are not provided yet (for example,
 * during local frontend/backend development without a service account),
 * this exports `isFirebaseReady = false` so the repository can fall back
 * cleanly to an in-memory store instead of crashing on startup.
 */
let db = null;
let auth = null;
let bucket = null;
let isFirebaseReady = false;

function initFirebase() {
  if (admin.apps.length > 0) {
    isFirebaseReady = true;
    db = admin.firestore();
    auth = admin.auth();
    bucket = admin.storage().bucket();
    return;
  }

  const projectId = process.env.FIREBASE_PROJECT_ID;
  const clientEmail = process.env.FIREBASE_CLIENT_EMAIL;
  const privateKey = process.env.FIREBASE_PRIVATE_KEY;
  const storageBucket =
    process.env.FIREBASE_STORAGE_BUCKET ||
    (projectId ? `${projectId}.appspot.com` : undefined);

  // Support Firebase Local Emulator Suite if FIRESTORE_EMULATOR_HOST is set
  if (process.env.FIRESTORE_EMULATOR_HOST && projectId) {
    admin.initializeApp({ projectId, storageBucket });
    db = admin.firestore();
    auth = admin.auth();
    bucket = storageBucket ? admin.storage().bucket() : null;
    isFirebaseReady = true;
    console.log(`[Firebase] Connected to local emulator for project: ${projectId}`);
    return;
  }

  // Standard service-account initialization
  if (projectId && clientEmail && privateKey) {
    admin.initializeApp({
      credential: admin.credential.cert({
        projectId,
        clientEmail,
        // Replace escaped newlines from .env strings
        privateKey: privateKey.replace(/\\n/g, '\n'),
      }),
      storageBucket,
    });

    db = admin.firestore();
    auth = admin.auth();
    bucket = admin.storage().bucket();
    isFirebaseReady = true;
    console.log(`[Firebase] Connected to project: ${projectId}`);
  } else {
    console.warn(
      '[Firebase] Credentials not found in .env. Running with in-memory fallback store.'
    );
  }
}

initFirebase();

module.exports = {
  admin,
  getDb: () => db,
  getAuth: () => auth,
  getBucket: () => bucket,
  isFirebaseReady: () => isFirebaseReady,
};
