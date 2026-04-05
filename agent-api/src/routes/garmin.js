const express = require("express");
const axios = require("axios");
const { auth0Middleware } = require("../middleware/auth0");
const { firestore } = require("../utils/firestore");
const {
  generateCodeVerifier,
  generateCodeChallenge,
  generateState,
} = require("../utils/garmin-pkce");
const {
  buildAuthorizeUrl,
  exchangeCodeForTokens,
  storeTokens,
  getGarminToken,
  fetchGarminUserId,
  isGarminConnected,
  disconnectGarmin,
} = require("../utils/garmin-oauth");
const {
  getUserPermissions,
  deleteUserRegistration,
  pushWorkout,
  mapWorkoutToGarmin,
} = require("../utils/garmin-api");

const router = express.Router();

const CALLBACK_URL =
  process.env.GARMIN_CALLBACK_URL ||
  "https://oktafit-agent-api-880798327549.us-central1.run.app/api/garmin/callback";
const APP_DEEP_LINK_SUCCESS = "com.oktafit.app://garmin/success";
const APP_DEEP_LINK_ERROR = "com.oktafit.app://garmin/error";

/**
 * Send an HTML page that attempts a deep link redirect and shows a fallback message.
 * Handles the case where in-app browsers can't process custom URL schemes.
 */
function sendDeepLinkPage(res, { deepLink, title, message, isError = false }) {
  const color = isError ? "#e53e3e" : "#38a169";
  const icon = isError ? "&#10060;" : "&#10004;";
  res.setHeader("Content-Type", "text/html");
  res.send(`<!DOCTYPE html>
<html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>${title}</title>
<style>
  body{font-family:-apple-system,system-ui,sans-serif;display:flex;align-items:center;justify-content:center;min-height:100vh;margin:0;background:#1a1a2e;color:#fff}
  .card{text-align:center;padding:40px 24px;max-width:340px}
  .icon{font-size:48px;margin-bottom:16px}
  h2{margin:0 0 8px;color:${color}}
  p{color:#a0aec0;margin:0 0 16px;line-height:1.5}
  .hint{color:#4a5568;font-size:13px;margin-top:16px}
</style>
</head><body>
<div class="card">
  <div class="icon">${icon}</div>
  <h2>${title}</h2>
  <p>${message}</p>
  <p class="hint">If you are not redirected automatically, you can swipe back to return to OktaFit.</p>
</div>
<script>
  setTimeout(function(){ window.location.href = "${deepLink}"; }, 500);
</script>
</body></html>`);
}

const AUTH0_DOMAIN = process.env.AUTH0_DOMAIN || "mattmckelvey.us.auth0.com";
const AUTH0_CLIENT_ID = process.env.AUTH0_CLIENT_ID;
const AUTH0_CLIENT_SECRET = process.env.AUTH0_CLIENT_SECRET;
const CONNECT_CALLBACK_URL =
  process.env.GARMIN_CONNECT_CALLBACK_URL ||
  "https://oktafit-agent-api-880798327549.us-central1.run.app/api/garmin/connect-callback";
const GARMIN_CONNECTION_NAME = "Garmin";

// ── GET /api/garmin/status ──
// Check if the authenticated user has a connected Garmin account.
router.get("/status", auth0Middleware, async (req, res) => {
  try {
    const connected = await isGarminConnected(req.user.firebaseUid);
    return res.json({ connected });
  } catch (error) {
    console.error("[Garmin] Status check failed:", error.message);
    return res.status(500).json({ error: "Failed to check Garmin status" });
  }
});

// ── POST /api/garmin/authorize-url ──
// Returns the Garmin authorize URL (for Flutter — can't set headers with url_launcher).
router.post("/authorize-url", auth0Middleware, async (req, res) => {
  try {
    const { firebaseUid } = req.user;

    const codeVerifier = generateCodeVerifier();
    const codeChallenge = generateCodeChallenge(codeVerifier);
    const state = generateState();

    await firestore
      .collection("garmin_oauth_states")
      .doc(state)
      .set({
        firebaseUid,
        codeVerifier,
        createdAt: new Date().toISOString(),
        expiresAt: new Date(Date.now() + 10 * 60 * 1000).toISOString(),
      });

    const authorizeUrl = buildAuthorizeUrl({
      codeChallenge,
      state,
      redirectUri: CALLBACK_URL,
    });

    return res.json({ authorizeUrl });
  } catch (error) {
    console.error("[Garmin] Authorize URL generation failed:", error.message);
    return res.status(500).json({ error: "Failed to generate authorize URL" });
  }
});

// ── GET /api/garmin/authorize ──
// Initiate Garmin OAuth 2.0 PKCE flow.
// Generates PKCE pair, stores state in Firestore, redirects to Garmin.
router.get("/authorize", auth0Middleware, async (req, res) => {
  try {
    const { firebaseUid } = req.user;

    const codeVerifier = generateCodeVerifier();
    const codeChallenge = generateCodeChallenge(codeVerifier);
    const state = generateState();

    // Store PKCE state in Firestore (expires in 10 minutes)
    await firestore
      .collection("garmin_oauth_states")
      .doc(state)
      .set({
        firebaseUid,
        codeVerifier,
        createdAt: new Date().toISOString(),
        expiresAt: new Date(Date.now() + 10 * 60 * 1000).toISOString(),
      });

    const authorizeUrl = buildAuthorizeUrl({
      codeChallenge,
      state,
      redirectUri: CALLBACK_URL,
    });

    return res.redirect(authorizeUrl);
  } catch (error) {
    console.error("[Garmin] Authorize failed:", error.message);
    return res.redirect(`${APP_DEEP_LINK_ERROR}?reason=authorize_failed`);
  }
});

// ── GET /api/garmin/callback ──
// Garmin redirects here after user consent. Exchanges code for tokens.
// No auth0Middleware — this is called by Garmin's redirect, not the app.
router.get("/callback", async (req, res) => {
  const { code, state } = req.query;

  if (!code || !state) {
    console.error("[Garmin] Callback missing code or state");
    return sendDeepLinkPage(res, {
      deepLink: `${APP_DEEP_LINK_ERROR}?reason=missing_params`,
      title: "Connection Error",
      message: "Something went wrong. Please try connecting again from the app.",
      isError: true,
    });
  }

  try {
    // Retrieve and validate PKCE state
    const stateDoc = await firestore
      .collection("garmin_oauth_states")
      .doc(state)
      .get();

    if (!stateDoc.exists) {
      console.error("[Garmin] Invalid or expired state parameter");
      return res.redirect(`${APP_DEEP_LINK_ERROR}?reason=invalid_state`);
    }

    const stateData = stateDoc.data();
    const now = new Date();
    if (new Date(stateData.expiresAt) < now) {
      await stateDoc.ref.delete();
      console.error("[Garmin] State parameter expired");
      return res.redirect(`${APP_DEEP_LINK_ERROR}?reason=state_expired`);
    }

    const { firebaseUid, codeVerifier } = stateData;

    // Exchange authorization code for tokens
    const tokens = await exchangeCodeForTokens({
      code,
      codeVerifier,
      redirectUri: CALLBACK_URL,
    });

    // Fetch Garmin User ID for persistent identification
    const garminUserId = await fetchGarminUserId(tokens.accessToken);

    // Store tokens in Firestore
    await storeTokens(firebaseUid, tokens, garminUserId);

    // Clean up state document
    await stateDoc.ref.delete();

    console.log(
      `[Garmin] Successfully connected user ${firebaseUid}, garminUserId=${garminUserId}`
    );

    return sendDeepLinkPage(res, {
      deepLink: APP_DEEP_LINK_SUCCESS,
      title: "Garmin Connected!",
      message: "Your Garmin account is now connected via Auth0 Token Vault. You can close this window and return to OktaFit.",
    });
  } catch (error) {
    console.error("[Garmin] Callback token exchange failed:", error.message);
    // Clean up state on failure
    if (state) {
      await firestore
        .collection("garmin_oauth_states")
        .doc(state)
        .delete()
        .catch(() => {});
    }
    return res.redirect(`${APP_DEEP_LINK_ERROR}?reason=token_exchange_failed`);
  }
});

// ── GET /api/garmin/test-push ──
// Test endpoint — sends hardcoded minimal workout to Garmin to debug format.
router.get("/test-push", auth0Middleware, async (req, res) => {
  const { firebaseUid, auth0Sub } = req.user;
  try {
    const garminToken = await getGarminToken(firebaseUid, auth0Sub);
    if (!garminToken) {
      return res.status(400).json({ error: "Not connected" });
    }

    // Try multiple formats to find what Garmin accepts
    const testPayload = {
      workoutName: "Test Workout",
      sport: "STRENGTH_TRAINING",
      workoutSegments: [
        {
          segmentOrder: 1,
          sportType: {
            sportTypeKey: "strength_training",
          },
          workoutSteps: [
            {
              type: "ExecutableStepDTO",
              stepOrder: 1,
              stepType: {
                stepTypeKey: "interval",
              },
              endCondition: {
                conditionTypeKey: "iterations",
              },
              endConditionValue: 10,
            },
          ],
        },
      ],
    };

    console.log("[Garmin] Test payload:", JSON.stringify(testPayload));

    const { data } = await axios.post(
      "https://apis.garmin.com/workoutportal/workout",
      testPayload,
      {
        headers: {
          Authorization: `Bearer ${garminToken}`,
          "Content-Type": "application/json",
        },
      }
    );
    return res.json({ success: true, data });
  } catch (error) {
    console.error("[Garmin] Test push error:", error.response?.status, JSON.stringify(error.response?.data));
    return res.json({
      success: false,
      status: error.response?.status,
      error: error.response?.data,
      url: "https://apis.garmin.com/workoutportal/workout",
    });
  }
});

// ── POST /api/garmin/push-workout ──
// Push an OktaFit workout to Garmin Connect via Training API.
router.post("/push-workout", auth0Middleware, async (req, res) => {
  const { firebaseUid, auth0Sub } = req.user;
  const workout = req.body.workout;

  if (!workout) {
    return res.status(400).json({ error: "Missing workout in request body" });
  }

  try {
    // Get a valid Garmin token (Token Vault or legacy Firestore)
    const userAccessToken = req.headers.authorization?.split("Bearer ")[1];
    const garminToken = await getGarminToken(firebaseUid, auth0Sub, userAccessToken);
    if (!garminToken) {
      return res.status(400).json({
        error: "Garmin not connected",
        code: "GARMIN_NOT_CONNECTED",
      });
    }

    // Map OktaFit workout to Garmin format
    const garminWorkout = mapWorkoutToGarmin(workout);

    console.log("[Garmin] Mapped workout:", JSON.stringify(garminWorkout));
    console.log("[Garmin] Segment steps count:", garminWorkout.workoutSegments?.[0]?.workoutSteps?.length);
    console.log("[Garmin] Inner steps:", JSON.stringify(garminWorkout.workoutSegments?.[0]?.workoutSteps?.[0]?.workoutSteps?.length));

    // Push to Garmin Training API
    const result = await pushWorkout(garminToken, garminWorkout);

    // Update last sync timestamp
    await firestore
      .collection("users")
      .doc(firebaseUid)
      .collection("user_integrations")
      .doc("garmin")
      .update({ lastSync: new Date().toISOString() });

    console.log(
      `[Garmin] Workout pushed for user ${firebaseUid}: ${workout.title || "untitled"}`
    );

    return res.json({
      success: true,
      garminWorkoutId: result?.workoutId || null,
      message: "Workout pushed to Garmin Connect",
    });
  } catch (error) {
    console.error("[Garmin] Push workout failed:", error.message);
    console.error("[Garmin] Push workout error details:", JSON.stringify(error.response?.data || {}));

    if (error.message === "GARMIN_REFRESH_EXPIRED") {
      return res.status(401).json({
        error: "Garmin session expired. Please reconnect your Garmin account.",
        code: "GARMIN_REFRESH_EXPIRED",
      });
    }

    if (error.response?.status === 401) {
      return res.status(401).json({
        error: "Garmin authentication failed. Please reconnect.",
        code: "GARMIN_AUTH_FAILED",
      });
    }

    return res.status(500).json({ error: "Failed to push workout to Garmin" });
  }
});

// ── DELETE /api/garmin/disconnect ──
// Disconnect the user's Garmin account.
router.delete("/disconnect", auth0Middleware, async (req, res) => {
  const { firebaseUid, auth0Sub } = req.user;

  try {
    // Try to call Garmin deregistration API
    const userAccessToken = req.headers.authorization?.split("Bearer ")[1];
    const garminToken = await getGarminToken(firebaseUid, auth0Sub, userAccessToken);
    if (garminToken) {
      try {
        await deleteUserRegistration(garminToken);
      } catch (deregError) {
        // Deregistration may fail if token is already invalid — that's OK
        console.warn(
          "[Garmin] Deregistration API call failed (non-fatal):",
          deregError.message
        );
      }
    }

    // Clear local integration data
    await disconnectGarmin(firebaseUid);

    console.log(`[Garmin] Disconnected user ${firebaseUid}`);
    return res.json({ success: true, message: "Garmin disconnected" });
  } catch (error) {
    console.error("[Garmin] Disconnect failed:", error.message);
    return res.status(500).json({ error: "Failed to disconnect Garmin" });
  }
});

// ── POST /api/garmin/connect-account ──
// Initiates Auth0 Connected Accounts flow for Garmin via Token Vault.
// Accepts the user's Auth0 refresh token, exchanges for My Account API token,
// then starts the connected accounts linking flow.
router.post("/connect-account", auth0Middleware, async (req, res) => {
  const { firebaseUid } = req.user;
  const { refreshToken } = req.body;

  if (!refreshToken) {
    return res.status(400).json({ error: "Missing refreshToken in request body" });
  }

  try {
    // Exchange refresh token for My Account API access token
    // Native app is a public client — no client_secret needed
    const tokenPayload = {
      grant_type: "refresh_token",
      client_id: AUTH0_CLIENT_ID,
      refresh_token: refreshToken,
      audience: `https://${AUTH0_DOMAIN}/me/`,
      scope: "openid profile offline_access create:me:connected_accounts read:me:connected_accounts delete:me:connected_accounts",
    };
    if (AUTH0_CLIENT_SECRET) {
      tokenPayload.client_secret = AUTH0_CLIENT_SECRET;
    }
    const tokenResponse = await axios.post(
      `https://${AUTH0_DOMAIN}/oauth/token`,
      tokenPayload,
      { headers: { "Content-Type": "application/json" } }
    );

    const myAccountToken = tokenResponse.data.access_token;

    // Initiate the connected accounts flow
    const connectResponse = await axios.post(
      `https://${AUTH0_DOMAIN}/me/v1/connected-accounts/connect`,
      {
        connection: GARMIN_CONNECTION_NAME,
        redirect_uri: CONNECT_CALLBACK_URL,
        state: firebaseUid, // Pass firebaseUid so we can update Firestore on callback
      },
      {
        headers: {
          Authorization: `Bearer ${myAccountToken}`,
          "Content-Type": "application/json",
        },
      }
    );

    const { auth_session, connect_uri, connect_params, expires_in } =
      connectResponse.data;

    // Store auth_session + token temporarily for the callback to complete the flow
    await firestore
      .collection("garmin_connect_sessions")
      .doc(firebaseUid)
      .set({
        authSession: auth_session,
        myAccountToken,
        createdAt: new Date().toISOString(),
        expiresAt: new Date(
          Date.now() + (expires_in || 300) * 1000
        ).toISOString(),
      });

    // Build the URL the user should be redirected to
    const connectUrl = `${connect_uri}?ticket=${connect_params.ticket}`;

    console.log(
      `[Garmin] Connected Accounts flow initiated for user ${firebaseUid}`
    );

    return res.json({ connectUrl });
  } catch (error) {
    console.error(
      "[Garmin] Connect account failed:",
      error.response?.data || error.message
    );
    return res.status(500).json({
      error: "Failed to initiate Garmin connection",
      details: error.response?.data?.message || error.message,
    });
  }
});

// ── GET /api/garmin/connect-callback ──
// Auth0 redirects here after user completes Garmin consent in Connected Accounts flow.
// No auth middleware — this is a browser redirect from Auth0.
router.get("/connect-callback", async (req, res) => {
  const { connect_code, state: firebaseUid, error: authError } = req.query;

  if (authError) {
    console.error("[Garmin] Connect callback error:", authError);
    return sendDeepLinkPage(res, {
      deepLink: `${APP_DEEP_LINK_ERROR}?reason=connect_denied`,
      title: "Connection Denied",
      message: "Garmin access was denied. Please try again from the app.",
      isError: true,
    });
  }

  if (!connect_code || !firebaseUid) {
    console.error("[Garmin] Connect callback missing connect_code or state");
    return sendDeepLinkPage(res, {
      deepLink: `${APP_DEEP_LINK_ERROR}?reason=missing_params`,
      title: "Connection Error",
      message: "Something went wrong. Please try connecting again from the app.",
      isError: true,
    });
  }

  try {
    // Retrieve stored session
    const sessionDoc = await firestore
      .collection("garmin_connect_sessions")
      .doc(firebaseUid)
      .get();

    if (!sessionDoc.exists) {
      console.error("[Garmin] No connect session found for user");
      return sendDeepLinkPage(res, {
      deepLink: `${APP_DEEP_LINK_ERROR}?reason=session_not_found`,
      title: "Session Expired",
      message: "Your session expired. Please try connecting again from the app.",
      isError: true,
    });
    }

    const { authSession, myAccountToken, expiresAt } = sessionDoc.data();

    // Check expiry
    if (new Date(expiresAt) < new Date()) {
      await sessionDoc.ref.delete();
      return sendDeepLinkPage(res, {
      deepLink: `${APP_DEEP_LINK_ERROR}?reason=session_expired`,
      title: "Session Expired",
      message: "Your session expired. Please try connecting again from the app.",
      isError: true,
    });
    }

    // Complete the connected accounts flow
    const completeResponse = await axios.post(
      `https://${AUTH0_DOMAIN}/me/v1/connected-accounts/complete`,
      {
        auth_session: authSession,
        connect_code: connect_code,
        redirect_uri: CONNECT_CALLBACK_URL,
      },
      {
        headers: {
          Authorization: `Bearer ${myAccountToken}`,
          "Content-Type": "application/json",
        },
      }
    );

    console.log(
      `[Garmin] Connected account created for user ${firebaseUid}:`,
      completeResponse.data.id
    );

    // Retrieve Garmin tokens from Token Vault via My Account API
    let garminAccessToken = null;
    let garminRefreshToken = null;
    let garminExpiresIn = null;
    try {
      const accountsResp = await axios.get(
        `https://${AUTH0_DOMAIN}/me/v1/connected-accounts/accounts?connection=Garmin`,
        { headers: { Authorization: `Bearer ${myAccountToken}` } }
      );
      console.log("[Garmin] My Account accounts:", JSON.stringify(accountsResp.data));

      // Try to get tokens via My Account API
      const accountId = completeResponse.data.id;
      const tokensResp = await axios.get(
        `https://${AUTH0_DOMAIN}/me/v1/connected-accounts/accounts/${accountId}/tokens`,
        { headers: { Authorization: `Bearer ${myAccountToken}` } }
      );
      console.log("[Garmin] My Account tokens response:", JSON.stringify(tokensResp.data));
      garminAccessToken = tokensResp.data?.access_token;
      garminRefreshToken = tokensResp.data?.refresh_token;
      garminExpiresIn = tokensResp.data?.expires_in;
    } catch (tokenError) {
      console.warn("[Garmin] Could not retrieve tokens from My Account API:", tokenError.response?.status, tokenError.response?.data || tokenError.message);
    }

    // Fetch Garmin User ID if we got an access token
    let garminUserId = null;
    if (garminAccessToken) {
      try {
        garminUserId = await fetchGarminUserId(garminAccessToken);
      } catch (e) {
        console.warn("[Garmin] Could not fetch Garmin user ID:", e.message);
      }
    }

    // Update Firestore to track connection status + store tokens
    await firestore
      .collection("users")
      .doc(firebaseUid)
      .collection("user_integrations")
      .doc("garmin")
      .set(
        {
          type: "garmin",
          provider: "garmin",
          connected: true,
          connectedAccountId: completeResponse.data.id,
          tokenVault: true,
          ...(garminAccessToken ? { accessToken: garminAccessToken } : {}),
          ...(garminRefreshToken ? { refreshToken: garminRefreshToken } : {}),
          ...(garminExpiresIn ? { expiresAt: new Date(Date.now() + garminExpiresIn * 1000).toISOString() } : {}),
          ...(garminUserId ? { garminUserId } : {}),
          updatedAt: new Date().toISOString(),
        },
        { merge: true }
      );

    // Clean up session
    await sessionDoc.ref.delete();

    return sendDeepLinkPage(res, {
      deepLink: APP_DEEP_LINK_SUCCESS,
      title: "Garmin Connected!",
      message: "Your Garmin account is now connected via Auth0 Token Vault. You can close this window and return to OktaFit.",
    });
  } catch (error) {
    console.error(
      "[Garmin] Connect complete failed:",
      error.response?.data || error.message
    );
    // Clean up session on failure
    await firestore
      .collection("garmin_connect_sessions")
      .doc(firebaseUid)
      .delete()
      .catch(() => {});
    return sendDeepLinkPage(res, {
      deepLink: `${APP_DEEP_LINK_ERROR}?reason=complete_failed`,
      title: "Connection Failed",
      message: "Could not complete the Garmin connection. Please try again from the app.",
      isError: true,
    });
  }
});

module.exports = router;
