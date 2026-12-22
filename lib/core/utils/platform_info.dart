import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Platform identity and capability flags used across the app.
///
/// Uses [kIsWeb] and [defaultTargetPlatform] instead of `dart:io`'s `Platform`
/// so shared code compiles on Web and widget tests can fake another platform.
class PlatformInfo {
  static const MethodChannel _channel = MethodChannel('com.cinemuse/platform');
  static bool _isTV = false;
  static bool? _isTvOverrideForTesting;

  /// Call this during app initialization in [main].
  static Future<void> initialize() async {
    if (isAndroid) {
      try {
        _isTV = await _channel.invokeMethod<bool>('isTV') ?? false;
      } on PlatformException catch (_) {
        _isTV = false;
      }
    }
  }

  /// Whether running in a web browser.
  static bool get isWeb => kIsWeb;

  /// Whether running natively on Android.
  static bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Whether running natively on Windows.
  static bool get isWindows =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  /// Whether running natively on Linux.
  static bool get isLinux =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.linux;

  /// Whether the host system is an Android TV / Fire Stick.
  static bool get isTV => !kIsWeb && (_isTvOverrideForTesting ?? _isTV);

  /// Allows unit tests to simulate TV environments.
  @visibleForTesting
  static void setTvForTesting(bool? value) {
    _isTvOverrideForTesting = value;
  }

  /// Whether running natively on a desktop platform (Windows, Linux).
  /// Always false on Web, even when opened in a desktop browser.
  static bool get isDesktop =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.linux);

  /// Whether the app owns a frameless OS window with minimize/maximize/close
  /// controls, drag area, F11 app fullscreen, and a "Close Cinemuse" action.
  static bool get hasWindowControls => isDesktop;

  /// Whether the app supports downloading and installing updates itself.
  static bool get supportsSelfUpdate => !kIsWeb && (isAndroid || isDesktop);

  /// Whether the native `media_kit` / `libmpv` video player is available.
  static bool get supportsNativePlayer => !kIsWeb;

  /// Whether local file system access (imported playlists, disk caches) works.
  static bool get supportsLocalFiles => !kIsWeb;

  /// Whether pure-Dart CastV2 discovery and casting are available.
  static bool get supportsCast => !kIsWeb && !isTV;
}
