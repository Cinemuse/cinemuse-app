import 'package:cinemuse_app/features/navigation/domain/web_history.dart';
import 'package:flutter/foundation.dart';

void configureWebUrlStrategy() {}

WebHistory createWebHistory() => const _NoWebHistory();

void leaveToWebPage(String path) {}

/// Outside a browser there is no address to keep.
class _NoWebHistory implements WebHistory {
  const _NoWebHistory();

  @override
  String get path => '/';

  @override
  String? get openedFrom => null;

  @override
  void push(String path, {String? openedFrom}) {}

  @override
  void replace(String path, {String? openedFrom}) {}

  @override
  void back() {}

  @override
  VoidCallback listen(VoidCallback onChange) => () {};
}
