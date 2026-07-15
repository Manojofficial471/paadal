/// Spotify API and OAuth configuration.
///
/// The Client ID is safe to embed in app code — Authorization Code Flow with
/// PKCE is designed for public clients and never uses a client secret.
/// Do NOT add a client secret here or anywhere else in this app.
class SpotifyConstants {
  const SpotifyConstants._();

  static const String clientId = '8b1bd15f8a2f45799feaca010cfd9355';

  // Used by the PKCE Web API login (flutter_web_auth_2 CallbackActivity).
  static const String redirectScheme = 'paadal';
  static const String redirectHost = 'callback';
  static const String redirectUri = '$redirectScheme://$redirectHost';

  // Used by spotify_sdk's native App Remote auth (a distinct host from
  // [redirectUri] so Android doesn't show a chooser between two activities
  // in this app that both matched the same URI — see
  // android/app/build.gradle.kts manifestPlaceholders). Pass this to
  // SpotifySdk.connectToSpotifyRemote/getAccessToken's redirectUrl param,
  // and register it as an additional Redirect URI in the Spotify dashboard.
  static const String sdkRedirectUri = '$redirectScheme://sdk-callback';

  static const String authorizationEndpoint =
      'https://accounts.spotify.com/authorize';
  static const String tokenEndpoint = 'https://accounts.spotify.com/api/token';
  static const String apiBaseUrl = 'https://api.spotify.com/v1';

  static const List<String> scopes = [
    'user-read-private',
    'user-read-email',
    'user-read-playback-state',
    'user-modify-playback-state',
    'user-read-currently-playing',
    'user-read-recently-played',
    'user-top-read',
    'user-library-read',
    'user-library-modify',
    'playlist-read-private',
    'playlist-read-collaborative',
    'app-remote-control',
    'streaming',
  ];
}
