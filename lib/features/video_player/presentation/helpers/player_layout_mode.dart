import 'package:cinemuse_app/core/presentation/theme/breakpoints.dart';
import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Shared layout rules for video player controls across touch, TV, and desktop.
abstract final class PlayerLayoutMode {
  /// Touch phones and tablets. Not by width: a phone in landscape is as wide
  /// as a TV, and Android TV has no touch screen.
  static bool get isTouchPlatform =>
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS) &&
      !PlatformInfo.isTV;

  /// True on phones, tablets, mobile Web, and narrow desktop/Web windows.
  static bool isCompactControls(BuildContext context) =>
      isTouchPlatform || Breakpoints.isCompact(context);

  /// True on desktop and desktop Web windows wide enough for the inline bar.
  static bool showsVolumeControl(BuildContext context) =>
      !isTouchPlatform && !PlatformInfo.isTV && !Breakpoints.isCompact(context);
}
