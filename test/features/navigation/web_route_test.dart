import 'package:cinemuse_app/features/navigation/application/nav_providers.dart';
import 'package:cinemuse_app/features/navigation/domain/web_route.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppWebRoute.parse', () {
    test('parses top-level tab and page routes', () {
      expect(AppWebRoute.parse('/'), const HomeWebRoute());
      expect(AppWebRoute.parse('/home'), const HomeWebRoute());
      expect(AppWebRoute.parse('/login'), const HomeWebRoute());
      expect(AppWebRoute.parse('/explore'), const ExploreWebRoute());
      expect(AppWebRoute.parse('/live'), const LiveTvWebRoute());
      expect(AppWebRoute.parse('/library'), const LibraryWebRoute());
      expect(AppWebRoute.parse('/settings'), const SettingsWebRoute());
      expect(
        AppWebRoute.parse('/settings/updates'),
        const SettingsUpdatesWebRoute(),
      );
      expect(AppWebRoute.parse('/history'), const WatchHistoryWebRoute());
    });

    test('parses movie, tv, series, and person routes', () {
      expect(
        AppWebRoute.parse('/movie/27205'),
        const MediaDetailsWebRoute(mediaId: '27205', mediaType: 'movie'),
      );
      expect(
        AppWebRoute.parse('/tv/1396'),
        const MediaDetailsWebRoute(mediaId: '1396', mediaType: 'tv'),
      );
      expect(
        AppWebRoute.parse('/series/1396'),
        const MediaDetailsWebRoute(mediaId: '1396', mediaType: 'tv'),
      );
      expect(
        AppWebRoute.parse('/person/6193'),
        const PersonDetailsWebRoute(personId: 6193),
      );
    });

    test('handles trailing slashes, uppercase, and query strings', () {
      expect(AppWebRoute.parse('/explore/'), const ExploreWebRoute());
      expect(
        AppWebRoute.parse('/MOVIE/27205'),
        const MediaDetailsWebRoute(mediaId: '27205', mediaType: 'movie'),
      );
      expect(
        AppWebRoute.parse('/movie/27205?foo=bar'),
        const MediaDetailsWebRoute(mediaId: '27205', mediaType: 'movie'),
      );
      expect(
        AppWebRoute.parse('/SERIES/1396/?ref=share#top'),
        const MediaDetailsWebRoute(mediaId: '1396', mediaType: 'tv'),
      );
    });

    test('falls back to home on invalid IDs and unknown paths', () {
      expect(AppWebRoute.parse('/movie/abc'), const HomeWebRoute());
      expect(AppWebRoute.parse('/movie/0'), const HomeWebRoute());
      expect(AppWebRoute.parse('/person/-1'), const HomeWebRoute());
      expect(AppWebRoute.parse('/tv/'), const HomeWebRoute());
      expect(AppWebRoute.parse('/does-not-exist'), const HomeWebRoute());
      expect(AppWebRoute.parse('/movie/27205/extra'), const HomeWebRoute());
    });
  });

  group('AppWebRoute helpers', () {
    test('maps tabs to routes', () {
      expect(AppWebRoute.forTab(NavTab.home), const HomeWebRoute());
      expect(AppWebRoute.forTab(NavTab.explore), const ExploreWebRoute());
      expect(AppWebRoute.forTab(NavTab.liveTv), const LiveTvWebRoute());
      expect(AppWebRoute.forTab(NavTab.profile), const LibraryWebRoute());
    });

    test('normalizes mediaDetailsPath and builds personPath', () {
      expect(AppWebRoute.mediaDetailsPath('27205', 'movie'), '/movie/27205');
      expect(AppWebRoute.mediaDetailsPath('1396', 'tv'), '/tv/1396');
      expect(AppWebRoute.mediaDetailsPath('1396', 'series'), '/tv/1396');
      expect(AppWebRoute.personPath(6193), '/person/6193');
    });

    test('round-trips every route through path and parse', () {
      const routes = <AppWebRoute>[
        HomeWebRoute(),
        ExploreWebRoute(),
        LibraryWebRoute(),
        SettingsWebRoute(),
        WatchHistoryWebRoute(),
        MediaDetailsWebRoute(mediaId: '27205', mediaType: 'movie'),
        MediaDetailsWebRoute(mediaId: '1396', mediaType: 'tv'),
        PersonDetailsWebRoute(personId: 6193),
      ];
      for (final route in routes) {
        expect(AppWebRoute.parse(route.path), route);
        expect(route.routeSettings.name, route.path);
      }
    });
  });
}
