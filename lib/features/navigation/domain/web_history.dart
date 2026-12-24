import 'package:flutter/foundation.dart';

/// The browser tab's address and its list of steps (Back and Forward).
abstract class WebHistory {
  /// The address after the site's name, with its choices (`?…`).
  String get path;

  /// The page the player on this step was opened from: Back goes there. Null
  /// on a page, and on a player just opened from a link.
  String? get openedFrom;

  /// A new step, unless [path] is already the address.
  void push(String path, {String? openedFrom});

  /// Another address for the current step.
  void replace(String path, {String? openedFrom});

  void back();

  /// Calls [onChange] after Back or Forward. Returns how to stop.
  VoidCallback listen(VoidCallback onChange);
}
