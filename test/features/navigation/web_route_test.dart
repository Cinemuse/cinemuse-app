import 'package:cinemuse_app/features/explore/domain/explore_filters.dart';
import 'package:cinemuse_app/features/explore/domain/explore_type.dart';
import 'package:cinemuse_app/features/live_tv/domain/channel_name.dart';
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
      expect(AppWebRoute.parse('/movie/27205/1/2/play'), const HomeWebRoute());
      expect(AppWebRoute.parse('/tv/1396/1/0/play'), const HomeWebRoute());
      expect(AppWebRoute.parse('/movie/x/play'), const HomeWebRoute());
      expect(AppWebRoute.parse('/person/1/play'), const HomeWebRoute());
      expect(AppWebRoute.parse('/tv/1396/trailer/a b'), const HomeWebRoute());
      expect(AppWebRoute.parse('/live/%ff'), const LiveTvWebRoute());
      expect(AppWebRoute.parse('/explore/person'), const ExploreWebRoute());
    });

    test('a channel is found by its name only', () {
      expect(
        AppWebRoute.channelPath(ChannelName.rowId('Canale 5+1 HD', 'c5.it')),
        '/live/canale-5-+1',
      );
      // Without a name there is nothing safe to show.
      expect(AppWebRoute.channelPath('epg:rai1.it'), '/live');
    });

    test('an Explore list drops the choices Explore does not offer', () {
      expect(
        AppWebRoute.parse(
          '/explore/movie?genre=28,28,99999,x&country=ZZ,IT&theme=no'
          '&service=1&from=3000&to=1999&order=bad&rating=4&votes=7'
          '&length=long&language=xx&category=none&other=1',
        ),
        const ExploreListWebRoute(
          type: ExploreType.movie,
          filters: ExploreFilters(
            genres: [28],
            countries: ['IT'],
            toYear: 1999,
          ),
        ),
      );
      expect(
        AppWebRoute.parse('/explore/movie?genre=%ff'),
        const ExploreListWebRoute(
          type: ExploreType.movie,
          filters: ExploreFilters(),
        ),
      );
    });

    test('a category is named only while its settings hold', () {
      final now = DateTime.now().year;
      final list = ExploreListWebRoute(
        type: ExploreType.movie,
        filters: ExploreFilters.forCategory(ExploreCategory.newThisYear, now),
      );
      expect(AppWebRoute.parse(list.path), list);
      final old =
          AppWebRoute.parse(list.path.replaceAll('$now', '${now - 1}'))
              as ExploreListWebRoute;
      expect(old.filters.category, isNull);
      expect(old.filters.fromYear, now - 1);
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
        PlayerWebRoute(mediaId: '27205', mediaType: 'movie'),
        PlayerWebRoute(mediaId: '1396', mediaType: 'tv'),
        PlayerWebRoute(
          mediaId: '1396',
          mediaType: 'tv',
          season: 0,
          episode: 37,
        ),
        TrailerWebRoute(
          mediaId: '1396',
          mediaType: 'tv',
          youtubeId: 'a_B-c123xyz',
        ),
        ChannelWebRoute(channelId: 'name:canale 5 +1'),
        ChannelWebRoute(channelId: 'name:rai südtirol'),
        ExploreListWebRoute(type: ExploreType.tv, filters: ExploreFilters()),
        ExploreListWebRoute(
          type: ExploreType.movie,
          filters: ExploreFilters(
            genres: [28, 12],
            countries: ['IT', 'US'],
            themes: [ExploreTheme.heists, ExploreTheme.timeTravel],
            services: [8],
            fromYear: 1990,
            toYear: 1999,
            order: ExploreOrder.topRated,
            minRating: 7,
            length: ExploreLength.over120,
            minVotes: 0,
            language: 'it',
          ),
        ),
      ];
      for (final route in routes) {
        expect(AppWebRoute.parse(route.path), route);
        expect(route.routeSettings.name, route.path);
      }
    });
  });
}
