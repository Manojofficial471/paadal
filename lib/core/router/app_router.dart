import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/artist/presentation/screens/artist_detail_screen.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/detail/presentation/screens/album_detail_screen.dart';
import '../../features/detail/presentation/screens/playlist_detail_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/library/presentation/screens/library_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/search/presentation/screens/search_screen.dart';
import 'app_shell.dart';

class AppRoutes {
  const AppRoutes._();

  static const splash = '/';
  static const login = '/login';
  static const home = '/home';
  static const search = '/search';
  static const library = '/library';
  static const profile = '/profile';

  static String playlist(String id) => '/playlist/$id';
  static String album(String id) => '/album/$id';
  static String artist(String id) => '/artist/$id';
}

/// Redirects purely off [authNotifierProvider]: still loading → splash,
/// resolved unauthenticated → login, resolved authenticated → home. Screens
/// never navigate on login/logout themselves — mutating auth state is
/// enough to trigger a redirect via [refreshListenable].
final appRouterProvider = Provider<GoRouter>((ref) {
  final authListenable = _AuthChangeNotifier(ref);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: authListenable,
    redirect: (context, state) {
      final authState = ref.read(authNotifierProvider);
      final atSplash = state.matchedLocation == AppRoutes.splash;

      if (authState.isLoading) {
        return atSplash ? null : AppRoutes.splash;
      }

      final isAuthenticated = authState.valueOrNull?.isAuthenticated ?? false;
      if (isAuthenticated) {
        final atAuthScreens =
            state.matchedLocation == AppRoutes.login || atSplash;
        return atAuthScreens ? AppRoutes.home : null;
      }

      final atLogin = state.matchedLocation == AppRoutes.login;
      return atLogin ? null : AppRoutes.login;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.search,
                builder: (context, state) => const SearchScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.library,
                builder: (context, state) => const LibraryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/playlist/:id',
        builder: (context, state) =>
            PlaylistDetailScreen(playlistId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/album/:id',
        builder: (context, state) =>
            AlbumDetailScreen(albumId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/artist/:id',
        builder: (context, state) =>
            ArtistDetailScreen(artistId: state.pathParameters['id']!),
      ),
    ],
  );
});

class _AuthChangeNotifier extends ChangeNotifier {
  _AuthChangeNotifier(this._ref) {
    _ref.listen(authNotifierProvider, (_, next) => notifyListeners());
  }

  final Ref _ref;
}
