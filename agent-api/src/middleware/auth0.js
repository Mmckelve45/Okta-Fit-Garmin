const { createRemoteJWKSet, jwtVerify } = require("jose");

const AUTH0_DOMAIN = process.env.AUTH0_DOMAIN || "mattmckelvey.us.auth0.com";
const AUTH0_AUDIENCE = process.env.AUTH0_AUDIENCE || "https://oktafit-api/";

// Cache JWKS to avoid re-fetching on every request
const JWKS = createRemoteJWKSet(
  new URL(`https://${AUTH0_DOMAIN}/.well-known/jwks.json`)
);

// TODO: Auth0 Fine-Grained Authorization (FGA) — add permission checks per route
// once FGA is configured. Will require an Auth0 M2M application (client ID + secret)
// to call the FGA API for relationship-based access control.

// TODO: Auth0 Token Vault — when integrating third-party APIs (e.g., Strava, Garmin),
// use Token Vault to securely store and refresh external OAuth tokens. Will also
// require an Auth0 M2M application for Token Vault management API calls.

/**
 * Express middleware that verifies Auth0 access tokens via JWKS.
 * Sets req.user with { auth0Sub, firebaseUid, email } on success.
 */
async function auth0Middleware(req, res, next) {
  const authHeader = req.headers.authorization;
  if (!authHeader || !authHeader.startsWith("Bearer ")) {
    return res.status(401).json({ error: "Missing or invalid Authorization header" });
  }

  const token = authHeader.split("Bearer ")[1];

  try {
    const { payload } = await jwtVerify(token, JWKS, {
      issuer: `https://${AUTH0_DOMAIN}/`,
      audience: AUTH0_AUDIENCE,
    });

    const auth0Sub = payload.sub;
    if (!auth0Sub) {
      return res.status(401).json({ error: "Token missing sub claim" });
    }

    // Same UID derivation as exchangeAuth0Token.js
    const firebaseUid = auth0Sub.replace(/\|/g, "_");

    req.user = {
      auth0Sub,
      firebaseUid,
      email: payload.email || null,
    };

    next();
  } catch (error) {
    console.error("Auth0 token verification failed:", error.code || error.message);

    if (error.code === "ERR_JWT_EXPIRED") {
      return res.status(401).json({ error: "Token expired" });
    }
    if (
      error.code === "ERR_JWT_CLAIM_VALIDATION_FAILED" ||
      error.code === "ERR_JWS_SIGNATURE_VERIFICATION_FAILED"
    ) {
      return res.status(401).json({ error: "Invalid token" });
    }

    return res.status(401).json({ error: "Authentication failed" });
  }
}

module.exports = { auth0Middleware };
