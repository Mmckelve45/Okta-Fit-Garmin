const crypto = require("crypto");

/**
 * Generate a cryptographically random code verifier (43-128 chars).
 * Characters: A-Z, a-z, 0-9, hyphen, period, underscore, tilde.
 */
function generateCodeVerifier(length = 64) {
  const chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~";
  const bytes = crypto.randomBytes(length);
  return Array.from(bytes)
    .map((b) => chars[b % chars.length])
    .join("");
}

/**
 * Generate a S256 code challenge from a code verifier.
 * Returns base64url(sha256(code_verifier)).
 */
function generateCodeChallenge(verifier) {
  return crypto
    .createHash("sha256")
    .update(verifier)
    .digest("base64url");
}

/**
 * Generate a cryptographically random state parameter.
 */
function generateState() {
  return crypto.randomBytes(32).toString("base64url");
}

module.exports = { generateCodeVerifier, generateCodeChallenge, generateState };
