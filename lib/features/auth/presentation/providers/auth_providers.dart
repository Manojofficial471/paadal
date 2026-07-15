import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/auth_repository.dart';
import '../../domain/auth_tokens.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository();
});

enum AuthStatus { unauthenticated, authenticated }

class AuthState {
  const AuthState({required this.status, this.tokens});

  final AuthStatus status;
  final AuthTokens? tokens;

  bool get isAuthenticated => status == AuthStatus.authenticated;

  static const unauthenticated = AuthState(status: AuthStatus.unauthenticated);
}

/// Drives the splash → login → app routing decision and exposes the
/// current session so screens can react to logout / re-auth.
class AuthNotifier extends AsyncNotifier<AuthState> {
  @override
  Future<AuthState> build() async {
    final repository = ref.read(authRepositoryProvider);
    final tokens = await repository.restoreSession();
    if (tokens == null) return AuthState.unauthenticated;
    return AuthState(status: AuthStatus.authenticated, tokens: tokens);
  }

  Future<void> login() async {
    state = const AsyncLoading();
    final repository = ref.read(authRepositoryProvider);
    state = await AsyncValue.guard(() async {
      final tokens = await repository.login();
      return AuthState(status: AuthStatus.authenticated, tokens: tokens);
    });
  }

  Future<void> logout() async {
    final repository = ref.read(authRepositoryProvider);
    await repository.logout();
    state = const AsyncData(AuthState.unauthenticated);
  }
}

final authNotifierProvider = AsyncNotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
