import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:cinemuse_app/features/navigation/domain/web_history.dart';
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

WebHistory createWebHistory() => const _BrowserHistory();

/// Leaves the app for another page of the website, in the same tab: the
/// browser's Back comes back to the app.
void leaveToWebPage(String path) => web.window.location.assign(path);

class _BrowserHistory implements WebHistory {
  const _BrowserHistory();

  @override
  String get path =>
      '${web.window.location.pathname}${web.window.location.search}';

  @override
  String? get openedFrom {
    final state = web.window.history.state;
    return state.isA<JSString>() ? (state as JSString).toDart : null;
  }

  @override
  void push(String path, {String? openedFrom}) {
    if (this.path == path) return;
    web.window.history.pushState(openedFrom?.toJS, '', path);
  }

  @override
  void replace(String path, {String? openedFrom}) {
    if (this.path == path && this.openedFrom == openedFrom) return;
    web.window.history.replaceState(openedFrom?.toJS, '', path);
  }

  @override
  void back() => web.window.history.back();

  @override
  VoidCallback listen(VoidCallback onChange) {
    final listener = ((web.Event _) => onChange()).toJS;
    web.window.addEventListener('popstate', listener);
    return () => web.window.removeEventListener('popstate', listener);
  }
}
