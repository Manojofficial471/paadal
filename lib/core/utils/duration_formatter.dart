String formatTrackDuration(int durationMs) {
  final duration = Duration(milliseconds: durationMs);
  final minutes = duration.inMinutes;
  final seconds = duration.inSeconds % 60;
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}

/// e.g. "2 hr 14 min" or "38 min" for a whole playlist/album.
String formatTotalDuration(int totalMs) {
  final duration = Duration(milliseconds: totalMs);
  final hours = duration.inHours;
  final minutes = duration.inMinutes % 60;
  if (hours > 0) return '$hours hr $minutes min';
  return '$minutes min';
}
