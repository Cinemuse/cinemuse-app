import 'package:web/web.dart' as web;

/// Opened from its own icon (added to the Home Screen or installed), not in
/// a browser tab.
bool isInstalledWebApp() =>
    web.window.matchMedia('(display-mode: standalone)').matches;
