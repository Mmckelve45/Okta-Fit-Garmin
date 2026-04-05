const functions = require("firebase-functions");
const admin = require("firebase-admin");
const { sendVerificationEmail } = require("./sesClient");

const EMAIL_REGEX = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const CODE_EXPIRY_MS = 5 * 60 * 1000; // 5 minutes
const RATE_LIMIT_WINDOW_MS = 60 * 1000; // 1 minute
const RATE_LIMIT_MAX_REQUESTS = 5; // max 5 requests per email per minute

function generateCode() {
  return String(Math.floor(100000 + Math.random() * 900000));
}

/**
 * POST { email }
 * → { status: "existing" }
 * → { status: "denied" }
 * → { status: "verification_sent" }
 * → { status: "pending", expiresAt }
 * → { status: "rate_limited" }
 */
exports.checkEmail = functions.https.onRequest(async (req, res) => {
  res.set("Access-Control-Allow-Origin", "*");
  res.set("Access-Control-Allow-Methods", "POST, OPTIONS");
  res.set("Access-Control-Allow-Headers", "Content-Type");

  if (req.method === "OPTIONS") return res.status(204).send("");
  if (req.method !== "POST") return res.status(405).json({ error: "Method not allowed" });

  const { email } = req.body || {};
  if (!email || !EMAIL_REGEX.test(email)) {
    return res.status(400).json({ error: "Invalid email" });
  }

  const normalizedEmail = email.trim().toLowerCase();

  try {
    const firestore = admin.firestore();

    // Rate limit per email: max 5 requests per minute
    const rateLimitRef = firestore.collection("email_rate_limits").doc(normalizedEmail);
    const rateLimitDoc = await rateLimitRef.get();
    const now = Date.now();

    if (rateLimitDoc.exists) {
      const data = rateLimitDoc.data();
      const windowStart = data.windowStart?.toDate?.()?.getTime() || 0;

      if (now - windowStart < RATE_LIMIT_WINDOW_MS) {
        if ((data.count || 0) >= RATE_LIMIT_MAX_REQUESTS) {
          return res.status(429).json({ status: "rate_limited" });
        }
        await rateLimitRef.update({
          count: admin.firestore.FieldValue.increment(1),
        });
      } else {
        // Window expired — reset
        await rateLimitRef.set({
          windowStart: admin.firestore.Timestamp.fromMillis(now),
          count: 1,
        });
      }
    } else {
      await rateLimitRef.set({
        windowStart: admin.firestore.Timestamp.fromMillis(now),
        count: 1,
      });
    }

    // Check if user already exists in Firestore (by email field on users collection)
    const usersSnapshot = await firestore
      .collection("users")
      .where("email", "==", normalizedEmail)
      .limit(1)
      .get();

    if (!usersSnapshot.empty) {
      return res.status(200).json({ status: "existing" });
    }

    // Block personal/free email providers — require work emails
    const BLOCKED_DOMAINS = [
      "gmail.com", "googlemail.com",
      "yahoo.com", "yahoo.co.uk", "yahoo.ca", "yahoo.com.au",
      "outlook.com", "hotmail.com", "hotmail.co.uk", "live.com", "msn.com",
      "aol.com",
      "icloud.com", "me.com", "mac.com",
      "protonmail.com", "proton.me", "pm.me",
      "zoho.com", "zohomail.com",
      "yandex.com", "yandex.ru",
      "mail.com", "email.com",
      "gmx.com", "gmx.net",
      "fastmail.com",
      "tutanota.com", "tuta.io",
      "hey.com",
      "mailinator.com", "guerrillamail.com", "tempmail.com", // disposable
    ];
    const ALLOWED_EMAILS = ["kelvers@kelverstudios.com"];
    const emailDomain = normalizedEmail.split("@")[1];
    if (BLOCKED_DOMAINS.includes(emailDomain) && !ALLOWED_EMAILS.includes(normalizedEmail)) {
      return res.status(200).json({ status: "denied" });
    }

    // Check for existing non-expired verification
    const docRef = firestore.collection("email_verifications").doc(normalizedEmail);
    const doc = await docRef.get();

    if (doc.exists) {
      const data = doc.data();
      const expiresAt = data.expiresAt?.toDate?.() || new Date(data.expiresAt);
      if (expiresAt > new Date() && !data.verified) {
        return res.status(200).json({
          status: "pending",
          expiresAt: expiresAt.toISOString(),
        });
      }
    }

    // Generate code, write to Firestore, send email
    const code = generateCode();
    const expiresAt = new Date(now + CODE_EXPIRY_MS);

    await docRef.set({
      code,
      email: normalizedEmail,
      expiresAt: admin.firestore.Timestamp.fromDate(expiresAt),
      attempts: 0,
      verified: false,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    await sendVerificationEmail(normalizedEmail, code);

    return res.status(200).json({ status: "verification_sent" });
  } catch (error) {
    console.error("checkEmail error:", error);
    return res.status(500).json({ error: "Internal server error" });
  }
});
