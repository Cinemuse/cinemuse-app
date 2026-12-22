import 'package:flutter/widgets.dart';
import 'package:window_manager/window_manager.dart';

/// Lets users drag the frameless desktop window by [child].
class WindowDragArea extends StatelessWidget {
  final Widget child;

  const WindowDragArea({super.key, required this.child});

  @override
  Widget build(BuildContext context) => DragToMoveArea(child: child);
}
