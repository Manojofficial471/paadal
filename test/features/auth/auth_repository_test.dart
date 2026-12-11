import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:paadal/core/storage/secure_token_storage.dart';
import 'package:paadal/features/auth/data/auth_api_client.dart';
import 'package:paadal/features/auth/data/auth_repository.dart';
import 'package:paadal/features/auth/domain/auth_tokens.dart';

class _MockAuthApiClient extends Mock implements AuthApiClient {}

class _MockSecureTokenStorage extends Mock implements SecureTokenStorage {}

void main() {
  late _MockAuthApiClient apiClient;
  late _MockSecureTokenStorage storage;
  late AuthRepository repository;

  setUp(() {
    apiClient = _MockAuthApiClient();
    storage = _MockSecureTokenStorage();
    repository = AuthRepository(apiClient: apiClient, storage: storage);
  });

  AuthTokens freshTokens({Duration expiresIn = const Duration(hours: 1)}) {
    return AuthTokens(
      accessToken: 'access-1',
      refreshToken: 'refresh-1',
      expiresAt: DateTime.now().add(expiresIn),
    );
  }

  group('restoreSession', () {
    test('returns null when nothing is stored', () async {
      when(() => storage.readAccessToken()).thenAnswer((_) async => null);
      when(() => storage.readRefreshToken()).thenAnswer((_) async => null);
      when(() => storage.readExpiresAt()).thenAnswer((_) async => null);

      final result = await repository.restoreSession();

      expect(result, isNull);
      verifyNever(() => apiClient.refreshToken(any()));
    });

    test('returns stored tokens as-is when still fresh', () async {
      final tokens = freshTokens();
      when(
        () => storage.readAccessToken(),
      ).thenAnswer((_) async => tokens.accessToken);
      when(
        () => storage.readRefreshToken(),
      ).thenAnswer((_) async => tokens.refreshToken);
      when(
        () => storage.readExpiresAt(),
      ).thenAnswer((_) async => tokens.expiresAt);

      final result = await repository.restoreSession();

      expect(result?.accessToken, tokens.accessToken);
      verifyNever(() => apiClient.refreshToken(any()));
    });

    test('refreshes silently when the stored token is stale', () async {
      final stale = freshTokens(expiresIn: const Duration(seconds: 10));
      when(
        () => storage.readAccessToken(),
      ).thenAnswer((_) async => stale.accessToken);
      when(
        () => storage.readRefreshToken(),
      ).thenAnswer((_) async => stale.refreshToken);
      when(
        () => storage.readExpiresAt(),
      ).thenAnswer((_) async => stale.expiresAt);

      final refreshed = freshTokens().copyWith(accessToken: 'access-2');
      when(
        () => apiClient.refreshToken(stale.refreshToken),
      ).thenAnswer((_) async => refreshed);
      when(
        () => storage.saveTokens(
          accessToken: any(named: 'accessToken'),
          refreshToken: any(named: 'refreshToken'),
          expiresAt: any(named: 'expiresAt'),
        ),
      ).thenAnswer((_) async {});

      final result = await repository.restoreSession();

      expect(result?.accessToken, 'access-2');
      verify(() => apiClient.refreshToken(stale.refreshToken)).called(1);
      verify(
        () => storage.saveTokens(
          accessToken: 'access-2',
          refreshToken: refreshed.refreshToken,
          expiresAt: refreshed.expiresAt,
        ),
      ).called(1);
    });

    test(
      'logs out and returns null when the refresh token is rejected',
      () async {
        final stale = freshTokens(expiresIn: const Duration(seconds: 10));
        when(
          () => storage.readAccessToken(),
        ).thenAnswer((_) async => stale.accessToken);
        when(
          () => storage.readRefreshToken(),
        ).thenAnswer((_) async => stale.refreshToken);
        when(
          () => storage.readExpiresAt(),
        ).thenAnswer((_) async => stale.expiresAt);
        when(
          () => apiClient.refreshToken(any()),
        ).thenThrow(Exception('invalid_grant'));
        when(() => storage.clear()).thenAnswer((_) async {});

        final result = await repository.restoreSession();

        expect(result, isNull);
        verify(() => storage.clear()).called(1);
      },
    );
  });

  group('getValidAccessToken', () {
    test('throws AuthException when not authenticated', () async {
      when(() => storage.readAccessToken()).thenAnswer((_) async => null);
      when(() => storage.readRefreshToken()).thenAnswer((_) async => null);
      when(() => storage.readExpiresAt()).thenAnswer((_) async => null);

      expect(repository.getValidAccessToken(), throwsA(isA<AuthException>()));
    });

    test(
      'returns the cached token without refreshing when still valid',
      () async {
        final tokens = freshTokens();
        when(
          () => storage.readAccessToken(),
        ).thenAnswer((_) async => tokens.accessToken);
        when(
          () => storage.readRefreshToken(),
        ).thenAnswer((_) async => tokens.refreshToken);
        when(
          () => storage.readExpiresAt(),
        ).thenAnswer((_) async => tokens.expiresAt);

        final result = await repository.getValidAccessToken();

        expect(result, tokens.accessToken);
        verifyNever(() => apiClient.refreshToken(any()));
      },
    );

    test('coalesces concurrent refresh calls into a single request', () async {
      final stale = freshTokens(expiresIn: const Duration(seconds: 10));
      when(
        () => storage.readAccessToken(),
      ).thenAnswer((_) async => stale.accessToken);
      when(
        () => storage.readRefreshToken(),
      ).thenAnswer((_) async => stale.refreshToken);
      when(
        () => storage.readExpiresAt(),
      ).thenAnswer((_) async => stale.expiresAt);

      final refreshed = freshTokens().copyWith(accessToken: 'access-2');
      when(() => apiClient.refreshToken(stale.refreshToken)).thenAnswer((
        _,
      ) async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return refreshed;
      });
      when(
        () => storage.saveTokens(
          accessToken: any(named: 'accessToken'),
          refreshToken: any(named: 'refreshToken'),
          expiresAt: any(named: 'expiresAt'),
        ),
      ).thenAnswer((_) async {});

      final results = await Future.wait([
        repository.getValidAccessToken(),
        repository.getValidAccessToken(),
        repository.getValidAccessToken(),
      ]);

      expect(results, everyElement('access-2'));
      verify(() => apiClient.refreshToken(stale.refreshToken)).called(1);
    });
  });

  group('logout', () {
    test('clears stored tokens', () async {
      when(() => storage.clear()).thenAnswer((_) async {});

      await repository.logout();

      verify(() => storage.clear()).called(1);
    });
  });
}
