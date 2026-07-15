import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../constants/spotify_constants.dart';

/// Authenticated Dio client for `api.spotify.com`. Every request gets a
/// fresh bearer token via [AuthRepository.getValidAccessToken] (which
/// refreshes proactively before expiry); a defensive one-shot retry also
/// covers the case where Spotify rejects a token early with a 401.
class SpotifyApiClient {
  SpotifyApiClient({required AuthRepository authRepository, Dio? dio})
      : _authRepository = authRepository,
        _dio = dio ?? Dio(BaseOptions(baseUrl: SpotifyConstants.apiBaseUrl)) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _authRepository.getValidAccessToken();
          options.headers['Authorization'] = 'Bearer $token';
          handler.next(options);
        },
        onError: (error, handler) async {
          final isUnauthorized = error.response?.statusCode == 401;
          final alreadyRetried = error.requestOptions.extra['retried'] == true;
          if (isUnauthorized && !alreadyRetried) {
            try {
              final token = await _authRepository.getValidAccessToken();
              final retryOptions = error.requestOptions
                ..headers['Authorization'] = 'Bearer $token'
                ..extra['retried'] = true;
              final response = await _dio.fetch(retryOptions);
              return handler.resolve(response);
            } catch (_) {
              // Fall through to propagate the original error.
            }
          }
          handler.next(error);
        },
      ),
    );
    if (kDebugMode) {
      // Headers deliberately excluded — the Authorization bearer token
      // would otherwise land in plaintext in device logs.
      _dio.interceptors.add(LogInterceptor(
        requestHeader: false,
        requestBody: false,
        responseHeader: false,
        responseBody: true,
        error: true,
      ));
    }
  }

  final AuthRepository _authRepository;
  final Dio _dio;

  Dio get dio => _dio;
}

final spotifyApiClientProvider = Provider<SpotifyApiClient>((ref) {
  final authRepository = ref.watch(authRepositoryProvider);
  return SpotifyApiClient(authRepository: authRepository);
});
