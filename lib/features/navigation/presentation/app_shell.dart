import 'dart:async';

import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cinemuse_app/features/home/presentation/home_screen.dart';
import 'package:cinemuse_app/features/explore/application/explore_providers.dart';
import 'package:cinemuse_app/features/explore/presentation/pages/explore_list_screen.dart';
import 'package:cinemuse_app/features/explore/presentation/pages/explore_screen.dart';
import 'package:cinemuse_app/features/intro/presentation/intro_screen.dart';
import 'package:cinemuse_app/features/media/presentation/media_details_screen.dart';
import 'package:cinemuse_app/features/media/presentation/person_details_screen.dart';
import 'package:cinemuse_app/features/navigation/presentation/navbar.dart';
import 'package:cinemuse_app/features/profile/presentation/profile_hub.dart';
import 'package:cinemuse_app/features/profile/presentation/watch_history_screen.dart';
import 'package:cinemuse_app/core/presentation/theme/breakpoints.dart';
import 'package:cinemuse_app/features/search/presentation/search_overlay.dart';
import 'package:cinemuse_app/features/navigation/application/back_navigation_notifier.dart';
import 'package:cinemuse_app/features/navigation/application/nav_providers.dart';
import 'package:cinemuse_app/features/navigation/application/web_address_sync.dart';
import 'package:cinemuse_app/features/navigation/domain/web_route.dart';
import 'package:cinemuse_app/features/navigation/presentation/bottom_navbar.dart';
import 'package:cinemuse_app/features/notifications/presentation/push_messages.dart';
import 'package:cinemuse_app/features/settings/application/settings_service.dart';
import 'package:cinemuse_app/features/settings/presentation/settings_category.dart';
import 'package:cinemuse_app/features/settings/presentation/settings_screen.dart';
import 'package:cinemuse_app/features/settings/presentation/widgets/save_settings.dart';
import 'package:cinemuse_app/features/live_tv/presentation/live_tv_screen.dart';
import 'package:cinemuse_app/features/video_player/presentation/video_player_screen.dart';
import 'package:cinemuse_app/features/updates/application/update_service.dart';
import 'package:cinemuse_app/features/updates/application/update_required_provider.dart';
import 'package:cinemuse_app/features/updates/presentation/update_messages.dart';
import 'package:cinemuse_app/features/updates/presentation/update_required_screen.dart';
import 'package:cinemuse_app/features/streaming/anime/anime_mapping_sync_service.dart';
import 'package:cinemuse_app/core/error/error_service.dart';
import 'package:cinemuse_app/shared/widgets/app_snackbar.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';

class AppShell extends ConsumerStatefulWidget {
  /// Stand-in tabs, so a test can check the shell without the real screens.
  @visibleForTesting
  final List<Widget>? tabsForTesting;

  const AppShell({super.key, this.tabsForTesting});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  VoidCallback? _stopListening;
  bool _isIntroShown = false;
  bool _isSearchOpen = false;

  /// The page on screen under the navbar; a sheet, a menu or the search over
  /// it doesn't count.
  Route<dynamic>? _topPage;
  late final _topPageObserver = _TopPageObserver(_onTopPageChanged);
  late final _address = ref.read(webAddressSyncProvider);

  // In NavTab order.
  late final List<Widget> _screens =
      widget.tabsForTesting ??
      [
        const HomeScreen(),
        const ExploreScreen(),
        PlatformInfo.isWeb ? const _LiveTvOnceOpened() : const LiveTvScreen(),
        const ProfileHub(),
      ];

  @override
  void initState() {
    super.initState();
    if (PlatformInfo.isWeb) {
      _stopListening = ref.read(webHistoryProvider).listen(_onBrowserMoved);
    }
    // After the frame: a page can't be opened while this one is built.
    ref.listenManual(settingsProvider.select((s) => s.introPending), (
      _,
      isPending,
    ) {
      if (!isPending) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_showIntro()); // shows its own error
      });
    }, fireImmediately: true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (PlatformInfo.supportsNativePlayer) {
        // Background sync for anime mappings
        ref.read(animeMappingSyncServiceProvider).checkAndSync();
      }
      if (PlatformInfo.isWeb) {
        final pending = ref.read(pendingWebRouteProvider);
        if (pending != null) {
          ref.read(pendingWebRouteProvider.notifier).set(null);
          _openFirstRoute(pending);
        }
      }
    });
  }

  @override
  void dispose() {
    _stopListening?.call();
    super.dispose();
  }

  /// A new account's intro, once per start until it is finished or skipped.
  Future<void> _showIntro() async {
    if (!mounted || _isIntroShown) return;
    final navigator = Navigator.of(context, rootNavigator: true);
    // Opened from a link to a video: the intro waits for the next start.
    if (navigator.canPop()) return;
    _isIntroShown = true;
    final isDone = await navigator.push(IntroScreen.route()) ?? false;
    if (!isDone || !mounted) return;
    await runSettingsSave(
      context,
      ref,
      (settings) =>
          settings.updateSettings((s) => s.copyWith(introPending: false)),
    );
  }

  /// The address the app was opened at: a link, or a refreshed page.
  void _openFirstRoute(AppWebRoute route) {
    final history = ref.read(webHistoryProvider);
    if (route is! PlayerPageWebRoute) {
      _showPage(route);
      history.replace(route.path);
      return;
    }
    final openedFrom = history.openedFrom;
    if (openedFrom != null) {
      _showPage(AppWebRoute.parse(openedFrom));
      history.replace(route.path, openedFrom: openedFrom);
    } else {
      // From a link: the browser's Back needs a page to go to.
      _showPage(route.below);
      history.replace(route.below.path);
      history.push(route.path, openedFrom: route.below.path);
    }
    _openPlayer(route);
  }

  /// The browser's Back or Forward.
  void _onBrowserMoved() {
    if (!mounted) return;
    final history = ref.read(webHistoryProvider);
    final route = AppWebRoute.parse(history.path);
    _closePlayer();
    if (route is PlayerPageWebRoute) {
      final openedFrom = history.openedFrom;
      _showPage(
        openedFrom == null ? route.below : AppWebRoute.parse(openedFrom),
      );
      _openPlayer(route);
    } else {
      _showPage(route);
    }
  }

  /// Closes the player and any sheet over the shell, for a page the address
  /// already names.
  void _closePlayer() => _address.followBrowser(
    () => Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst),
  );

  /// The address already says [route].
  void _openPlayer(PlayerPageWebRoute route) {
    final VideoPlayerScreen player;
    switch (route) {
      case ChannelWebRoute(:final channelId):
        // Live TV opens it once it has its channels.
        ref.read(channelToOpenProvider.notifier).set(channelId);
        return;
      case PlayerWebRoute():
        player = VideoPlayerScreen(
          queryId: route.mediaId,
          type: route.mediaType,
          season: route.season,
          episode: route.episode,
        );
      case TrailerWebRoute():
        player = VideoPlayerScreen(
          queryId: route.youtubeId,
          type: 'youtube',
          loadingMessage: AppLocalizations.of(context)!.playerResolvingYoutube,
        );
    }
    unawaited(
      Navigator.of(
        context,
        rootNavigator: true,
      ).push(player.toRoute(webPath: route.path)),
    );
  }

  /// Shows [route]'s page; the address is the caller's job.
  void _showPage(AppWebRoute route) {
    ref.read(channelToOpenProvider.notifier).set(null);
    _address.followBrowser(() {
      final navigator = ref.read(shellNavigatorKeyProvider).currentState;
      // A sheet over the page.
      navigator?.popUntil((r) => r is PageRoute);
      if (_address.pagePath == route.path) return;
      // Back to the page below, left as it was.
      if (_address.pathBelowPage == route.path) {
        navigator?.pop();
        return;
      }
      _openPage(route, navigator);
    });
  }

  void _openPage(AppWebRoute route, NavigatorState? navigator) {
    switch (route) {
      case HomeWebRoute():
        navigator?.popUntil((r) => r.isFirst);
        ref.read(navIndexProvider.notifier).set(NavTab.home);
      case ExploreWebRoute():
        navigator?.popUntil((r) => r.isFirst);
        ref.read(navIndexProvider.notifier).set(NavTab.explore);
      case ExploreListWebRoute(:final type, :final filters):
        navigator?.popUntil((r) => r.isFirst);
        ref.read(navIndexProvider.notifier).set(NavTab.explore);
        ref.read(exploreMediaTypeProvider.notifier).select(type);
        ref.read(exploreFiltersProvider.notifier).start(filters);
        navigator?.push(
          MaterialPageRoute(
            settings: route.routeSettings,
            builder: (_) => const ExploreListScreen(),
          ),
        );
      case LiveTvWebRoute():
        navigator?.popUntil((r) => r.isFirst);
        ref.read(navIndexProvider.notifier).set(NavTab.liveTv);
      case LibraryWebRoute():
        navigator?.popUntil((r) => r.isFirst);
        ref.read(navIndexProvider.notifier).set(NavTab.profile);
      case SettingsWebRoute():
        navigator?.popUntil((r) => r.isFirst);
        navigator?.push(
          MaterialPageRoute(
            settings: route.routeSettings,
            builder: (_) => const SettingsScreen(),
          ),
        );
      case SettingsUpdatesWebRoute():
        navigator?.popUntil((r) => r.isFirst);
        navigator?.push(
          MaterialPageRoute(
            settings: route.routeSettings,
            builder: (_) => const SettingsScreen(
              initialCategory: SettingsCategory.infoUpdates,
            ),
          ),
        );
      case WatchHistoryWebRoute():
        navigator?.popUntil((r) => r.isFirst);
        navigator?.push(
          MaterialPageRoute(
            settings: route.routeSettings,
            builder: (_) => const WatchHistoryScreen(),
          ),
        );
      case MediaDetailsWebRoute(:final mediaId, :final mediaType):
        navigator?.popUntil((r) => r.isFirst);
        navigator?.push(
          MaterialPageRoute(
            settings: route.routeSettings,
            builder: (_) =>
                MediaDetailsScreen(mediaId: mediaId, mediaType: mediaType),
          ),
        );
      case PersonDetailsWebRoute(:final personId):
        navigator?.popUntil((r) => r.isFirst);
        navigator?.push(
          MaterialPageRoute(
            settings: route.routeSettings,
            builder: (_) => PersonDetailsScreen(personId: personId),
          ),
        );
      // The caller opens these over their page.
      case PlayerPageWebRoute():
        break;
    }
  }

  /// A tapped notification: its page, over whatever is open (a player or a
  /// sheet closes).
  void _openNotificationPage(String path) {
    if (!mounted) return;
    final route = AppWebRoute.parse(path);
    final wasPlayerOpen = _address.isPlayerOpen;
    _closePlayer();
    _showPage(route);
    final history = ref.read(webHistoryProvider);
    // The page takes the closed player's step.
    wasPlayerOpen ? history.replace(route.path) : history.push(route.path);
  }

  void _handleBack({required bool canExitApp}) {
    final outcome = ref
        .read(backNavigationProvider.notifier)
        .handleBack(canExitApp: canExitApp);
    switch (outcome) {
      case BackOutcome.handled:
        break;
      case BackOutcome.confirmExit:
        AppSnackBar.show(
          context,
          message: AppLocalizations.of(context)!.shellPressBackAgainToExit,
          duration: BackNavigationNotifier.exitWindow,
        );
      case BackOutcome.exit:
        // Closes the Android activity; the app has nothing to await after it.
        unawaited(SystemNavigator.pop());
    }
  }

  void _onDestinationSelected(
    int index,
    GlobalKey<NavigatorState> shellNavigatorKey,
  ) {
    ref.read(navIndexProvider.notifier).set(index);
    final navigator = shellNavigatorKey.currentState;
    if (navigator != null && navigator.canPop()) {
      navigator.popUntil((route) => route.isFirst);
    }
    if (PlatformInfo.isWeb) _address.tabOpened();
  }

  /// The focus of the page opened over the tabs (a title page, Settings), or
  /// null when only the tabs are showing.
  FocusScopeNode? _openPageScope(GlobalKey<NavigatorState> shellNavigatorKey) {
    final navigator = shellNavigatorKey.currentState;
    if (navigator == null || !navigator.canPop()) return null;
    // Flutter takes the pages below the top one out of the arrow moves.
    for (final child in navigator.focusNode.children) {
      if (child is FocusScopeNode &&
          !child.skipTraversal &&
          child.canRequestFocus) {
        return child;
      }
    }
    return null;
  }

  /// Down from the navbar onto the open page: where the focus was on it, or
  /// its top item the first time.
  bool _focusOpenPage(GlobalKey<NavigatorState> shellNavigatorKey) {
    final scope = _openPageScope(shellNavigatorKey);
    if (scope == null) return false;
    if (scope.focusedChild != null) {
      scope.requestFocus();
    } else {
      scope.focusInDirection(TraversalDirection.down);
    }
    return true;
  }

  /// Up with nothing above on an open page goes to the navbar. The tabs
  /// wire Up themselves, so on a tab this only covers Up with nothing
  /// focused yet.
  KeyEventResult _onOpenPageKey(
    KeyEvent event, {
    required bool isCompact,
    required GlobalKey<NavigatorState> shellNavigatorKey,
  }) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey != LogicalKeyboardKey.arrowUp ||
        isCompact ||
        _isSearchOpen) {
      return KeyEventResult.ignored;
    }
    final focused = FocusManager.instance.primaryFocus;
    if (_openPageScope(shellNavigatorKey) == null) {
      return _focusTabTop(focused);
    }
    if (focused != null && focused.focusInDirection(TraversalDirection.up)) {
      return KeyEventResult.handled;
    }
    final focusNavbar = ref.read(topNavbarFocusActionProvider);
    if (focusNavbar == null) return KeyEventResult.ignored;
    _showPageTop(focused);
    focusNavbar();
    return KeyEventResult.handled;
  }

  /// Just after the app opens no item on the tab has the focus yet, and
  /// Flutter would answer Up with the tab's lowest item (Home's last row):
  /// it goes where Down from the navbar goes instead.
  KeyEventResult _focusTabTop(FocusNode? focused) {
    if (focused is! FocusScopeNode || focused.focusedChild != null) {
      return KeyEventResult.ignored;
    }
    final focusTab = ref.read(
      pageContentFocusActionsProvider,
    )[ref.read(navIndexProvider)];
    if (focusTab == null) return KeyEventResult.ignored;
    focusTab();
    return KeyEventResult.handled;
  }

  /// No stop is left above: this is the keys' only way back to the top of
  /// the page, its title or photo.
  void _showPageTop(FocusNode? focused) {
    final context = focused?.context;
    if (context == null) return;
    Scrollable.maybeOf(context, axis: Axis.vertical)?.position.animateTo(
      0,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
    );
  }

  void _openSettings(GlobalKey<NavigatorState> shellNavigatorKey) {
    final navigator = shellNavigatorKey.currentState;
    if (navigator == null) return;
    // The search, or a menu, over the page.
    navigator.popUntil((r) => r is PageRoute);
    if (_isSettingsOpen) return;
    navigator.push(
      MaterialPageRoute(
        settings: const RouteSettings(name: AppWebRoute.settingsPath),
        builder: (_) => const SettingsScreen(),
      ),
    );
  }

  bool get _isSettingsOpen {
    final path = _topPage?.settings.name;
    return path == AppWebRoute.settingsPath ||
        path == AppWebRoute.settingsUpdatesPath;
  }

  void _onTopPageChanged(Route<dynamic> page) {
    final wasSettingsOpen = _isSettingsOpen;
    _topPage = page;
    // The navigator's first page arrives while the shell is being built.
    if (_isSettingsOpen != wasSettingsOpen) setState(() {});
  }

  Future<void> _openSearch(GlobalKey<NavigatorState> shellNavigatorKey) async {
    if (_isSearchOpen) return;
    final focused = FocusManager.instance.primaryFocus;
    final page = _topPage;
    final tab = ref.read(navIndexProvider);
    setState(() => _isSearchOpen = true);
    await SearchOverlay.show(
      context,
      navigator: shellNavigatorKey.currentState,
    );
    if (!mounted) return;
    setState(() => _isSearchOpen = false);
    // Closed without going anywhere: the remote is back on the search icon.
    // Flutter only gives the focus back inside the page below.
    if (_topPage == page && ref.read(navIndexProvider) == tab) {
      focused?.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = ref.watch(navIndexProvider);
    // One rule for the whole shell (REV-51): the navbar gets the same answer.
    final isCompact = Breakpoints.isCompact(context);
    final shellNavigatorKey = ref.watch(shellNavigatorKeyProvider);

    ref.listen(navIndexProvider, (previous, next) {
      if (!PlatformInfo.isWeb) return;
      // Left before Live TV had its channels: the one asked for stays closed.
      if (next != NavTab.liveTv) {
        ref.read(channelToOpenProvider.notifier).set(null);
      }
      _address.tabOpened();
    });
    if (PlatformInfo.isWeb) {
      ref.listen(
        exploreFiltersProvider,
        (_, _) => _address.exploreChoicesChanged(),
      );
      ref.listen(
        exploreMediaTypeProvider,
        (_, _) => _address.exploreChoicesChanged(),
      );
    }

    // Global Error Listener
    ref.listen(errorServiceProvider, (previous, next) {
      if (next != null) {
        AppSnackBar.show(context, message: next.message, isError: true);
        // Consume the error so it doesn't re-trigger
        ref.read(errorServiceProvider.notifier).consume();
      }
    });

    final isUpdateRequired =
        ref.watch(updatesShownProvider) &&
        (ref.watch(updateRequiredProvider).value ?? false);
    return UpdateMessages(
      showsMessages: !isUpdateRequired,
      child: isUpdateRequired
          ? const UpdateRequiredScreen()
          : PushMessages(
              onOpen: _openNotificationPage,
              child: _buildShell(
                currentIndex: currentIndex,
                isCompact: isCompact,
                shellNavigatorKey: shellNavigatorKey,
              ),
            ),
    );
  }

  Widget _buildShell({
    required int currentIndex,
    required bool isCompact,
    required GlobalKey<NavigatorState> shellNavigatorKey,
  }) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) async {
          if (didPop) return;
          // Only the Android Back button / gesture gets here.
          _handleBack(canExitApp: true);
        },
        child: Focus(
          autofocus: false,
          onKeyEvent: (node, event) {
            if (event is! KeyDownEvent) return KeyEventResult.ignored;
            final key = event.logicalKey;
            if (key == LogicalKeyboardKey.escape) {
              _handleBack(canExitApp: false);
              return KeyEventResult.handled;
            }
            // TV remote Back / gamepad B: same as the Android Back button.
            if (key == LogicalKeyboardKey.goBack ||
                key == LogicalKeyboardKey.gameButtonB) {
              _handleBack(canExitApp: PlatformInfo.isAndroid);
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: Scaffold(
            backgroundColor: Colors.black, // Match "bg-primary"
            bottomNavigationBar: isCompact
                ? AppBottomNavbar(
                    currentIndex: currentIndex,
                    onTap: (index) =>
                        _onDestinationSelected(index, shellNavigatorKey),
                  )
                : null,
            body: _buildBody(
              currentIndex: currentIndex,
              isCompact: isCompact,
              shellNavigatorKey: shellNavigatorKey,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody({
    required int currentIndex,
    required bool isCompact,
    required GlobalKey<NavigatorState> shellNavigatorKey,
  }) {
    return Column(
      children: [
        AppNavbar(
          currentIndex: currentIndex,
          isCompact: isCompact,
          isSettingsOpen: _isSettingsOpen,
          isSearchOpen: _isSearchOpen,
          onTap: (index) => _onDestinationSelected(index, shellNavigatorKey),
          onSettingsTap: () => _openSettings(shellNavigatorKey),
          onSearchTap: () => unawaited(_openSearch(shellNavigatorKey)),
          onFocusOpenPage: () => _focusOpenPage(shellNavigatorKey),
        ),
        Expanded(
          child: Focus(
            canRequestFocus: false,
            skipTraversal: true,
            onKeyEvent: (_, event) => _onOpenPageKey(
              event,
              isCompact: isCompact,
              shellNavigatorKey: shellNavigatorKey,
            ),
            child: _buildNavigator(shellNavigatorKey),
          ),
        ),
      ],
    );
  }

  Widget _buildNavigator(GlobalKey<NavigatorState> shellNavigatorKey) {
    return Navigator(
      key: shellNavigatorKey,
      observers: [
        _topPageObserver,
        if (PlatformInfo.isWeb) _address.pageObserver,
      ],
      onGenerateRoute: (settings) {
        return MaterialPageRoute(
          settings: settings,
          builder: (context) => Consumer(
            builder: (context, ref, child) {
              final index = ref.watch(navIndexProvider);
              return IndexedStack(index: index, children: _screens);
            },
          ),
        );
      },
    );
  }
}

/// Tells which page is on top each time it changes.
class _TopPageObserver extends NavigatorObserver {
  final ValueChanged<Route<dynamic>> onChanged;

  _TopPageObserver(this.onChanged);

  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    if (topRoute is PageRoute) onChanged(topRoute);
  }
}

/// Live TV in a browser: loaded when its tab is first opened, because the
/// guide is a big download that a browser doesn't keep.
class _LiveTvOnceOpened extends ConsumerStatefulWidget {
  const _LiveTvOnceOpened();

  @override
  ConsumerState<_LiveTvOnceOpened> createState() => _LiveTvOnceOpenedState();
}

class _LiveTvOnceOpenedState extends ConsumerState<_LiveTvOnceOpened> {
  bool _isOpened = false;

  @override
  Widget build(BuildContext context) {
    _isOpened = _isOpened || ref.watch(navIndexProvider) == NavTab.liveTv;
    return _isOpened ? const LiveTvScreen() : const SizedBox.shrink();
  }
}
