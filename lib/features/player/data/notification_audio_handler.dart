import 'package:audio_service/audio_service.dart';

/// Drives the Android media-style notification / lock-screen card via
/// [audio_service]. This app never plays audio itself — actual playback
/// happens remotely inside the Spotify app via App Remote — so this handler
/// holds no audio engine of its own. [PlayerController] pushes state into
/// [mediaItem]/[playbackState] on every update, and wires the `on*`
/// callbacks below to the real Spotify controls; audio_service just turns
/// that into the OS-level notification/session UI.
class PaadalAudioHandler extends BaseAudioHandler {
  Future<void> Function()? onPlay;
  Future<void> Function()? onPause;
  Future<void> Function()? onSkipNext;
  Future<void> Function()? onSkipPrevious;
  Future<void> Function(Duration position)? onSeek;

  @override
  Future<void> play() async => onPlay?.call();

  @override
  Future<void> pause() async => onPause?.call();

  @override
  Future<void> skipToNext() async => onSkipNext?.call();

  @override
  Future<void> skipToPrevious() async => onSkipPrevious?.call();

  @override
  Future<void> seek(Duration position) async => onSeek?.call(position);

  @override
  Future<void> stop() async {
    playbackState.add(
      playbackState.value.copyWith(
        controls: const [],
        playing: false,
        processingState: AudioProcessingState.idle,
      ),
    );
    mediaItem.add(null);
    await super.stop();
  }
}
