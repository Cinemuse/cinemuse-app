import 'dart:async';
import 'package:media_kit/media_kit.dart';

class PlayerProgressTracker {
  final Player player;
  final Function(int position, int duration) onProgress;

  StreamSubscription? _posSub;
  int _lastPlaybackTick = -1;
  int _actualSecondsWatched = 0;
  int _lastSavedPosition = 0;

  int get actualSecondsWatched => _actualSecondsWatched;

  PlayerProgressTracker({required this.player, required this.onProgress});

  void start() {
    _posSub?.cancel();
    _posSub = player.stream.position.listen((duration) {
      final seconds = duration.inSeconds;
      final totalDuration = player.state.duration.inSeconds;

      // Intent Detection: Track actual time watched
      if (_lastPlaybackTick != -1) {
        final delta = seconds - _lastPlaybackTick;
        if (delta > 0 && delta <= 2) {
          _actualSecondsWatched += delta;
        }
      }
      _lastPlaybackTick = seconds;

      // Notify every 15 seconds or on significant change
      if ((seconds - _lastSavedPosition).abs() > 15) {
        onProgress(seconds, totalDuration);
        _lastSavedPosition = seconds;
      }
    });
  }

  /// Records progress ticks received from a remote Cast receiver using the
  /// same watched-time and 15-second throttle rules as local playback.
  void recordRemoteProgress(int positionSeconds, int durationSeconds) {
    if (_lastPlaybackTick != -1) {
      final delta = positionSeconds - _lastPlaybackTick;
      if (delta > 0 && delta <= 5) {
        _actualSecondsWatched += delta;
      }
    }
    _lastPlaybackTick = positionSeconds;

    if ((positionSeconds - _lastSavedPosition).abs() > 15) {
      onProgress(positionSeconds, durationSeconds);
      _lastSavedPosition = positionSeconds;
    }
  }

  void stop() {
    _posSub?.cancel();
    _posSub = null;
  }

  void dispose() {
    stop();
  }
}
