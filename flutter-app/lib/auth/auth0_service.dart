import 'package:auth0_flutter_auth/auth0_flutter_auth.dart';
import 'package:flutter/foundation.dart';
import '../environment_values.dart';

/// Singleton wrapper around [Auth0Client] for OktaFit.
class Auth0Service {
  Auth0Service._();

  static Auth0Service? _instance;
  static Auth0Service get instance => _instance ??= Auth0Service._();

  late final Auth0Client _client;
  late final String _audience;

  /// Must be called once before use (e.g. in main()).
  /// Reads Auth0 config from environment.json.
  void initialize() {
    final env = FFDevEnvironmentValues();
    _audience = env.auth0Audience;

    _client = Auth0Client(
      domain: env.auth0Domain,
      clientId: env.auth0ClientId,
      options: Auth0ClientOptions(
        audience: _audience,
        enablePasskeys: true,
      ),
    );
  }

  Auth0Client get client => _client;

  /// Opens Auth0 Universal Login and returns [Credentials] on success.
  ///
  /// [loginHint] pre-fills the email field in the Auth0 login page.
  /// [connection] forces a specific identity provider (e.g. 'google-oauth2').
  static const _scheme = 'com.oktafit.app';
  static const _callbackUrl = '$_scheme://callback';

  Future<Credentials> login({
    String? loginHint,
    String? connection,
    String? screenHint,
  }) async {
    final credentials = await _client.webAuth.login(
      audience: _audience,
      scopes: {'openid', 'profile', 'email', 'offline_access'},
      redirectUrl: _callbackUrl,
      scheme: _scheme,
      parameters: {
        if (screenHint == null) 'prompt': 'login',
        if (screenHint != null) 'screen_hint': screenHint,
      },
    );
    // Store credentials so getCredentials() can retrieve them on next startup.
    await _client.credentials.storeCredentials(credentials);
    debugPrint('[Auth0Service] Credentials stored, refreshToken present: ${credentials.refreshToken != null}');
    return credentials;
  }

  /// Clears Auth0 session (browser + secure storage).
  Future<void> logout() async {
    try {
      await _client.webAuth.logout(
        returnTo: _callbackUrl,
      );
    } catch (_) {
      // User may close the logout browser — that's ok
    }
    await _client.credentials.clearCredentials();
  }

  /// Stream of auth state changes for reactive UI.
  Stream<Credentials?> authStateChanges() => _client.authStateChanges();

  /// Force-refresh the access token using the stored refresh token.
  Future<Credentials> renewTokens() => _client.credentials.renewCredentials();

  /// Check if valid credentials exist.
  Future<bool> get isAuthenticated => _client.credentials.hasValidCredentials();

  /// Get current access token (auto-refreshes if needed via refresh token).
  /// Throws if no credentials are stored (user must log in again).
  Future<String> get accessToken async {
    final creds = await _client.credentials.getCredentials();
    if (creds == null) {
      debugPrint('[Auth0Service] getCredentials() returned null — no stored session');
      throw StateError('No Auth0 credentials stored. User must log in.');
    }
    debugPrint('[Auth0Service] getCredentials() OK, expires: ${creds.expiresAt}');
    return creds.accessToken;
  }

  /// Check if passkeys are available on this device.
  Future<bool> isPasskeysAvailable() async {
    try {
      return await _client.passkeys?.isAvailable() ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Sign up a new user with a passkey (Face ID / Touch ID).
  Future<Credentials> signupWithPasskey(String email) async {
    final credentials = await _client.passkeys!.signup(
      email: email,
      realm: 'Username-Password-Authentication',
      audience: _audience,
      scopes: {'openid', 'profile', 'email', 'offline_access'},
    );
    await _client.credentials.storeCredentials(credentials);
    debugPrint('[Auth0Service] Passkey signup credentials stored');
    return credentials;
  }

  /// Log in an existing user with a passkey (Face ID / Touch ID).
  Future<Credentials> loginWithPasskey() async {
    final credentials = await _client.passkeys!.login(
      realm: 'Username-Password-Authentication',
      audience: _audience,
      scopes: {'openid', 'profile', 'email', 'offline_access'},
    );
    await _client.credentials.storeCredentials(credentials);
    debugPrint('[Auth0Service] Passkey login credentials stored');
    return credentials;
  }

  void dispose() {
    _client.close();
  }
}
