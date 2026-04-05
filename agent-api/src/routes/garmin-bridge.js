const express = require("express");
const crypto = require("crypto");
const { firestore } = require("../utils/firestore");
const {
  generateCodeVerifier,
  generateCodeChallenge,
  generateState,
} = require("../utils/garmin-pkce");
const {
  exchangeCodeForTokens,
  refreshAccessToken,
} = require("../utils/garmin-oauth");

const router = express.Router();

const GARMIN_AUTHORIZE_URL = "https://connect.garmin.com/oauth2Confirm";
const GARMIN_CLIENT_ID = process.env.GARMIN_CLIENT_ID;
const BRIDGE_CALLBACK_URL =
  process.env.GARMIN_BRIDGE_CALLBACK_URL ||
  "https://oktafit-agent-api-880798327549.us-central1.run.app/garmin-bridge/callback";

// ── GET /garmin-bridge/authorize ──
// Auth0 redirects users here. We generate PKCE S256 and redirect to Garmin.
router.get("/authorize", async (req, res) => {
  const { redirect_uri, state, client_id, response_type, scope } = req.query;

  if (!redirect_uri || !state) {
    return res.status(400).json({ error: "Missing redirect_uri or state" });
  }

  try {
    const codeVerifier = generateCodeVerifier();
    const codeChallenge = generateCodeChallenge(codeVerifier);
    const garminState = generateState();

    // Store mapping so we can correlate Garmin's callback with Auth0's request
    await firestore
      .collection("garmin_bridge_states")
      .doc(garminState)
      .set({
        auth0State: state,
        auth0RedirectUri: redirect_uri,
        auth0ClientId: client_id || null,
        codeVerifier,
        createdAt: new Date().toISOString(),
        expiresAt: new Date(Date.now() + 10 * 60 * 1000).toISOString(),
      });

    // Build Garmin authorize URL with proper PKCE S256 params
    const params = new URLSearchParams({
      response_type: "code",
      client_id: GARMIN_CLIENT_ID,
      code_challenge: codeChallenge,
      code_challenge_method: "S256",
      redirect_uri: BRIDGE_CALLBACK_URL,
      state: garminState,
    });

    const garminUrl = `${GARMIN_AUTHORIZE_URL}?${params.toString()}`;
    console.log(`[GarminBridge] Redirecting to Garmin authorize`);
    return res.redirect(garminUrl);
  } catch (error) {
    console.error("[GarminBridge] Authorize failed:", error.message);
    return res.redirect(
      `${redirect_uri}?error=server_error&error_description=Bridge+authorize+failed&state=${state}`
    );
  }
});

// ── GET /garmin-bridge/callback ──
// Garmin redirects here after user consent. We exchange the code, generate
// a bridge code, and redirect back to Auth0's callback.
router.get("/callback", async (req, res) => {
  const { code, state, error: garminError } = req.query;

  if (!state) {
    console.error("[GarminBridge] Callback missing state");
    return res.status(400).send("Missing state parameter");
  }

  // Look up the stored bridge state
  const stateDoc = await firestore
    .collection("garmin_bridge_states")
    .doc(state)
    .get();

  if (!stateDoc.exists) {
    console.error("[GarminBridge] Invalid or expired bridge state");
    return res.status(400).send("Invalid or expired state");
  }

  const stateData = stateDoc.data();
  const { auth0RedirectUri, auth0State, codeVerifier } = stateData;

  // Clean up the bridge state
  await stateDoc.ref.delete();

  // Check for errors from Garmin
  if (garminError || !code) {
    console.error("[GarminBridge] Garmin returned error:", garminError);
    return res.redirect(
      `${auth0RedirectUri}?error=access_denied&error_description=User+denied+Garmin+access&state=${auth0State}`
    );
  }

  // Check expiry
  if (new Date(stateData.expiresAt) < new Date()) {
    console.error("[GarminBridge] Bridge state expired");
    return res.redirect(
      `${auth0RedirectUri}?error=server_error&error_description=State+expired&state=${auth0State}`
    );
  }

  try {
    // Exchange Garmin auth code for tokens using PKCE code_verifier
    const tokens = await exchangeCodeForTokens({
      code,
      codeVerifier,
      redirectUri: BRIDGE_CALLBACK_URL,
    });

    // Generate a temporary bridge code for Auth0 to exchange
    const bridgeCode = crypto.randomBytes(32).toString("hex");

    // Store the tokens temporarily (5-minute TTL)
    await firestore
      .collection("garmin_bridge_codes")
      .doc(bridgeCode)
      .set({
        accessToken: tokens.accessToken,
        refreshToken: tokens.refreshToken,
        expiresIn: tokens.expiresIn,
        refreshTokenExpiresIn: tokens.refreshTokenExpiresIn,
        scope: tokens.scope || "PARTNER_WRITE PARTNER_READ CONNECT_READ CONNECT_WRITE",
        tokenType: tokens.tokenType || "bearer",
        createdAt: new Date().toISOString(),
        expiresAt: new Date(Date.now() + 5 * 60 * 1000).toISOString(),
      });

    console.log(`[GarminBridge] Token exchange successful, redirecting to Auth0`);

    // Redirect back to Auth0 with our bridge code
    return res.redirect(
      `${auth0RedirectUri}?code=${bridgeCode}&state=${auth0State}`
    );
  } catch (error) {
    console.error("[GarminBridge] Token exchange failed:", error.message);
    return res.redirect(
      `${auth0RedirectUri}?error=server_error&error_description=Token+exchange+failed&state=${auth0State}`
    );
  }
});

// ── POST /garmin-bridge/token ──
// Auth0 calls this to exchange our bridge code for tokens, or to refresh.
router.post("/token", express.urlencoded({ extended: false }), async (req, res) => {
  const { grant_type, code, refresh_token, client_id, client_secret } = req.body;

  if (grant_type === "authorization_code") {
    if (!code) {
      return res.status(400).json({ error: "invalid_request", error_description: "Missing code" });
    }

    try {
      const codeDoc = await firestore
        .collection("garmin_bridge_codes")
        .doc(code)
        .get();

      if (!codeDoc.exists) {
        return res.status(400).json({ error: "invalid_grant", error_description: "Invalid or expired code" });
      }

      const tokenData = codeDoc.data();

      // Check expiry
      if (new Date(tokenData.expiresAt) < new Date()) {
        await codeDoc.ref.delete();
        return res.status(400).json({ error: "invalid_grant", error_description: "Code expired" });
      }

      // Delete the bridge code (one-time use)
      await codeDoc.ref.delete();

      // Return tokens in standard OAuth 2.0 format
      return res.json({
        access_token: tokenData.accessToken,
        refresh_token: tokenData.refreshToken,
        expires_in: tokenData.expiresIn,
        refresh_token_expires_in: tokenData.refreshTokenExpiresIn,
        token_type: tokenData.tokenType,
        scope: tokenData.scope,
      });
    } catch (error) {
      console.error("[GarminBridge] Code exchange failed:", error.message);
      return res.status(500).json({ error: "server_error", error_description: "Token exchange failed" });
    }
  }

  if (grant_type === "refresh_token") {
    if (!refresh_token) {
      return res.status(400).json({ error: "invalid_request", error_description: "Missing refresh_token" });
    }

    try {
      // Call Garmin's real refresh endpoint
      const refreshed = await refreshAccessToken(refresh_token);

      return res.json({
        access_token: refreshed.accessToken,
        refresh_token: refreshed.refreshToken,
        expires_in: refreshed.expiresIn,
        refresh_token_expires_in: refreshed.refreshTokenExpiresIn,
        token_type: "bearer",
        scope: "PARTNER_WRITE PARTNER_READ CONNECT_READ CONNECT_WRITE",
      });
    } catch (error) {
      console.error("[GarminBridge] Refresh failed:", error.message);
      return res.status(400).json({ error: "invalid_grant", error_description: "Refresh token expired or invalid" });
    }
  }

  return res.status(400).json({ error: "unsupported_grant_type" });
});

module.exports = router;
