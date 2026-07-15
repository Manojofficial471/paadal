import 'package:dio/dio.dart';
import '../../../core/constants/spotify_constants.dart';
import '../domain/auth_tokens.dart';

/// Talks to Spotify's `/api/token` endpoint. Deliberately uses its own bare
/// [Dio] instance (no auth interceptor) since these calls either produce the
/// access token or don't need one — the client secret is never involved,
/// PKCE replaces it with the code_verifier.
class AuthApiClient {
  AuthApiClient({Dio? dio}) : _dio = dio ?? Dio();

  final Dio _dio;

  Future<AuthTokens> exchangeCodeForToken({
    required String code,
    required String codeVerifier,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      SpotifyConstants.tokenEndpoint,
      data: {
        'client_id': SpotifyConstants.clientId,
        'grant_type': 'authorization_code',
        'code': code,
        'redirect_uri': SpotifyConstants.redirectUri,
        'code_verifier': codeVerifier,
      },
      options: Options(
        contentType: Headers.formUrlEncodedContentType,
      ),
    );
    return _tokensFromResponse(response.data!);
  }

  Future<AuthTokens> refreshToken(String refreshToken) async {
    final response = await _dio.post<Map<String, dynamic>>(
      SpotifyConstants.tokenEndpoint,
      data: {
        'client_id': SpotifyConstants.clientId,
        'grant_type': 'refresh_token',
        'refresh_token': refreshToken,
      },
      options: Options(
        contentType: Headers.formUrlEncodedContentType,
      ),
    );
    final data = response.data!;
    return AuthTokens(
      accessToken: data['access_token'] as String,
      // Spotify may omit refresh_token on refresh — the old one stays valid.
      refreshToken: (data['refresh_token'] as String?) ?? refreshToken,
      expiresAt: DateTime.now().add(
        Duration(seconds: data['expires_in'] as int),
      ),
    );
  }

  AuthTokens _tokensFromResponse(Map<String, dynamic> data) {
    return AuthTokens(
      accessToken: data['access_token'] as String,
      refreshToken: data['refresh_token'] as String,
      expiresAt: DateTime.now().add(
        Duration(seconds: data['expires_in'] as int),
      ),
    );
  }
}
