import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import '../../../core/constants/spotify_constants.dart';
import '../../../core/storage/secure_token_storage.dart';
import '../domain/auth_tokens.dart';
import 'auth_api_client.dart';
import 'pkce.dart';

class AuthException implements Exception {
  AuthException(this.message);
  final String message;

  @override
  String toString() => 'AuthException: $message';
}

/// Owns the full OAuth lifecycle: launching the system browser for
/// Authorization Code Flow with PKCE, exchanging the code, persisting
/// tokens securely, and refreshing them silently on demand.
///
/// Concurrent callers (e.g. several API calls firing at once right as a
/// token expires) share a single in-flight refresh via [_refreshInFlight]
/// instead of each triggering their own network round trip.
class AuthRepository {
  AuthRepository({
    AuthApiClient? apiClient,
    SecureTokenStorage? storage,
  })  : _apiClient = apiClient ?? AuthApiClient(),
        _storage = storage ?? SecureTokenStorage();

  final AuthApiClient _apiClient;
  final SecureTokenStorage _storage;

  Future<AuthTokens>? _refreshInFlight;

  Future<AuthTokens> login() async {
    final pkce = PkcePair.generate();

    final authUri = Uri.parse(SpotifyConstants.authorizationEndpoint).replace(
      queryParameters: {
        'client_id': SpotifyConstants.clientId,
        'response_type': 'code',
        'redirect_uri': SpotifyConstants.redirectUri,
        'code_challenge_method': 'S256',
        'code_challenge': pkce.codeChallenge,
        'scope': SpotifyConstants.scopes.join(' '),
      },
    );

    final String result;
    try {
      result = await FlutterWebAuth2.authenticate(
        url: authUri.toString(),
        callbackUrlScheme: SpotifyConstants.redirectScheme,
      );
    } catch (e) {
      throw AuthException('Login was cancelled or failed: $e');
    }

    final callbackUri = Uri.parse(result);
    final error = callbackUri.queryParameters['error'];
    if (error != null) {
      throw AuthException('Spotify denied authorization: $error');
    }
    final code = callbackUri.queryParameters['code'];
    if (code == null) {
      throw AuthException('No authorization code returned');
    }

    final tokens = await _apiClient.exchangeCodeForToken(
      code: code,
      codeVerifier: pkce.codeVerifier,
    );
    await _persist(tokens);
    return tokens;
  }

  /// Restores a session from secure storage without hitting the network,
  /// refreshing first if the stored token is already stale.
  Future<AuthTokens?> restoreSession() async {
    final accessToken = await _storage.readAccessToken();
    final refreshToken = await _storage.readRefreshToken();
    final expiresAt = await _storage.readExpiresAt();
    if (accessToken == null || refreshToken == null || expiresAt == null) {
      return null;
    }

    final tokens = AuthTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresAt: expiresAt,
    );
    if (!tokens.needsRefresh) return tokens;

    try {
      return await _refresh(tokens.refreshToken);
    } on AuthException {
      // Refresh token itself has expired/been revoked — force re-login.
      await logout();
      return null;
    }
  }

  /// Returns a guaranteed-valid access token, refreshing first if needed.
  /// Used by the API interceptor before every outgoing request.
  Future<String> getValidAccessToken() async {
    final accessToken = await _storage.readAccessToken();
    final refreshToken = await _storage.readRefreshToken();
    final expiresAt = await _storage.readExpiresAt();
    if (accessToken == null || refreshToken == null || expiresAt == null) {
      throw AuthException('Not authenticated');
    }

    final tokens = AuthTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresAt: expiresAt,
    );
    if (!tokens.needsRefresh) return tokens.accessToken;

    final refreshed = await _refresh(tokens.refreshToken);
    return refreshed.accessToken;
  }

  Future<AuthTokens> _refresh(String refreshToken) {
    // Coalesce concurrent refresh attempts into a single request.
    return _refreshInFlight ??= _doRefresh(refreshToken)
        .whenComplete(() => _refreshInFlight = null);
  }

  Future<AuthTokens> _doRefresh(String refreshToken) async {
    try {
      final tokens = await _apiClient.refreshToken(refreshToken);
      await _persist(tokens);
      return tokens;
    } catch (e) {
      // Normalize to AuthException so callers (restoreSession,
      // getValidAccessToken) can reliably distinguish "refresh token is
      // dead, force re-login" from other error types.
      throw AuthException('Token refresh failed: $e');
    }
  }

  Future<void> _persist(AuthTokens tokens) {
    return _storage.saveTokens(
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
      expiresAt: tokens.expiresAt,
    );
  }

  Future<void> logout() => _storage.clear();
}
