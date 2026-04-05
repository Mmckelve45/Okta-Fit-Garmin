const functions = require("firebase-functions");
const admin = require("firebase-admin");

const MAX_ATTEMPTS = 5;

/**
 * POST { email, code }
 * → { status: "verified" }
 * → { status: "invalid", attemptsRemaining }
 * → { status: "locked" }
 * → { status: "expired" }
 */
exports.verifyEmailCode = functions.https.onRequest(async (req, res) => {
  res.set("Access-Control-Allow-Origin", "*");
  res.set("Access-Control-Allow-Methods", "POST, OPTIONS");
  res.set("Access-Control-Allow-Headers", "Content-Type");

  if (req.method === "OPTIONS") return res.status(204).send("");
  if (req.method !== "POST") return res.status(405).json({ error: "Method not allowed" });

  const { email, code } = req.body || {};
  if (!email || !code) {
    return res.status(400).json({ error: "Missing email or code" });
  }

  const normalizedEmail = email.trim().toLowerCase();

  try {
    const firestore = admin.firestore();
    const docRef = firestore.collection("email_verifications").doc(normalizedEmail);
    const doc = await docRef.get();

    if (!doc.exists) {
      return res.status(200).json({ status: "expired" });
    }

    const data = doc.data();

    // Check expiry
    const expiresAt = data.expiresAt?.toDate?.() || new Date(data.expiresAt);
    if (expiresAt <= new Date()) {
      return res.status(200).json({ status: "expired" });
    }

    // Check locked
    if (data.attempts >= MAX_ATTEMPTS) {
      return res.status(200).json({ status: "locked" });
    }

    // Check code
    if (data.code !== code.trim()) {
      const newAttempts = (data.attempts || 0) + 1;
      await docRef.update({ attempts: newAttempts });

      if (newAttempts >= MAX_ATTEMPTS) {
        return res.status(200).json({ status: "locked" });
      }

      return res.status(200).json({
        status: "invalid",
        attemptsRemaining: MAX_ATTEMPTS - newAttempts,
      });
    }

    // Code matches — mark verified
    await docRef.update({
      verified: true,
      verifiedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    return res.status(200).json({ status: "verified" });
  } catch (error) {
    console.error("verifyEmailCode error:", error);
    return res.status(500).json({ error: "Internal server error" });
  }
});
