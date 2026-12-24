import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class BackIntent extends Intent {
  const BackIntent();
}

/// F11: the whole app in or out of full screen (Windows and Linux).
class ToggleFullScreenIntent extends Intent {
  const ToggleFullScreenIntent();
}

/// [defaults] with the arrows moving the focus. In a browser Flutter's own
/// defaults make them scroll the page instead.
Map<ShortcutActivator, Intent> withArrowNavigation(
  Map<ShortcutActivator, Intent> defaults,
) => {
  ...defaults,
  const SingleActivator(LogicalKeyboardKey.arrowUp):
      const DirectionalFocusIntent(TraversalDirection.up),
  const SingleActivator(LogicalKeyboardKey.arrowDown):
      const DirectionalFocusIntent(TraversalDirection.down),
  const SingleActivator(LogicalKeyboardKey.arrowLeft):
      const DirectionalFocusIntent(TraversalDirection.left),
  const SingleActivator(LogicalKeyboardKey.arrowRight):
      const DirectionalFocusIntent(TraversalDirection.right),
};
