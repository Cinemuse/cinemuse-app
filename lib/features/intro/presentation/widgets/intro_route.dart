import 'package:flutter/material.dart';

/// Fades a full page of the intro in over Home.
class IntroRoute<T> extends PageRouteBuilder<T> {
  IntroRoute({required Widget page})
    : super(
        // Keeps Home awake underneath: it takes the new language and the
        // loved titles as they are picked. A covered page is paused by
        // Riverpod, which fails when it wakes up with changed data.
        opaque: false,
        pageBuilder: (_, _, _) => page,
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      );
}
