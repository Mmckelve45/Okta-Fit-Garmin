# OktaFit — AI Fitness Agents Powered by Auth0

OktaFit is an AI-powered fitness platform for Camelback CrossFit that uses Auth0 to secure every layer of its AI agent architecture — from user authentication with passkeys, to fine-grained data access control, to secure third-party API integration via Token Vault.

## Auth0 Features Used

| Feature | What it does in OktaFit | Key files |
|---------|------------------------|-----------|
| **Universal Login + Passkeys** | Passwordless login via Face ID / Touch ID. New users get `screen_hint=signup`, existing users get identifier-first login. | `flutter-app/lib/auth/auth0_service.dart`, `flutter-app/lib/components/auth/login_form/` |
| **Token Vault** | Securely stores and exchanges Garmin OAuth tokens. Uses `@auth0/ai` SDK's `TokenVaultAuthorizerBase` for federated token exchange. | `agent-api/src/utils/garmin-oauth.js` |
| **Connected Accounts** | Users connect their Garmin account through Auth0's Connected Accounts flow. Custom OAuth bridge proxy translates Auth0's standard OAuth2 into Garmin's mandatory PKCE S256. | `agent-api/src/routes/garmin.js` (connect-account, connect-callback), `agent-api/src/routes/garmin-bridge.js` |
| **Fine-Grained Authorization (FGA)** | Per-data-type health permissions (steps, sleep, heart rate, workouts). Users toggle which data the AI agent can access. OpenFGA checks are fail-closed. | `agent-api/src/fga/checkPermission.js`, `agent-api/src/fga/fgaClient.js`, `flutter-app/lib/components/health_permissions_bottom_sheet_*.dart` |
| **CIBA (Client-Initiated Backchannel Auth)** | Step-up authorization for sensitive health data. AI agent requests approval via push notification; user approves/denies in-app. Uses `auth0` SDK's `AuthenticationClient.backchannel`. | `agent-api/src/agents/health-report.js` |
| **Custom Social Connection** | Garmin as a custom OAuth2 provider in Auth0, backed by our bridge proxy that handles Garmin's non-standard PKCE requirements. | `agent-api/src/routes/garmin-bridge.js` |
| **Email Verification** | Work email gating with 6-digit code via AWS SES before account creation. | `cloud-functions/auth/checkEmail.js`, `cloud-functions/auth/verifyEmailCode.js` |
| **Token Exchange** | Auth0 access token → Firebase custom token bridge for backend services. | `cloud-functions/auth/exchangeAuth0Token.js` |

## Architecture

```
┌─────────────────────────────────────────────────────┐
│                   Flutter App (iOS/Android)          │
│  ┌──────────┐  ┌──────────┐  ┌───────────────────┐  │
│  │ Auth0    │  │ Health   │  │ AI Workout        │  │
│  │ Passkey  │  │ Perms    │  │ Generation +      │  │
│  │ Login    │  │ (FGA UI) │  │ Garmin Push       │  │
│  └────┬─────┘  └────┬─────┘  └────────┬──────────┘  │
│       │              │                 │             │
└───────┼──────────────┼─────────────────┼─────────────┘
        │              │                 │
        ▼              ▼                 ▼
┌─────────────────────────────────────────────────────┐
│              Cloud Run — Agent API (Node.js)         │
│                                                     │
│  Auth0 JWT ──► Middleware ──► Route Handler          │
│                                                     │
│  ┌─────────────┐  ┌──────────┐  ┌────────────────┐  │
│  │ Health      │  │ Workout  │  │ Garmin         │  │
│  │ Report      │  │ Generator│  │ Integration    │  │
│  │ Agent       │  │ (Gemini) │  │                │  │
│  │             │  │          │  │ Token Vault ◄──┼──┤
│  │ FGA check ◄─┤  │          │  │ (@auth0/ai)   │  │
│  │ CIBA poll ◄─┤  │          │  │                │  │
│  │ Gemini ◄────┤  │          │  │ OAuth Bridge ◄─┤  │
│  └─────────────┘  └──────────┘  └────────────────┘  │
│                                                     │
│  Auth0 Services Used:                               │
│  • Token Vault (federated token exchange)           │
│  • CIBA (backchannel authorization)                 │
│  • FGA / OpenFGA (fine-grained permissions)         │
│  • Connected Accounts (Garmin OAuth)                │
└─────────────────────────────────────────────────────┘
        │
        ▼
┌─────────────────────────────────────────────────────┐
│              Firebase Cloud Functions                 │
│  exchangeAuth0Token: Auth0 → Firebase token bridge  │
│  checkEmail / verifyEmailCode: Email verification   │
└─────────────────────────────────────────────────────┘
```

## Auth0 Dashboard Configuration

| Entity | Type | Purpose |
|--------|------|---------|
| OktaFit | Native Application | Flutter app — Universal Login, passkeys, PKCE |
| Token Vault API Client | Custom API (resource_server) | Federated token exchange for Garmin tokens |
| CIBA Agent | Machine-to-Machine | Backchannel authorization for health data approval |
| Cloud Functions M2M | Machine-to-Machine | FGA permission checks, token exchange |
| Garmin | Custom Social Connection | OAuth bridge proxy → Garmin PKCE S256 |

**Key discovery**: Token Vault requires a Custom API Client (`app_type: "resource_server"`), not a standard M2M app. This must be created via the Management API — it's not configurable in the Auth0 Dashboard UI.

## Code Tour

### 1. Auth0 AI SDK — Token Vault (`agent-api/src/utils/garmin-oauth.js`)

Uses `@auth0/ai` v6 `TokenVaultAuthorizerBase` to exchange the user's Auth0 access token for a Garmin access token via federated connection token exchange:

```javascript
const { TokenVaultAuthorizerBase, getAccessTokenFromTokenVault, SUBJECT_TOKEN_TYPES } = require("@auth0/ai/TokenVault");

const authorizer = new TokenVaultAuthorizerBase(
  { domain, clientId, clientSecret },   // Custom API Client (resource_server)
  {
    connection: "Garmin",
    scopes: [],
    accessToken: (userAccessToken) => userAccessToken,
    subjectTokenType: SUBJECT_TOKEN_TYPES.SUBJECT_TYPE_ACCESS_TOKEN,
    store: new MemoryStore(),
  }
);

// SDK handles the grant_type URNs and token exchange protocol automatically
const exchange = authorizer.protect(
  (userAccessToken) => ({ userId: "garmin-tv-exchange" }),
  () => getAccessTokenFromTokenVault()
);
```

### 2. CIBA — Health Report Agent (`agent-api/src/agents/health-report.js`)

Uses `auth0` SDK's `AuthenticationClient.backchannel` for step-up authorization with Firestore fallback for in-app approval:

```javascript
const { AuthenticationClient } = require('auth0');

const client = new AuthenticationClient({ domain, clientId, clientSecret });

// Initiate backchannel authorization
const bcResponse = await client.backchannel.authorize({
  scope: 'openid',
  binding_message: `OktaFit AI requests access to your ${dataType} data`,
  login_hint: JSON.stringify({ format: 'iss_sub', iss: `https://${domain}/`, sub: auth0Sub }),
});

// Dual-poll: Auth0 CIBA grant + Firestore in-app approval
await client.backchannel.backchannelGrant({ auth_req_id: authReqId });
```

### 3. FGA — Permission Checks (`agent-api/src/fga/`)

OpenFGA checks gate access to each health data type before the AI agent can read it:

```javascript
// Fail-closed: returns false on any error
const { allowed } = await fgaClient.check({
  user: `user:${auth0Sub}`,
  relation: 'can_read',
  object: `health_data_type:${dataType}`,
});
```

### 4. OAuth Bridge Proxy (`agent-api/src/routes/garmin-bridge.js`)

Translates Auth0's standard OAuth2 into Garmin's mandatory PKCE S256, enabling Garmin as an Auth0 Connected Account:

- `GET /garmin-bridge/authorize` — Auth0 redirects here, bridges to Garmin with PKCE
- `GET /garmin-bridge/callback` — Receives Garmin auth code, issues bridge token
- `POST /garmin-bridge/token` — Auth0 exchanges bridge code for Garmin tokens

### 5. Flutter — Passkey Login (`flutter-app/lib/auth/auth0_service.dart`)

```dart
// New user: screen_hint=signup → Auth0 signup tab → passkey enrollment
// Existing user: prompt=login → identifier-first → passkey login
final credentials = await _client.webAuth.login(
  parameters: {
    if (screenHint == null) 'prompt': 'login',
    if (screenHint != null) 'screen_hint': screenHint,
  },
);
```

## Project Structure

```
oktafit-hackathon/
├── agent-api/                  # Cloud Run Node.js backend
│   ├── src/
│   │   ├── agents/             # AI agents (health report, workout gen, video analysis)
│   │   ├── fga/                # OpenFGA client + permission checks
│   │   ├── middleware/         # Auth0 JWT verification
│   │   ├── routes/             # Garmin OAuth, bridge proxy, workout push
│   │   └── utils/              # Token Vault, Garmin API, Vertex AI
│   ├── package.json
│   └── .env.example
├── cloud-functions/            # Firebase Cloud Functions
│   ├── auth/                   # Token exchange, email verification
│   └── camelback/              # AI content generation
├── flutter-app/                # Flutter mobile app (iOS + Android)
│   └── lib/
│       ├── auth/               # Auth0 service, auth manager
│       ├── components/         # Login form, health permissions, workout cards
│       ├── pages/              # Home, workout gen, health report, settings
│       └── backend/            # API calls, Garmin service, Firestore schema
└── README.md
```

## Setup (for reference)

### Agent API
```bash
cd agent-api
cp .env.example .env
# Fill in Auth0, Garmin, FGA, and GCP credentials
npm install
npm start  # Runs on port 8080
```

### Required Environment Variables
```
AUTH0_DOMAIN=your-tenant.us.auth0.com
AUTH0_AUDIENCE=https://your-api/
AUTH0_TV_CLIENT_ID=         # Custom API Client (resource_server type)
AUTH0_TV_CLIENT_SECRET=
AUTH0_CIBA_CLIENT_ID=       # M2M app with CIBA grant enabled
AUTH0_CIBA_CLIENT_SECRET=
GARMIN_CLIENT_ID=
GARMIN_CLIENT_SECRET=
FGA_API_URL=
FGA_STORE_ID=
FGA_MODEL_ID=
FGA_CLIENT_ID=
FGA_CLIENT_SECRET=
GCP_PROJECT_ID=
```

## Tech Stack

- **Mobile**: Flutter (iOS + Android), Auth0 Flutter SDK with passkeys
- **Backend**: Node.js + Express on Google Cloud Run (scale-to-zero)
- **AI**: Google Gemini (2.5 Flash) via Vertex AI
- **Auth**: Auth0 (Universal Login, Token Vault, CIBA, FGA, Connected Accounts)
- **Database**: Firebase Firestore
- **Third-party**: Garmin Connect (OAuth 2.0 + Training API)
