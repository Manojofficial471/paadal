import 'package:dio/dio.dart';
import '../domain/lyrics.dart';

/// Spotify's Web API has no lyrics endpoint (lyrics are only reachable via
/// Spotify's private internal API, which this app deliberately does not
/// use). This hits lrclib.net instead — free, keyless, community-sourced
/// synced ("LRC") lyrics. Coverage isn't complete, so a null/empty result
/// here just means "not found," not an error.
class LyricsRepository {
  LyricsRepository({Dio? dio})
      : _dio = dio ?? Dio(BaseOptions(baseUrl: 'https://lrclib.net/api'));

  final Dio _dio;

  Future<Lyrics?> getLyrics({
    required String trackName,
    required String artistName,
    String? albumName,
    required Duration duration,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/get',
        queryParameters: {
          'track_name': trackName,
          'artist_name': artistName,
          if (albumName != null && albumName.isNotEmpty)
            'album_name': albumName,
          'duration': duration.inSeconds,
        },
      );
      return _parse(response.data);
    } on DioException catch (e) {
      // lrclib returns 404 for no exact match — fall back to fuzzy search
      // instead of treating it as a failure.
      if (e.response?.statusCode == 404) {
        return _searchFallback(trackName: trackName, artistName: artistName);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<Lyrics?> _searchFallback({
    required String trackName,
    required String artistName,
  }) async {
    try {
      final response = await _dio.get<List<dynamic>>(
        '/search',
        queryParameters: {'track_name': trackName, 'artist_name': artistName},
      );
      final results = response.data ?? const [];
      if (results.isEmpty) return null;
      return _parse(results.first as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Lyrics? _parse(Map<String, dynamic>? data) {
    if (data == null) return null;
    final synced = data['syncedLyrics'] as String?;
    final plain = data['plainLyrics'] as String?;
    if ((synced == null || synced.isEmpty) && (plain == null || plain.isEmpty)) {
      return null;
    }
    return Lyrics(
      syncedLines:
          (synced != null && synced.isNotEmpty) ? _parseLrc(synced) : null,
      plainText: plain,
    );
  }

  static final _lrcLineRegex = RegExp(r'\[(\d{2}):(\d{2})\.(\d{2,3})\](.*)');

  List<LyricLine> _parseLrc(String lrc) {
    final lines = <LyricLine>[];
    for (final rawLine in lrc.split('\n')) {
      final match = _lrcLineRegex.firstMatch(rawLine);
      if (match == null) continue;
      final minutes = int.parse(match.group(1)!);
      final seconds = int.parse(match.group(2)!);
      final fraction = match.group(3)!;
      final millis =
          fraction.length == 2 ? int.parse(fraction) * 10 : int.parse(fraction);
      lines.add(LyricLine(
        timestamp:
            Duration(minutes: minutes, seconds: seconds, milliseconds: millis),
        text: match.group(4)!.trim(),
      ));
    }
    return lines;
  }
}
