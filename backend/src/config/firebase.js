const fs = require('fs');
const path = require('path');
const admin = require('firebase-admin');
const config = require('./env');

let initialized = false;

function initFirebase() {
  if (initialized || admin.apps.length > 0) {
    initialized = true;
    return admin;
  }

  try {
    let serviceAccount = null;

    if (config.firebaseServiceAccountJson) {
      serviceAccount = JSON.parse(config.firebaseServiceAccountJson);
    } else if (config.firebaseServiceAccountPath) {
      const resolvedPath = path.resolve(
        process.cwd(),
        config.firebaseServiceAccountPath
      );
      if (fs.existsSync(resolvedPath)) {
        serviceAccount = JSON.parse(fs.readFileSync(resolvedPath, 'utf8'));
      }
    }

    if (serviceAccount) {
      admin.initializeApp({
        credential: admin.credential.cert(serviceAccount),
      });
      initialized = true;
      console.log('Firebase Admin SDK initialized.');
    } else {
      console.warn(
        'Firebase Admin SDK credentials not found. Running without live Firebase verification/FCM.'
      );
    }
  } catch (err) {
    console.error('Failed to initialize Firebase Admin SDK:', err.message);
  }

  return admin;
}

function isFirebaseReady() {
  return admin.apps.length > 0;
}

module.exports = {
  admin,
  initFirebase,
  isFirebaseReady,
};
