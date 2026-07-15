/// A single synced lyric line, or a plain-text-only result when no
/// synced ("LRC") lyrics exist for the track.
class LyricLine {
  const LyricLine({required this.timestamp, required this.text});

  final Duration timestamp;
  final String text;
}

class Lyrics {
  const Lyrics({this.syncedLines, this.plainText});

  final List<LyricLine>? syncedLines;
  final String? plainText;

  bool get isSynced => syncedLines != null && syncedLines!.isNotEmpty;
  bool get hasContent => isSynced || (plainText?.trim().isNotEmpty ?? false);
}
