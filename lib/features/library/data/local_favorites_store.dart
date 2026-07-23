import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/models/track.dart';

/// On-device "favorites" list — Spotify blocks Save/Remove/Check Saved
/// Tracks for apps in Development Mode (confirmed via direct API testing:
/// 403 Forbidden), so this exists entirely client-side instead. It is NOT
/// synced to the user's real Spotify Liked Songs.
class LocalFavoritesStore {
  static const _prefsKey = 'paadal_local_favorites_v1';

  Future<Map<String, Track>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map(
      (id, json) =>
          MapEntry(id, Track.fromLocalJson(json as Map<String, dynamic>)),
    );
  }

  Future<void> save(Map<String, Track> favorites) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      favorites.map((id, track) => MapEntry(id, track.toLocalJson())),
    );
    await prefs.setString(_prefsKey, encoded);
  }
}
