const functions = require("firebase-functions");
const admin = require("firebase-admin");

const AUTH0_DOMAIN = process.env.AUTH0_DOMAIN || "mattmckelvey.us.auth0.com";
const AUTH0_AUDIENCE = process.env.AUTH0_AUDIENCE || "https://oktafit-api/";
const APPROVAL_WINDOW_MS = 5 * 60 * 1000; // 5 minutes

/**
 * Called by Auth0 pre-user-registration Action.
 * Protected by verifying an Auth0 M2M access token (same JWKS as exchangeAuth0Token).
 *
 * GET ?email={email}
 * Headers: Authorization: Bearer <m2m_access_token>
 * → { approved: true/false }
 */
exports.checkEmailApproval = functions.https.onRequest(async (req, res) => {
  res.set("Access-Control-Allow-Origin", "*");
  res.set("Access-Control-Allow-Methods", "GET, OPTIONS");
  res.set("Access-Control-Allow-Headers", "Authorization, Content-Type");

  if (req.method === "OPTIONS") return res.status(204).send("");
  if (req.method !== "GET") return res.status(405).json({ error: "Method not allowed" });

  // Verify M2M Bearer token
  const authHeader = req.headers.authorization;
  if (!authHeader || !authHeader.startsWith("Bearer ")) {
    return res.status(401).json({ error: "Missing or invalid Authorization header" });
  }

  const accessToken = authHeader.split("Bearer ")[1];

  try {
    const { createRemoteJWKSet, jwtVerify } = await import("jose");
    const JWKS = createRemoteJWKSet(
      new URL(`https://${AUTH0_DOMAIN}/.well-known/jwks.json`)
    );

    await jwtVerify(accessToken, JWKS, {
      issuer: `https://${AUTH0_DOMAIN}/`,
      audience: AUTH0_AUDIENCE,
    });
  } catch (error) {
    console.error("checkEmailApproval JWT verification failed:", error.code || error.message);
    return res.status(401).json({ error: "Invalid token" });
  }

  const email = req.query.email;
  if (!email) {
    return res.status(400).json({ error: "Missing email parameter" });
  }

  const normalizedEmail = email.trim().toLowerCase();

  try {
    const firestore = admin.firestore();
    const doc = await firestore.collection("email_verifications").doc(normalizedEmail).get();

    if (!doc.exists) {
      return res.status(200).json({ approved: false });
    }

    const data = doc.data();

    if (!data.verified || !data.verifiedAt) {
      return res.status(200).json({ approved: false });
    }

    // Check verifiedAt is within approval window
    const verifiedAt = data.verifiedAt?.toDate?.() || new Date(data.verifiedAt);
    const now = new Date();
    if (now.getTime() - verifiedAt.getTime() > APPROVAL_WINDOW_MS) {
      return res.status(200).json({ approved: false });
    }

    return res.status(200).json({ approved: true });
  } catch (error) {
    console.error("checkEmailApproval error:", error);
    return res.status(500).json({ error: "Internal server error" });
  }
});
