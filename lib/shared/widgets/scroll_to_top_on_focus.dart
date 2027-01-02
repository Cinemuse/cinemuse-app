import 'dart:async';

import 'package:flutter/widgets.dart';

/// Scrolls the page back to its top when the focus enters [child], the top
/// controls of a page: what is above them (a name, a picture) can't take the
/// focus, so the arrows alone would leave it out of sight.
class ScrollToTopOnFocus extends StatelessWidget {
  final Widget child;

  const ScrollToTopOnFocus({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (hasFocus) {
        final position = Scrollable.maybeOf(context)?.position;
        if (!hasFocus || position == null || position.pixels <= 0) return;
        unawaited(
          position.animateTo(
            0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
          ),
        );
      },
      child: child,
    );
  }
}
