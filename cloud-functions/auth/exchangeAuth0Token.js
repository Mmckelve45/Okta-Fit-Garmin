const functions = require("firebase-functions");
const admin = require("firebase-admin");

const AUTH0_DOMAIN = process.env.AUTH0_DOMAIN || "mattmckelvey.us.auth0.com";
const AUTH0_AUDIENCE = process.env.AUTH0_AUDIENCE || "https://oktafit-api/";

/**
 * Validates an Auth0 access token and returns a Firebase custom token.
 *
 * POST with Authorization: Bearer <auth0_access_token>
 * Returns { "token": "<firebase_custom_token>" }
 */
exports.exchangeAuth0Token = functions.https.onRequest(async (req, res) => {
  // CORS headers
  res.set("Access-Control-Allow-Origin", "*");
  res.set("Access-Control-Allow-Methods", "POST, OPTIONS");
  res.set("Access-Control-Allow-Headers", "Authorization, Content-Type");

  if (req.method === "OPTIONS") {
    return res.status(204).send("");
  }

  if (req.method !== "POST") {
    return res.status(405).json({ error: "Method not allowed" });
  }

  const authHeader = req.headers.authorization;
  if (!authHeader || !authHeader.startsWith("Bearer ")) {
    return res.status(401).json({ error: "Missing or invalid Authorization header" });
  }

  const accessToken = authHeader.split("Bearer ")[1];

  try {
    // Validate the Auth0 access token using JWKS
    const { createRemoteJWKSet, jwtVerify } = await import("jose");
    const JWKS = createRemoteJWKSet(
      new URL(`https://${AUTH0_DOMAIN}/.well-known/jwks.json`)
    );

    const { payload } = await jwtVerify(accessToken, JWKS, {
      issuer: `https://${AUTH0_DOMAIN}/`,
      audience: AUTH0_AUDIENCE,
    });

    const auth0Sub = payload.sub;
    if (!auth0Sub) {
      return res.status(401).json({ error: "Token missing sub claim" });
    }

    // Derive a Firebase-safe UID from the Auth0 sub
    // Auth0 sub format: "auth0|abc123" or "google-oauth2|abc123"
    const firebaseUid = auth0Sub.replace(/\|/g, "_");

    const firestore = admin.firestore();
    const firebaseAuth = admin.auth();

    // Create or update Firebase Auth user
    try {
      await firebaseAuth.updateUser(firebaseUid, {
        ...(payload.email && { email: payload.email }),
        ...(payload.email && { emailVerified: payload.email_verified || false }),
      });
    } catch (e) {
      if (e.code === "auth/user-not-found") {
        await firebaseAuth.createUser({
          uid: firebaseUid,
          ...(payload.email && { email: payload.email }),
          ...(payload.email && { emailVerified: payload.email_verified || false }),
        });
      } else {
        throw e;
      }
    }

    // Update Firestore user document with Auth0 metadata
    const userRef = firestore.collection("users").doc(firebaseUid);
    const userSnap = await userRef.get();

    if (userSnap.exists) {
      // Existing user — just update login metadata
      await userRef.set(
        {
          auth0_sub: auth0Sub,
          ...(payload.email && { email: payload.email }),
          last_login: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true }
      );
    } else {
      // New user — initialize with default values
      await userRef.set({
        auth0_sub: auth0Sub,
        ...(payload.email && { email: payload.email }),
        uid: firebaseUid,
        role: "member",
        subscription: "Free",
        coins: 150,
        trophies: 0,
        created_time: admin.firestore.FieldValue.serverTimestamp(),
        last_login: admin.firestore.FieldValue.serverTimestamp(),
      });
    }

    // Generate Firebase custom token
    const customToken = await firebaseAuth.createCustomToken(firebaseUid);

    return res.status(200).json({ token: customToken });
  } catch (error) {
    console.error("Token exchange error:", error);

    if (error.code === "ERR_JWT_EXPIRED") {
      return res.status(401).json({ error: "Token expired" });
    }
    if (error.code === "ERR_JWT_CLAIM_VALIDATION_FAILED" || error.code === "ERR_JWS_SIGNATURE_VERIFICATION_FAILED") {
      return res.status(401).json({ error: "Invalid token" });
    }

    return res.status(500).json({ error: "Internal server error" });
  }
});
