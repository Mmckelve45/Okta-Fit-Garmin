const admin = require("firebase-admin");

// Initialize Firebase Admin (uses default credentials on Cloud Run)
if (!admin.apps.length) {
  admin.initializeApp();
}

const firestore = admin.firestore();

module.exports = { admin, firestore };
