import 'package:cinemuse_app/core/utils/installed_web_app.dart';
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
  static bool? _isWebOverrideForTesting;
  static bool? _isInstalledWebAppOverrideForTesting;
  // Read once: an installed app in full screen no longer says so.
  static final bool _isInstalledWebApp = isInstalledWebApp();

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
  static bool get isWeb => _isWebOverrideForTesting ?? kIsWeb;

  /// Allows unit and widget tests to simulate Web environments.
  @visibleForTesting
  static void setWebForTesting(bool? value) {
    _isWebOverrideForTesting = value;
  }

  /// Whether running natively on Android.
  static bool get isAndroid =>
      !isWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Whether running natively on Windows.
  static bool get isWindows =>
      !isWeb && defaultTargetPlatform == TargetPlatform.windows;

  /// Whether running natively on Linux.
  static bool get isLinux =>
      !isWeb && defaultTargetPlatform == TargetPlatform.linux;

  /// Whether the host system is an Android TV / Fire Stick.
  static bool get isTV => !isWeb && (_isTvOverrideForTesting ?? _isTV);

  /// Allows unit tests to simulate TV environments.
  @visibleForTesting
  static void setTvForTesting(bool? value) {
    _isTvOverrideForTesting = value;
  }

  /// Whether fingers are the main way to use it: a phone or a tablet, in the
  /// browser too.
  static bool get isTouch =>
      !isTV &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Whether running natively on a desktop platform (Windows, Linux).
  /// Always false on Web, even when opened in a desktop browser.
  static bool get isDesktop =>
      !isWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.linux);

  /// Whether the app owns a frameless OS window with minimize/maximize/close
  /// controls, drag area, F11 app fullscreen, and a "Close Cinemuse" action.
  static bool get hasWindowControls => isDesktop;

  /// Whether the app supports downloading and installing updates itself.
  static bool get supportsSelfUpdate => !isWeb && (isAndroid || isDesktop);

  /// Whether the native `media_kit` / `libmpv` video player is available.
  static bool get supportsNativePlayer => !isWeb;

  /// Whether local file system access (imported playlists, disk caches) works.
  static bool get supportsLocalFiles => !isWeb;

  /// Whether pure-Dart CastV2 discovery and casting are available.
  static bool get supportsCast => !isWeb && !isTV;

  /// Whether the user can add their own Live TV playlists and guides: a
  /// browser refuses most of their servers.
  static bool get supportsOwnPlaylists => !isWeb;

  /// Whether Home can show the sport schedule.
  static bool get supportsSportSchedule => !isWeb;

  /// Whether the app can get notifications: Android phones and tablets, and
  /// the web app opened from its own icon (iPhones allow no other).
  static bool get supportsPush => isWeb
      ? _isInstalledWebAppOverrideForTesting ?? _isInstalledWebApp
      : isAndroid && !isTV;

  /// Allows tests to simulate the web app opened from its own icon.
  @visibleForTesting
  static void setInstalledWebAppForTesting(bool? value) {
    _isInstalledWebAppOverrideForTesting = value;
  }

  /// Whether problems can be reported from the app: a TV has no easy way to
  /// type or to pick a picture.
  static bool get supportsProblemReports => !isTV;

  /// Whether third-party external reviews (outside the user's own) are enabled.
  static bool get supportsExternalReviews => !isWeb;
}
