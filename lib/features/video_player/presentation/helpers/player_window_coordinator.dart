import 'dart:developer' as developer;
import 'dart:ui' show Rect;
import 'package:cinemuse_app/core/services/system/phone_orientation.dart';
import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:cinemuse_app/features/video_player/presentation/helpers/player_window_ops.dart';
import 'package:flutter/foundation.dart';
import 'package:media_kit_video/media_kit_video.dart';

/// Coordinates fullscreen transitions, desktop window positioning, and maximizing/unmaximizing
/// across Windows, Linux, and other platforms without polluting UI widgets.
class PlayerWindowCoordinator {
  const PlayerWindowCoordinator._();

  static bool _wasMaximizedBeforeFullscreen = false;
  static Rect? _previousBounds;

  /// Safely queries the underlying [VideoState] fullscreen status.
  static bool isFullscreenSafe(VideoState videoState) {
    try {
      return videoState.isFullscreen();
    } catch (e, st) {
      developer.log(
        'Failed to query fullscreen state',
        name: 'VideoPlayer.PlayerWindowCoordinator',
        error: e,
        stackTrace: st,
        level: 500,
      );
      return false;
    }
  }

  /// Toggles fullscreen, preserving and restoring previous desktop window bounds.
  ///
  /// Returns the resulting fullscreen state (`true` if fullscreen, `false` otherwise).
  static Future<bool> toggleFullscreen(VideoState videoState) async {
    final isCurrentlyFull = isFullscreenSafe(videoState);

    if (isCurrentlyFull) {
      developer.log(
        'Exiting fullscreen. wasMaximized: $_wasMaximizedBeforeFullscreen, prevBounds: $_previousBounds',
        name: 'VideoPlayer.PlayerWindowCoordinator',
      );
      await videoState.exitFullscreen();
      await _restoreWindow();
      return false;
    } else {
      if (PlatformInfo.hasWindowControls) {
        _wasMaximizedBeforeFullscreen = await windowIsMaximized();
        developer.log(
          'Entering fullscreen. initiallyMaximized: $_wasMaximizedBeforeFullscreen',
          name: 'VideoPlayer.PlayerWindowCoordinator',
        );
        if (!_wasMaximizedBeforeFullscreen) {
          _previousBounds = await windowGetBounds();
          developer.log(
            'Saved bounds: $_previousBounds. Maximizing to trick WM.',
            name: 'VideoPlayer.PlayerWindowCoordinator',
          );
          await windowMaximize();
        }
      }
      await videoState.enterFullscreen();
      return true;
    }
  }

  /// Handles back press, ensuring fullscreen is cleanly exited on desktop before invoking [onBackPressed].
  static Future<void> handleBack({
    required VideoState videoState,
    VoidCallback? onBackPressed,
  }) async {
    if (isFullscreenSafe(videoState)) {
      developer.log(
        'handleBack: Exiting fullscreen. wasMaximized: $_wasMaximizedBeforeFullscreen, prevBounds: $_previousBounds',
        name: 'VideoPlayer.PlayerWindowCoordinator',
      );
      await videoState.exitFullscreen();
      await _restoreWindow();
    }
    onBackPressed?.call();
  }

  /// The next episode opens while the screen is still in full screen: the
  /// last episode's full screen page went without leaving it. Its video
  /// goes back in, and the window size kept from when full screen started
  /// stays for when it ends.
  static Future<void> resumeFullscreen(VideoState videoState) =>
      videoState.enterFullscreen();

  /// The next episode's player closed before its video went back in full
  /// screen: the screen leaves full screen, as the full screen button would.
  static Future<void> leaveResumedFullscreen() async {
    await PhoneOrientation.exitFullscreen();
    await _restoreWindow();
  }

  /// Gives the window back the size it had before full screen.
  static Future<void> _restoreWindow() async {
    if (!PlatformInfo.hasWindowControls) return;
    if (!_wasMaximizedBeforeFullscreen) {
      await windowUnmaximize();
      if (_previousBounds != null) {
        await windowSetBounds(_previousBounds!);
      }
    } else {
      developer.log(
        'Restoring maximized state',
        name: 'VideoPlayer.PlayerWindowCoordinator',
      );
      await windowMaximize();
    }
  }
}
