import 'package:cinemuse_app/features/explore/application/explore_providers.dart';
import 'package:cinemuse_app/features/navigation/application/nav_providers.dart';
import 'package:cinemuse_app/features/navigation/application/web_url_bridge.dart';
import 'package:cinemuse_app/features/navigation/domain/web_history.dart';
import 'package:cinemuse_app/features/navigation/domain/web_route.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Both kept for the session, like the navigators they follow.
final webHistoryProvider = Provider<WebHistory>((ref) => createWebHistory());

final webAddressSyncProvider = Provider<WebAddressSync>(WebAddressSync.new);

/// Keeps the browser's address on what the app shows: the open page, or the
/// player over it. Web only.
///
/// A page and a player are each one step of the browser's Back. The next
/// episode, another channel and another choice in an Explore list change the
/// step's address instead, so Back always leaves the player.
class WebAddressSync {
  WebAddressSync(this._ref);

  final Ref _ref;

  WebHistory get _history => _ref.read(webHistoryProvider);

  /// Follows the shell's navigator: the pages.
  late final NavigatorObserver pageObserver = _RouteObserver(
    onPush: _onPagePushed,
    onPop: (route) {
      _pages.remove(route);
      if (!_isFollowingBrowser) _history.replace(pagePath);
    },
    onRemove: _pages.remove,
  );

  /// Follows the app's own navigator: the player is its only named page.
  late final NavigatorObserver playerObserver = _RouteObserver(
    onPush: _onPlayerPushed,
    onPop: _onPlayerClosed,
    onRemove: _onPlayerClosed,
  );

  /// The named pages open over the tabs, the top one last.
  final _pages = <Route<dynamic>>[];
  Route<dynamic>? _player;
  bool _isFollowingBrowser = false;

  bool get isPlayerOpen => _player != null;

  /// The address of the open page, also while the player covers it.
  String get pagePath => _pathAt(_pages.length - 1);

  /// The address of the page Back would show, or null on a tab.
  String? get pathBelowPage =>
      _pages.isEmpty ? null : _pathAt(_pages.length - 2);

  String _pathAt(int index) {
    if (index < 0) return AppWebRoute.forTab(_ref.read(navIndexProvider)).path;
    final name = _pages[index].settings.name!;
    // The list's choices change while it is open.
    return AppWebRoute.parse(name) is ExploreListWebRoute
        ? exploreListPath
        : name;
  }

  /// The address of an Explore list with the current choices.
  String get exploreListPath => ExploreListWebRoute(
    type: _ref.read(exploreMediaTypeProvider),
    filters: _ref.read(exploreFiltersProvider),
  ).path;

  /// Runs [change] without touching the address: the browser already moved.
  void followBrowser(VoidCallback change) {
    _isFollowingBrowser = true;
    try {
      change();
    } finally {
      _isFollowingBrowser = false;
    }
  }

  /// A tab was opened.
  void tabOpened() {
    if (_isFollowingBrowser || isPlayerOpen || _pages.isNotEmpty) return;
    _history.push(pagePath);
  }

  /// Another choice in the open Explore list.
  void exploreChoicesChanged() {
    if (_isFollowingBrowser || isPlayerOpen || _pages.isEmpty) return;
    if (AppWebRoute.parse(_pages.last.settings.name!) is ExploreListWebRoute) {
      _history.replace(exploreListPath);
    }
  }

  /// The open player shows something else: another channel, or the episode it
  /// found for a series.
  void playerShows(String path) {
    if (!isPlayerOpen) return;
    _history.replace(path, openedFrom: _history.openedFrom);
  }

  /// The address names a player that can't open: its page stays.
  void playerNotOpened() {
    if (!isPlayerOpen) _leavePlayerStep();
  }

  void _onPagePushed(Route<dynamic> route) {
    if (!_isNamed(route)) return;
    _pages.add(route);
    if (!_isFollowingBrowser) _history.push(pagePath);
  }

  void _onPlayerPushed(Route<dynamic> route) {
    if (!_isNamed(route)) return;
    // The next episode opens before the player it replaces closes.
    final isReplacing = isPlayerOpen;
    _player = route;
    final path = route.settings.name!;
    if (isReplacing) {
      playerShows(path);
    } else {
      _history.push(path, openedFrom: pagePath);
    }
  }

  void _onPlayerClosed(Route<dynamic> route) {
    if (route != _player) return;
    _player = null;
    if (!_isFollowingBrowser) _leavePlayerStep();
  }

  void _leavePlayerStep() {
    // Back to the step it was opened from, not one more step on that page.
    if (_history.openedFrom != null) {
      _history.back();
    } else {
      _history.replace(pagePath);
    }
  }

  /// Sheets and menus have no name, and a navigator's first page is "/".
  static bool _isNamed(Route<dynamic> route) {
    final name = route.settings.name;
    return name != null && name != '/';
  }
}

class _RouteObserver extends NavigatorObserver {
  final ValueChanged<Route<dynamic>> onPush;
  final ValueChanged<Route<dynamic>> onPop;
  final ValueChanged<Route<dynamic>> onRemove;

  _RouteObserver({
    required this.onPush,
    required this.onPop,
    required this.onRemove,
  });

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      onPush(route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      onPop(route);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      onRemove(route);
}
