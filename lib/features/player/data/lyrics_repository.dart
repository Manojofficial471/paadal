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
        return _searchFallback(
          trackName: trackName,
          artistName: artistName,
          expectedDuration: duration,
        );
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // lrclib's `/search` has no duration filter, unlike `/get` — picking an
  // unfiltered first result often surfaces lyrics for a different
  // release/edit of the song, whose LRC timestamps don't line up with
  // actual playback at all. That reads as "lyrics not moving": the
  // highlighted line just sits on the first entry because its timestamp is
  // never reached (or is reached almost instantly and then stalls) at the
  // wrong pace for this recording's length.
  static const _durationTolerance = Duration(seconds: 5);

  Future<Lyrics?> _searchFallback({
    required String trackName,
    required String artistName,
    required Duration expectedDuration,
  }) async {
    try {
      final response = await _dio.get<List<dynamic>>(
        '/search',
        queryParameters: {'track_name': trackName, 'artist_name': artistName},
      );
      final results = (response.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .toList();
      if (results.isEmpty) return null;

      results.sort(
        (a, b) => _durationDelta(a, expectedDuration)
            .compareTo(_durationDelta(b, expectedDuration)),
      );
      final best = results.first;
      final closeEnough =
          _durationDelta(best, expectedDuration) <= _durationTolerance;
      return _parse(best, trustSync: closeEnough);
    } catch (_) {
      return null;
    }
  }

  Duration _durationDelta(Map<String, dynamic> json, Duration expected) {
    final seconds = (json['duration'] as num?)?.round();
    if (seconds == null) return const Duration(days: 999);
    return (Duration(seconds: seconds) - expected).abs();
  }

  Lyrics? _parse(Map<String, dynamic>? data, {bool trustSync = true}) {
    if (data == null) return null;
    final synced = data['syncedLyrics'] as String?;
    final plain = data['plainLyrics'] as String?;
    if ((synced == null || synced.isEmpty) && (plain == null || plain.isEmpty)) {
      return null;
    }
    return Lyrics(
      syncedLines: (trustSync && synced != null && synced.isNotEmpty)
          ? _parseLrc(synced)
          : null,
      plainText: plain,
    );
  }

  static final _lrcTagRegex = RegExp(r'\[(\d{2}):(\d{2})\.(\d{2,3})\]');

  // Repeated lines (e.g. a chorus) are often written with several timestamp
  // tags sharing one piece of text, e.g. "[00:12.34][00:45.67]La la la".
  // Matching only the first tag per line would drop the later cue entirely
  // and leak the second tag into the displayed text, which reads as lyrics
  // "freezing" during the repeat — so every tag on a line gets its own
  // [LyricLine], and the result is sorted since lrclib doesn't guarantee
  // ascending order across lines.
  List<LyricLine> _parseLrc(String lrc) {
    final lines = <LyricLine>[];
    for (final rawLine in lrc.split('\n')) {
      final matches = _lrcTagRegex.allMatches(rawLine).toList();
      if (matches.isEmpty) continue;
      final text = rawLine.substring(matches.last.end).trim();
      for (final match in matches) {
        final minutes = int.parse(match.group(1)!);
        final seconds = int.parse(match.group(2)!);
        final fraction = match.group(3)!;
        final millis = fraction.length == 2
            ? int.parse(fraction) * 10
            : int.parse(fraction);
        lines.add(LyricLine(
          timestamp: Duration(
              minutes: minutes, seconds: seconds, milliseconds: millis),
          text: text,
        ));
      }
    }
    lines.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return lines;
  }
}
