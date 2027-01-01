import 'dart:async';

import 'package:cinemuse_app/core/application/provider_retry.dart';
import 'package:cinemuse_app/core/application/settable_notifier.dart';
import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:cinemuse_app/features/explore/application/explore_providers.dart';
import 'package:cinemuse_app/features/explore/domain/explore_filters.dart';
import 'package:cinemuse_app/features/explore/domain/explore_type.dart';
import 'package:cinemuse_app/features/explore/presentation/pages/explore_list_screen.dart';
import 'package:cinemuse_app/features/live_tv/application/live_tv_providers.dart';
import 'package:cinemuse_app/features/live_tv/data/live_link_resolver.dart';
import 'package:cinemuse_app/features/live_tv/domain/channel_model.dart';
import 'package:cinemuse_app/features/live_tv/domain/stream_link.dart';
import 'package:cinemuse_app/features/live_tv/domain/epg_program.dart';
import 'package:cinemuse_app/features/live_tv/presentation/live_tv_screen.dart';
import 'package:cinemuse_app/features/media/application/details_provider.dart';
import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/media/domain/series_domain_service.dart';
import 'package:cinemuse_app/features/media/presentation/media_details_screen.dart';
import 'package:cinemuse_app/features/navigation/application/nav_providers.dart';
import 'package:cinemuse_app/features/navigation/application/web_address_sync.dart';
import 'package:cinemuse_app/features/navigation/domain/web_history.dart';
import 'package:cinemuse_app/features/navigation/domain/web_route.dart';
import 'package:cinemuse_app/features/navigation/presentation/app_shell.dart';
import 'package:cinemuse_app/features/updates/application/update_service.dart';
import 'package:cinemuse_app/features/updates/domain/update_state.dart';
import 'package:cinemuse_app/features/video_player/application/cast_providers.dart';
import 'package:cinemuse_app/features/video_player/application/web_player_controller.dart';
import 'package:cinemuse_app/features/video_player/domain/web_hls_models.dart';
import 'package:cinemuse_app/features/video_player/presentation/video_player_screen.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/web_player_controls.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef _Step = ({String path, String? openedFrom});

/// A browser tab: Back and Forward tell the page a moment later, as real
/// browsers do.
class _Browser implements WebHistory {
  _Browser(String path, {String? openedFrom})
    : steps = [(path: path, openedFrom: openedFrom)];

  /// The tab as a refresh finds it.
  _Browser.refreshed(_Browser old) : steps = [...old.steps], at = old.at;

  final List<_Step> steps;
  int at = 0;
  VoidCallback? _onChange;

  List<String> get paths => [for (final s in steps) s.path];

  @override
  String get path => steps[at].path;

  @override
  String? get openedFrom => steps[at].openedFrom;

  @override
  void push(String path, {String? openedFrom}) {
    if (this.path == path) return;
    steps
      ..removeRange(at + 1, steps.length)
      ..add((path: path, openedFrom: openedFrom));
    at++;
  }

  @override
  void replace(String path, {String? openedFrom}) =>
      steps[at] = (path: path, openedFrom: openedFrom);

  @override
  void back() => _move(-1);
  void forward() => _move(1);

  void _move(int by) => scheduleMicrotask(() {
    if (at + by < 0 || at + by >= steps.length) return;
    at += by;
    _onChange?.call();
  });

  @override
  VoidCallback listen(VoidCallback onChange) {
    _onChange = onChange;
    return () => _onChange = null;
  }
}

class _NoUpdateCheck extends UpdateNotifier {
  @override
  UpdateState build() => UpdateState(status: UpdateStatus.upToDate);

  @override
  Future<void> checkForUpdates() async {}
}

final _links = [StreamLink(url: 'https://tv.example/a', provider: 'Main')];

class _Links extends LiveLinkResolver {
  @override
  Future<String> resolve(String url, String? ask) async => url;
}

/// Plays anything at once; a series without an episode is at S2 E3.
class _Player extends WebPlayerController {
  _Player(super.params);

  @override
  AsyncValue<WebPlayerState> build() {
    unawaited(Future.microtask(_play));
    return const AsyncValue.loading();
  }

  void _play() {
    if (!ref.mounted) return;
    final isTv = params.type == 'tv';
    final season = params.season ?? 2;
    final episode = params.episode ?? 3;
    state = AsyncValue.data(
      WebPlayerState(
        title: 'Video',
        activeSource: WebVideoSource(
          name: 'Site',
          manifestUrl: Uri.parse('https://video.example/${params.queryId}'),
        ),
        // As the real one: a trailer has none.
        resolvedParams: switch (params.type) {
          'youtube' => null,
          'tv' => params.copyWith(season: season, episode: episode),
          _ => params,
        },
        nextEpisode: isTv
            ? NextEpisodeInfo(
                season: season,
                episode: episode + 1,
                title: 'Next',
              )
            : null,
      ),
    );
  }

  @override
  Future<String?> completeAndRetireForNextEpisode() async => null;
}

void main() {
  final channels = [
    Channel(lcn: 1, name: 'Rai 1 HD', logo: '', links: _links),
    Channel(lcn: 5, name: 'Canale 5 +1', logo: '', links: _links),
  ];

  late _Browser browser;
  late ProviderContainer container;

  /// As when the app starts: no channels until the playlists are read.
  final channelList =
      NotifierProvider<SettableNotifier<List<Channel>>, List<Channel>>(
        () => SettableNotifier(const []),
      );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PlatformInfo.setWebForTesting(true);
  });
  tearDown(() => PlatformInfo.setWebForTesting(null));

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// The app opened at the browser's address.
  Future<void> open(WidgetTester tester, _Browser tab) async {
    browser = tab;
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    container = ProviderContainer(
      retry: noProviderRetry,
      overrides: [
        webHistoryProvider.overrideWithValue(tab),
        pendingWebRouteProvider.overrideWith(
          () => SettableNotifier<AppWebRoute?>(AppWebRoute.parse(tab.path)),
        ),
        updateProvider.overrideWith(_NoUpdateCheck.new),
        webPlayerControllerProvider.overrideWith2(_Player.new),
        mediaDetailsProvider.overrideWith(
          (_, _) => Completer<MediaItem?>().future,
        ),
        exploreResultsProvider.overrideWith(_NoResults.new),
        exploreServicesProvider.overrideWith((_) async => const []),
        channelsProvider.overrideWith((ref) async => ref.watch(channelList)),
        liveLinkResolverProvider.overrideWithValue(_Links()),
        epgDataProvider.overrideWith(
          (_) async => const <String, List<EpgProgram>>{},
        ),
        failedLiveTvSourcesProvider.overrideWithValue(
          const AsyncData((playlists: [], guides: [])),
        ),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        key: ValueKey(tab),
        container: container,
        child: MaterialApp(
          navigatorObservers: [
            container.read(webAddressSyncProvider).playerObserver,
          ],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const AppShell(
            tabsForTesting: [
              Text('Home tab'),
              Text('Explore tab'),
              LiveTvScreen(),
              Text('Library tab'),
            ],
          ),
        ),
      ),
    );
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    container.dispose();
    await tester.pump(const Duration(seconds: 10));
  }

  Future<void> refresh(WidgetTester tester) async {
    await close(tester);
    await open(tester, _Browser.refreshed(browser));
  }

  NavigatorState pages() =>
      container.read(shellNavigatorKeyProvider).currentState!;
  NavigatorState app(WidgetTester tester) => Navigator.of(
    tester.element(find.byType(AppShell, skipOffstage: false)),
    rootNavigator: true,
  );

  Future<void> openPage(WidgetTester tester, String path) async {
    unawaited(
      pages().push(
        MaterialPageRoute<void>(
          settings: RouteSettings(name: path),
          builder: (_) => Text('Page $path'),
        ),
      ),
    );
    await settle(tester);
  }

  Future<void> play(WidgetTester tester, VideoPlayerScreen player) async {
    unawaited(app(tester).push(player.toRoute()));
    await settle(tester);
  }

  Future<void> goBack(WidgetTester tester) async {
    browser.back();
    await settle(tester);
  }

  Future<void> nextEpisode(WidgetTester tester) async {
    tester
        .widget<WebPlayerControls>(find.byType(WebPlayerControls))
        .onNextEpisode!();
    await settle(tester);
  }

  final player = find.byType(VideoPlayerScreen);
  VideoPlayerScreen shown(WidgetTester tester) => tester.widget(player);

  const film = VideoPlayerScreen(queryId: '550', type: 'movie');
  const episode = VideoPlayerScreen(
    queryId: '1396',
    type: 'tv',
    season: 1,
    episode: 2,
  );

  group('the player', () {
    testWidgets("the browser's Back closes it, on the page it covered", (
      tester,
    ) async {
      await open(tester, _Browser('/'));
      await openPage(tester, '/movie/550');
      await play(tester, film);
      expect(browser.paths, ['/', '/movie/550', '/movie/550/play']);

      await goBack(tester);

      expect(player, findsNothing);
      // The same page, not one opened again.
      expect(find.text('Page /movie/550'), findsOneWidget);
      expect(browser.path, '/movie/550');
      await close(tester);
    });

    testWidgets("the app's own Back leaves no extra step in the browser", (
      tester,
    ) async {
      await open(tester, _Browser('/'));
      await openPage(tester, '/movie/550');
      await play(tester, film);

      app(tester).pop();
      await settle(tester);

      expect(browser.path, '/movie/550');
      expect(find.text('Page /movie/550'), findsOneWidget);
      await goBack(tester);
      expect(browser.path, '/');
      expect(find.text('Home tab'), findsOneWidget);
      await close(tester);
    });

    testWidgets('Next episode changes the address, and Back still leaves', (
      tester,
    ) async {
      await open(tester, _Browser('/'));
      await openPage(tester, '/tv/1396');
      await play(tester, episode);
      expect(browser.path, '/tv/1396/1/2/play');

      await nextEpisode(tester);
      await nextEpisode(tester);

      expect(shown(tester).episode, 4);
      expect(browser.paths, ['/', '/tv/1396', '/tv/1396/1/4/play']);
      await goBack(tester);
      expect(player, findsNothing);
      expect(find.text('Page /tv/1396'), findsOneWidget);
      await close(tester);
    });

    testWidgets('a series played from a poster gets the episode it found', (
      tester,
    ) async {
      await open(tester, _Browser('/'));
      await play(tester, const VideoPlayerScreen(queryId: '1396', type: 'tv'));

      expect(browser.paths, ['/', '/tv/1396/2/3/play']);
      await goBack(tester);
      expect(find.text('Home tab'), findsOneWidget);
      expect(player, findsNothing);
      await close(tester);
    });

    testWidgets('a refresh plays it again, and Back goes where it was opened', (
      tester,
    ) async {
      await open(tester, _Browser('/'));
      await play(tester, episode);

      await refresh(tester);

      expect(shown(tester).queryId, '1396');
      expect((shown(tester).season, shown(tester).episode), (1, 2));
      // Not from the start: the player looks up where the user was.
      expect(shown(tester).startPosition, isNull);
      expect(browser.paths, ['/', '/tv/1396/1/2/play']);

      await goBack(tester);
      expect(player, findsNothing);
      expect(find.byType(MediaDetailsScreen), findsNothing);
      expect(find.text('Home tab'), findsOneWidget);
      await close(tester);
    });

    testWidgets("from a link, Back goes to the title's page", (tester) async {
      await open(tester, _Browser('/movie/550/play'));
      expect(shown(tester).queryId, '550');
      expect(browser.paths, ['/movie/550', '/movie/550/play']);

      app(tester).pop();
      await settle(tester);

      expect(player, findsNothing);
      expect(
        tester
            .widget<MediaDetailsScreen>(find.byType(MediaDetailsScreen))
            .mediaId,
        '550',
      );
      expect(browser.path, '/movie/550');
      await close(tester);
    });

    testWidgets('Forward opens it again', (tester) async {
      await open(tester, _Browser('/'));
      await openPage(tester, '/movie/550');
      await play(tester, film);
      await goBack(tester);

      browser.forward();
      await settle(tester);

      expect(shown(tester).queryId, '550');
      expect(browser.paths, ['/', '/movie/550', '/movie/550/play']);
      expect(browser.at, 2);
      await close(tester);
    });

    testWidgets('a trailer opens from a link over its title', (tester) async {
      await open(tester, _Browser('/tv/1396/trailer/HhesaQXLuRY'));

      expect(shown(tester).type, 'youtube');
      expect(shown(tester).queryId, 'HhesaQXLuRY');
      expect(browser.paths, ['/tv/1396', '/tv/1396/trailer/HhesaQXLuRY']);
      await close(tester);
    });
  });

  group('a Live TV channel', () {
    testWidgets('opens from a link once the channels are there', (
      tester,
    ) async {
      await open(tester, _Browser('/live/canale-5-+1'));
      expect(player, findsNothing);
      expect(browser.path, '/live/canale-5-+1');

      container.read(channelList.notifier).set(channels);
      await settle(tester);

      expect(shown(tester).channel!.name, 'Canale 5 +1');
      expect(browser.paths, ['/live', '/live/canale-5-+1']);

      container.read(selectedChannelProvider.notifier).select(channels.first);
      await settle(tester);
      expect(browser.paths, ['/live', '/live/rai-1']);

      await goBack(tester);
      expect(player, findsNothing);
      expect(browser.path, '/live');
      expect(container.read(navIndexProvider), NavTab.liveTv);
      await close(tester);
    });

    testWidgets("one that isn't in the list leaves Live TV open", (
      tester,
    ) async {
      await open(tester, _Browser('/live/not-a-channel'));
      container.read(channelList.notifier).set(channels);
      await settle(tester);

      expect(player, findsNothing);
      expect(browser.path, '/live');
      expect(container.read(navIndexProvider), NavTab.liveTv);
      await close(tester);
    });

    testWidgets('stays closed when the user went elsewhere meanwhile', (
      tester,
    ) async {
      await open(tester, _Browser('/live/rai-1'));
      container.read(navIndexProvider.notifier).set(NavTab.home);
      await settle(tester);

      container.read(channelList.notifier).set(channels);
      await settle(tester);

      expect(player, findsNothing);
      expect(browser.path, '/');
      await close(tester);
    });
  });

  group('an Explore list', () {
    testWidgets('opens from a link with its choices', (tester) async {
      await open(tester, _Browser('/explore/tv?genre=18&from=1990&to=1999'));

      expect(find.byType(ExploreListScreen), findsOneWidget);
      expect(container.read(exploreMediaTypeProvider), ExploreType.tv);
      expect(
        container.read(exploreFiltersProvider),
        const ExploreFilters(genres: [18], fromYear: 1990, toYear: 1999),
      );
      expect(browser.paths, ['/explore/tv?genre=18&from=1990&to=1999']);
      await close(tester);
    });

    testWidgets('another choice changes the address, not the steps', (
      tester,
    ) async {
      await open(tester, _Browser('/explore/movie?genre=18'));
      container.read(exploreFiltersProvider.notifier).toggleCountry('IT');
      await settle(tester);
      expect(browser.paths, ['/explore/movie?genre=18&country=IT']);

      // Back from a title comes to the list as it was left.
      await openPage(tester, '/movie/550');
      await goBack(tester);
      expect(find.byType(ExploreListScreen), findsOneWidget);
      expect(browser.path, '/explore/movie?genre=18&country=IT');
      expect(container.read(exploreFiltersProvider).countries, ['IT']);
      await close(tester);
    });
  });
}

class _NoResults extends ExploreResultsNotifier {
  @override
  Future<ExploreResults> build() async =>
      const ExploreResults(items: [], hasMore: false, totalCount: 0);
}
