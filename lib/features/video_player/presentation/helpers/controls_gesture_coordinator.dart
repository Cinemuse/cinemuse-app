import 'package:flutter/widgets.dart';

/// Tracks double-tap location to decide backward vs. forward seek side.
class ControlsGestureCoordinator {
  Offset? _doubleTapPosition;

  void onDoubleTapDown(TapDownDetails details) {
    _doubleTapPosition = details.localPosition;
  }

  void onDoubleTap({
    required double screenWidth,
    required ValueChanged<bool> onSkip,
  }) {
    if (_doubleTapPosition != null) {
      final isForward = _doubleTapPosition!.dx >= screenWidth / 2;
      onSkip(isForward);
    }
  }
}
