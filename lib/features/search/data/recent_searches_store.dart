import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/models/track.dart';

/// On-device history of tracks the user has opened from search results,
/// most-recent first — shown on the search screen before a query is typed,
/// mirroring Spotify's "recent searches" list.
class RecentSearchesStore {
  static const _prefsKey = 'paadal_recent_searches_v1';
  static const _maxEntries = 20;

  Future<List<Track>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((json) => Track.fromLocalJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<void> save(List<Track> tracks) async {
    final prefs = await SharedPreferences.getInstance();
    final trimmed = tracks.take(_maxEntries).toList();
    final encoded =
        jsonEncode(trimmed.map((t) => t.toLocalJson()).toList());
    await prefs.setString(_prefsKey, encoded);
  }
}