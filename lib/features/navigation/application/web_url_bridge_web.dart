import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/foundation.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:web/web.dart' as web;

/// Keeps path-based URLs while stopping Flutter's root Navigator from rewriting
/// browser history when opening sheets, dialogs, or the video player.
class _AppManagedPathUrlStrategy extends PathUrlStrategy {
  _AppManagedPathUrlStrategy();

  @override
  VoidCallback addPopStateListener(ui_web.PopStateListener fn) => () {};

  @override
  void pushState(Object? state, String title, String url) {}

  @override
  void replaceState(Object? state, String title, String url) {}

  @override
  Future<void> go(int count) async {}
}

void configureWebUrlStrategy() {
  setUrlStrategy(_AppManagedPathUrlStrategy());
}

String currentWebPath() => web.window.location.pathname;

void pushWebPath(String path) {
  if (web.window.location.pathname != path) {
    web.window.history.pushState(null, '', path);
  }
}

void replaceWebPath(String path) {
  if (web.window.location.pathname != path) {
    web.window.history.replaceState(null, '', path);
  }
}

/// Leaves the app for another page of the website, in the same tab: the
/// browser's Back comes back to the app.
void leaveToWebPage(String path) => web.window.location.assign(path);

VoidCallback listenWebPopState(void Function(String path) onPath) {
  final listener = ((web.Event _) {
    onPath(web.window.location.pathname);
  }).toJS;
  web.window.addEventListener('popstate', listener);
  return () => web.window.removeEventListener('popstate', listener);
}
