import 'dart:async';
import 'dart:io' as io;

import 'package:cinemuse_app/features/settings/application/local_settings_service.dart';
import 'package:cinemuse_app/features/updates/data/linux_menu_entry.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

Future<void> initializeDesktopWindowManager() async {
  if (io.Platform.isWindows || io.Platform.isLinux) {
    await windowManager.ensureInitialized();
  }
}

Future<bool> configureDesktopWindow() async {
  if (!io.Platform.isWindows && !io.Platform.isLinux) return false;
  final startsFullScreen = await LocalSettingsNotifier.readStartFullScreen();
  const windowOptions = WindowOptions(
    size: Size(1280, 720),
    // Narrower, the top bar and the Library stats don't fit.
    minimumSize: Size(900, 600),
    center: true,
    backgroundColor: Colors.transparent,
    skipTaskbar: false,
    titleBarStyle: TitleBarStyle.hidden,
    title: 'Cinemuse',
  );

  await windowManager.waitUntilReadyToShow(windowOptions, () async {
    // Linux taskbars show the window's own picture; on Windows the logo is
    // built into the program file. A small copy, because X11 silently refuses
    // a window icon over about 250 x 250.
    if (io.Platform.isLinux) {
      await windowManager.setIcon('assets/logo-128.png');
    }
    // Before showing, so a window never flashes first.
    if (startsFullScreen) await windowManager.setFullScreen(true);
    await windowManager.show();
    await windowManager.focus();
  });
  return startsFullScreen;
}

void registerLinuxDesktopEntry() {
  // A debug build is run from the code folder and isn't the installed app.
  // Not awaited: the app shouldn't wait for it, and it never throws.
  if (io.Platform.isLinux && !kDebugMode) {
    unawaited(
      addLinuxMenuEntry(
        exePath: io.Platform.resolvedExecutable,
        environment: io.Platform.environment,
      ),
    );
  }
}
