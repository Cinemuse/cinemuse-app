import 'package:flutter/widgets.dart';

/// Passes [child] through untouched on platforms without a frameless window.
class WindowDragArea extends StatelessWidget {
  final Widget child;

  const WindowDragArea({super.key, required this.child});

  @override
  Widget build(BuildContext context) => child;
}
