<div align="center">

# Paadal · பாடல்

**Your Spotify music, with a player that glows with every song.**<br>
A Spotify companion app built with Flutter.

![Flutter](https://img.shields.io/badge/Flutter-3.41-02569B?logo=flutter&logoColor=white)
![Riverpod](https://img.shields.io/badge/Riverpod-state-13B9FD)
![Spotify](https://img.shields.io/badge/Spotify-Web%20API%20%2B%20App%20Remote-1DB954?logo=spotify&logoColor=white)

<img src="docs/screenshots.png" alt="Paadal home, now playing, liked songs and profile screens, shown with demo music" width="100%">

</div>

Paadal (Tamil for "song") signs in to your Spotify account and gives your music a new home. Colours across the app change to match the album art of the song you're playing.

## One button, every tab

<table>
<tr>
<td width="320"><img src="docs/orb.gif" alt="Tapping the orb fans out the Home, Search, Library and Profile tabs" width="300"></td>
<td valign="top">

### The orb

Tap it and the tabs spring out in an arc. Or press, slide to a tab and let go, with a haptic tick along the way.

It sits in a notch cut into the glass mini player, and runs on spring physics.

### Prefer a bar?

Switch to the dock in Profile. Its icons swell under your finger as you slide across.

</td>
</tr>
</table>

## Features

**Play**
- Full player with album art you can tilt, a glowing scrubber and swipe-down to close
- Lyrics that scroll in time with the song, from LRCLIB
- Landscape song mode with lyrics and a clock
- Queue, shuffle, repeat and device switching
- Controls in the notification and on the lock screen, plus an Android home screen widget

**Find your music**
- Recently played, top tracks, top artists and your playlists
- Search for songs, artists, albums and playlists
- Liked songs that load as you scroll

**Stay signed in safely**
- Spotify login with PKCE, so the app contains no client secret
- Tokens kept in secure storage and refreshed automatically

## Built with

| Area | Tools |
|---|---|
| State | Riverpod |
| Navigation | go_router |
| Spotify | Web API with Dio, App Remote with `spotify_sdk` |
| Sign-in | OAuth PKCE, `flutter_web_auth_2`, `flutter_secure_storage` |
| Background controls | `audio_service` |
| Motion and colour | `flutter_animate`, `palette_generator`, custom painters |

## Run it

You need the Spotify app and a Spotify Premium account to play music on a real phone.

```bash
git clone https://github.com/Manojofficial471/paadal.git
cd paadal
flutter pub get
flutter run
```

To use your own Spotify app, create one in the [Spotify dashboard](https://developer.spotify.com/dashboard), set its client ID in `lib/core/constants/spotify_constants.dart`, and add these redirect URIs:

```
paadal://callback
paadal://sdk-callback
```

**On the iOS Simulator**, where Spotify can't run, debug builds switch the player to silent demo tracks. You still need to sign in.

## Project structure

```
lib/
├── core/        theme, routing, navigation styles, models, network
└── features/    auth, home, search, library, player, artist, detail, profile
```

Each feature keeps its own data, domain and presentation layers where it needs them.

---

Made by [Manoj](https://github.com/Manojofficial471). Not affiliated with Spotify.
