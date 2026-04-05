// firebase/agent-api/src/fga/fgaClient.js
// FGA client singleton for agent-api. Used by checkPermission.js.
// Same env var names as firebase/functions/fga/fgaClient.js — single M2M client shared between both projects.
// NEVER re-initialize per-request — SDK caches M2M token internally.
const { OpenFgaClient, CredentialsMethod } = require('@openfga/sdk');

let _client = null;

// Validate required env vars on startup
const REQUIRED_FGA_VARS = [
  'FGA_API_URL',
  'FGA_STORE_ID',
  'FGA_MODEL_ID',
  'FGA_API_TOKEN_ISSUER',
  'FGA_API_AUDIENCE',
  'FGA_CLIENT_ID',
  'FGA_CLIENT_SECRET',
];

for (const v of REQUIRED_FGA_VARS) {
  if (!process.env[v]) {
    console.warn(`[FGA] WARNING: Missing env var ${v} — FGA checks will fail`);
  }
}

function getFgaClient() {
  if (!_client) {
    console.log('[FGA] Initializing OpenFGA client');
    _client = new OpenFgaClient({
      apiUrl: process.env.FGA_API_URL,
      storeId: process.env.FGA_STORE_ID,
      authorizationModelId: process.env.FGA_MODEL_ID,
      credentials: {
        method: CredentialsMethod.ClientCredentials,
        config: {
          apiTokenIssuer: process.env.FGA_API_TOKEN_ISSUER,
          apiAudience: process.env.FGA_API_AUDIENCE,
          clientId: process.env.FGA_CLIENT_ID,
          clientSecret: process.env.FGA_CLIENT_SECRET,
        },
      },
    });
  }
  return _client;
}

module.exports = { getFgaClient };
