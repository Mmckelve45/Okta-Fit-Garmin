const axios = require("axios");
const { firestore } = require("./firestore");
const { TokenVaultAuthorizerBase, getAccessTokenFromTokenVault, SUBJECT_TOKEN_TYPES } = require("@auth0/ai/TokenVault");
const { MemoryStore } = require("@auth0/ai/stores");

const GARMIN_TOKEN_URL = "https://diauth.garmin.com/di-oauth2-service/oauth/token";
const GARMIN_AUTHORIZE_URL = "https://connect.garmin.com/oauth2Confirm";
const GARMIN_USER_ID_URL = "https://apis.garmin.com/wellness-api/rest/user/id";

const GARMIN_CLIENT_ID = process.env.GARMIN_CLIENT_ID;
const GARMIN_CLIENT_SECRET = process.env.GARMIN_CLIENT_SECRET;

// Auth0 Token Vault config (Custom API Client, app_type: resource_server)
const AUTH0_DOMAIN = process.env.AUTH0_DOMAIN || "mattmckelvey.us.auth0.com";
const AUTH0_TV_CLIENT_ID = process.env.AUTH0_TV_CLIENT_ID;
const AUTH0_TV_CLIENT_SECRET = process.env.AUTH0_TV_CLIENT_SECRET;
const GARMIN_CONNECTION_NAME = "Garmin";

// ── Auth0 AI SDK: Token Vault authorizer for Garmin ──
// Uses @auth0/ai to handle federated token exchange automatically.
// The SDK manages the grant_type, subject_token_type, and requested_token_type URNs.
const tokenVaultStore = new MemoryStore();

let garminTokenVaultExchange = null;

function getTokenVaultExchange() {
  if (garminTokenVaultExchange) return garminTokenVaultExchange;
  if (!AUTH0_TV_CLIENT_ID || !AUTH0_TV_CLIENT_SECRET) return null;

  const authorizer = new TokenVaultAuthorizerBase(
    {
      domain: AUTH0_DOMAIN,
      clientId: AUTH0_TV_CLIENT_ID,
      clientSecret: AUTH0_TV_CLIENT_SECRET,
    },
    {
      connection: GARMIN_CONNECTION_NAME,
      scopes: [],
      accessToken: (userAccessToken) => userAccessToken,
      subjectTokenType: SUBJECT_TOKEN_TYPES.SUBJECT_TYPE_ACCESS_TOKEN,
      store: tokenVaultStore,
    }
  );

  // protect() wraps a function with Token Vault credential resolution.
  // The wrapped function receives the same args and can call getAccessTokenFromTokenVault().
  garminTokenVaultExchange = authorizer.protect(
    (userAccessToken) => ({ userId: "garmin-tv-exchange" }),
    () => getAccessTokenFromTokenVault()
  );

  return garminTokenVaultExchange;
}

// Refresh access token 10 minutes before actual expiry
const EXPIRY_BUFFER_MS = 600 * 1000;

/**
 * Build the Garmin OAuth 2.0 authorization URL with PKCE parameters.
 */
function buildAuthorizeUrl({ codeChallenge, state, redirectUri }) {
  const params = new URLSearchParams({
    response_type: "code",
    client_id: GARMIN_CLIENT_ID,
    code_challenge: codeChallenge,
    code_challenge_method: "S256",
  });
  if (redirectUri) params.set("redirect_uri", redirectUri);
  if (state) params.set("state", state);
  return `${GARMIN_AUTHORIZE_URL}?${params.toString()}`;
}

/**
 * Exchange an authorization code for access + refresh tokens.
 */
async function exchangeCodeForTokens({ code, codeVerifier, redirectUri }) {
  const params = new URLSearchParams({
    grant_type: "authorization_code",
    client_id: GARMIN_CLIENT_ID,
    client_secret: GARMIN_CLIENT_SECRET,
    code,
    code_verifier: codeVerifier,
  });
  if (redirectUri) params.set("redirect_uri", redirectUri);

  const { data } = await axios.post(GARMIN_TOKEN_URL, params.toString(), {
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
  });

  return {
    accessToken: data.access_token,
    refreshToken: data.refresh_token,
    expiresIn: data.expires_in,
    refreshTokenExpiresIn: data.refresh_token_expires_in,
    scope: data.scope,
    tokenType: data.token_type,
  };
}

/**
 * Refresh an access token using a refresh token.
 */
async function refreshAccessToken(refreshToken) {
  const params = new URLSearchParams({
    grant_type: "refresh_token",
    client_id: GARMIN_CLIENT_ID,
    client_secret: GARMIN_CLIENT_SECRET,
    refresh_token: refreshToken,
  });

  const { data } = await axios.post(GARMIN_TOKEN_URL, params.toString(), {
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
  });

  return {
    accessToken: data.access_token,
    refreshToken: data.refresh_token,
    expiresIn: data.expires_in,
    refreshTokenExpiresIn: data.refresh_token_expires_in,
  };
}

/**
 * Store Garmin tokens in Firestore under users/{uid}/user_integrations/garmin.
 */
async function storeTokens(firebaseUid, tokens, garminUserId) {
  const docRef = firestore
    .collection("users")
    .doc(firebaseUid)
    .collection("user_integrations")
    .doc("garmin");

  await docRef.set(
    {
      type: "garmin",
      provider: "garmin",
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
      expiresAt: new Date(Date.now() + tokens.expiresIn * 1000).toISOString(),
      refreshTokenExpiresAt: new Date(
        Date.now() + tokens.refreshTokenExpiresIn * 1000
      ).toISOString(),
      connected: true,
      lastSync: null,
      ...(garminUserId ? { garminUserId } : {}),
      updatedAt: new Date().toISOString(),
    },
    { merge: true }
  );
}

/**
 * Get a valid Garmin access token for a user.
 * Primary path: Auth0 Token Vault (federated connection token exchange).
 * Fallback: Firestore-stored tokens with auto-refresh.
 * Returns null if user has no Garmin integration.
 */
async function getGarminToken(firebaseUid, auth0Sub, userAccessToken) {
  const docRef = firestore
    .collection("users")
    .doc(firebaseUid)
    .collection("user_integrations")
    .doc("garmin");

  const doc = await docRef.get();
  if (!doc.exists || !doc.data().connected) {
    return null;
  }

  const data = doc.data();

  // ── Token Vault path (Auth0 AI SDK) ──
  // Uses @auth0/ai TokenVaultAuthorizerBase for federated token exchange.
  // The SDK handles the grant_type URNs and token exchange protocol automatically.
  if (data.tokenVault && userAccessToken) {
    const exchange = getTokenVaultExchange();
    if (exchange) {
      console.log(`[Garmin] Retrieving token from Token Vault via @auth0/ai for user ${firebaseUid}`);
      try {
        const garminAccessToken = await exchange(userAccessToken);
        console.log(`[Garmin] Token Vault exchange successful for user ${firebaseUid}`);
        return garminAccessToken;
      } catch (error) {
        console.error(
          "[Garmin] Token Vault exchange failed, falling back to Firestore:",
          error.message || error
        );
        // Fall through to Firestore path
      }
    }
  }

  // ── Firestore fallback path ──
  // Used for direct OAuth connections or when Token Vault fails.
  if (!data.accessToken) {
    console.error(`[Garmin] No access token available for user ${firebaseUid}`);
    return null;
  }

  const now = Date.now();
  const expiresAt = new Date(data.expiresAt).getTime();

  // Token is still valid
  if (now < expiresAt - EXPIRY_BUFFER_MS) {
    return data.accessToken;
  }

  // Check if refresh token has expired
  const refreshExpiresAt = new Date(data.refreshTokenExpiresAt).getTime();
  if (now >= refreshExpiresAt) {
    await docRef.update({ connected: false });
    throw new Error("GARMIN_REFRESH_EXPIRED");
  }

  // Refresh the access token
  console.log(`[Garmin] Refreshing access token for user ${firebaseUid}`);
  const refreshed = await refreshAccessToken(data.refreshToken);
  await storeTokens(firebaseUid, refreshed, data.garminUserId);

  return refreshed.accessToken;
}

/**
 * Fetch the Garmin API User ID using an access token.
 */
async function fetchGarminUserId(accessToken) {
  const { data } = await axios.get(GARMIN_USER_ID_URL, {
    headers: { Authorization: `Bearer ${accessToken}` },
  });
  return data.userId;
}

/**
 * Check if a user has a connected Garmin integration.
 */
async function isGarminConnected(firebaseUid) {
  const doc = await firestore
    .collection("users")
    .doc(firebaseUid)
    .collection("user_integrations")
    .doc("garmin")
    .get();

  return doc.exists && doc.data()?.connected === true;
}

/**
 * Disconnect a user's Garmin integration.
 */
async function disconnectGarmin(firebaseUid) {
  const docRef = firestore
    .collection("users")
    .doc(firebaseUid)
    .collection("user_integrations")
    .doc("garmin");

  await docRef.update({
    connected: false,
    accessToken: null,
    refreshToken: null,
    expiresAt: null,
    refreshTokenExpiresAt: null,
    connectedAccountId: null,
    tokenVault: false,
    updatedAt: new Date().toISOString(),
  });
}

module.exports = {
  buildAuthorizeUrl,
  exchangeCodeForTokens,
  refreshAccessToken,
  storeTokens,
  getGarminToken,
  fetchGarminUserId,
  isGarminConnected,
  disconnectGarmin,
  GARMIN_AUTHORIZE_URL,
  GARMIN_TOKEN_URL,
};
