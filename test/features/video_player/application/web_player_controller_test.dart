import 'package:cinemuse_app/core/application/provider_retry.dart';
import 'package:cinemuse_app/core/data/server_addresses_model.dart';
import 'package:cinemuse_app/core/data/server_addresses_repository.dart';
import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/features/auth/application/auth_service.dart';
import 'package:cinemuse_app/features/media/data/media_repository.dart';
import 'package:cinemuse_app/features/media/data/tmdb_service.dart';
import 'package:cinemuse_app/features/media/data/watch_history_repository.dart';
import 'package:cinemuse_app/features/media/data/watch_progress_repository.dart';
import 'package:cinemuse_app/features/media/domain/episode_item.dart';
import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/media/domain/watch_history.dart';
import 'package:cinemuse_app/features/settings/application/settings_service.dart';
import 'package:cinemuse_app/features/settings/domain/user_settings.dart';
import 'package:cinemuse_app/features/video_player/application/web_player_controller.dart';
import 'package:cinemuse_app/features/video_player/data/web_manifest_resolver.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/features/video_player/domain/web_hls_models.dart';
import 'package:cinemuse_app/l10n/app_localizations_en.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockTmdbService extends Mock implements TmdbService {}

class _MockWatchHistoryRepository extends Mock
    implements WatchHistoryRepository {}

class _MockWatchProgressRepository extends Mock
    implements WatchProgressRepository {}

class _MockMediaRepository extends Mock implements MediaRepository {}

class _MockWebManifestResolver extends Mock implements WebManifestResolver {}

class _FakeSettingsNotifier extends SettingsNotifier {
  @override
  UserSettings build() => const UserSettings(
    playerLanguage: 'it',
    showSubtitles: false,
    subtitleLanguage: 'en',
  );
}

class _AnimeSettingsNotifier extends SettingsNotifier {
  @override
  UserSettings build() => const UserSettings(
    playerLanguage: 'en',
    showSubtitles: false,
    subtitleLanguage: 'en',
    splitAnimePreferences: true,
    animeAudioLanguage: 'ja',
    animeShowSubtitles: true,
    animeSubtitleLanguage: 'it',
  );
}

WebVideoSource _source(String id) => WebVideoSource(
  name: 'Site $id',
  manifestUrl: Uri.parse('https://proxy.example/s/$id/master.m3u8'),
);

class _SignedInAuthService extends AuthService {
  _SignedInAuthService(this._user);
  final User _user;

  @override
  AsyncValue<User?> build() => AsyncValue.data(_user);
}

void main() {
  final fakeUser = User(
    id: 'user-1',
    appMetadata: const {},
    userMetadata: const {},
    aud: 'authenticated',
    createdAt: '2026-01-01T00:00:00Z',
  );

  final sampleMovie = MediaItem.fromTmdbDetails({
    'id': 550,
    'title': 'Fight Club',
    'runtime': 139,
  }, MediaKind.movie);

  final sampleSeries = MediaItem.fromTmdbDetails({
    'id': 1399,
    'name': 'Sample Show',
    'episode_run_time': [50],
    'seasons': [
      {'season_number': 1, 'episode_count': 2, 'air_date': '2020-01-01'},
    ],
  }, MediaKind.tv);

  setUpAll(() {
    registerFallbackValue(sampleMovie);
    registerFallbackValue(sampleSeries);
  });

  late _MockTmdbService tmdb;
  late _MockWatchHistoryRepository historyRepo;
  late _MockWatchProgressRepository progressRepo;
  late _MockMediaRepository mediaRepo;
  late _MockWebManifestResolver manifestResolver;

  setUp(() {
    tmdb = _MockTmdbService();
    historyRepo = _MockWatchHistoryRepository();
    progressRepo = _MockWatchProgressRepository();
    mediaRepo = _MockMediaRepository();
    manifestResolver = _MockWebManifestResolver();

    when(() => mediaRepo.saveMediaItem(any())).thenAnswer((_) async {});
    when(
      () => historyRepo.getHistoryItem(any(), any(), any()),
    ).thenAnswer((_) async => null);
    when(
      () => manifestResolver.resolve(
        baseUrl: any(named: 'baseUrl'),
        type: any(named: 'type'),
        tmdbId: any(named: 'tmdbId'),
        season: any(named: 'season'),
        episode: any(named: 'episode'),
        lang: any(named: 'lang'),
        animeLang: any(named: 'animeLang'),
      ),
    ).thenAnswer(
      (_) async => ResolvedWebManifest(sources: [_source('session1')]),
    );
    when(
      () => progressRepo.updateProgress(
        userId: any(named: 'userId'),
        media: any(named: 'media'),
        progressSeconds: any(named: 'progressSeconds'),
        totalDuration: any(named: 'totalDuration'),
        season: any(named: 'season'),
        episode: any(named: 'episode'),
        series: any(named: 'series'),
        actualSecondsWatched: any(named: 'actualSecondsWatched'),
        initialPosition: any(named: 'initialPosition'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => progressRepo.completeEpisode(
        userId: any(named: 'userId'),
        tmdbId: any(named: 'tmdbId'),
        season: any(named: 'season'),
        episode: any(named: 'episode'),
        durationWatched: any(named: 'durationWatched'),
        series: any(named: 'series'),
      ),
    ).thenAnswer((_) async {});
  });

  ProviderContainer makeContainer({
    ServerAddresses? addresses,
    SettingsNotifier Function()? settings,
  }) {
    final container = ProviderContainer(
      retry: noProviderRetry,
      overrides: [
        authProvider.overrideWith(() => _SignedInAuthService(fakeUser)),
        settingsProvider.overrideWith(settings ?? _FakeSettingsNotifier.new),
        tmdbServiceProvider.overrideWithValue(tmdb),
        watchHistoryRepositoryProvider.overrideWithValue(historyRepo),
        watchProgressRepositoryProvider.overrideWithValue(progressRepo),
        mediaRepositoryProvider.overrideWithValue(mediaRepo),
        webManifestResolverProvider.overrideWithValue(manifestResolver),
        serverAddressesProvider.overrideWith(
          (ref) async =>
              addresses ??
              ServerAddresses.fromRows([
                {
                  'key': ServerAddress.webManifestProxy.key,
                  'address': 'https://proxy.example',
                },
              ]),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<WebPlayerState> waitForData(
    ProviderContainer container,
    PlayerParams params,
  ) async {
    final sub = container.listen(
      webPlayerControllerProvider(params),
      (_, _) {},
    );
    addTearDown(() async {
      sub.close();
      await Future<void>.delayed(Duration.zero);
    });
    for (var i = 0; i < 20; i++) {
      final value = container.read(webPlayerControllerProvider(params));
      if (value.hasValue) return value.requireValue;
      if (value.hasError) {
        Error.throwWithStackTrace(value.error!, value.stackTrace!);
      }
      await Future<void>.delayed(Duration.zero);
    }
    throw StateError('Timed out waiting for WebPlayerState');
  }

  test(
    'resolves movie manifest via webManifestProxy key with resume position',
    () async {
      when(
        () => tmdb.getMediaDetails('550', 'movie'),
      ).thenAnswer((_) async => sampleMovie);
      when(
        () => historyRepo.getHistoryItem('user-1', '550', 'movie'),
      ).thenAnswer(
        (_) async => WatchHistory(
          userId: 'user-1',
          tmdbId: 550,
          mediaType: MediaKind.movie,
          progressSeconds: 320,
          totalDuration: 8340,
          lastWatchedAt: DateTime.utc(2026),
        ),
      );

      final container = makeContainer();
      const params = PlayerParams('550', 'movie');
      final state = await waitForData(container, params);

      expect(state.title, 'Fight Club');
      expect(
        state.manifestUrl,
        Uri.parse('https://proxy.example/s/session1/master.m3u8'),
      );
      expect(state.startPositionSeconds, 320);
      expect(state.preferredAudioLang, 'it');
      expect(state.showSubtitles, isFalse);
      expect(state.preferredSubtitleLang, 'en');
      expect(state.durationSeconds, 139 * 60);
      verify(
        () => manifestResolver.resolve(
          baseUrl: 'https://proxy.example',
          type: 'movie',
          tmdbId: '550',
          season: null,
          episode: null,
          lang: 'it',
          animeLang: 'it',
        ),
      ).called(1);
    },
  );

  test(
    'fails with StreamingFailure when webManifestProxy address is missing',
    () async {
      when(
        () => tmdb.getMediaDetails('550', 'movie'),
      ).thenAnswer((_) async => sampleMovie);

      final container = makeContainer(addresses: ServerAddresses.empty);
      const params = PlayerParams('550', 'movie');
      final sub = container.listen(
        webPlayerControllerProvider(params),
        (_, _) {},
      );
      addTearDown(() async {
        sub.close();
        await Future<void>.delayed(Duration.zero);
      });

      AsyncValue<WebPlayerState>? last;
      for (var i = 0; i < 20; i++) {
        final current = container.read(webPlayerControllerProvider(params));
        last = current;
        if (current.hasError) break;
        await Future<void>.delayed(Duration.zero);
      }

      expect(last?.error, isA<StreamingFailure>());
    },
  );

  test(
    'syncs progress on timeupdate > 15s, pause, seeked, ended, and flush',
    () async {
      when(
        () => tmdb.getMediaDetails('550', 'movie'),
      ).thenAnswer((_) async => sampleMovie);

      final container = makeContainer();
      const params = PlayerParams('550', 'movie');
      await waitForData(container, params);
      final notifier = container.read(
        webPlayerControllerProvider(params).notifier,
      );

      notifier.handlePlaybackEvent(
        const WebPlaybackEvent(
          type: WebPlaybackEventType.timeupdate,
          positionSeconds: 10,
          durationSeconds: 1200,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      verifyNever(
        () => progressRepo.updateProgress(
          userId: any(named: 'userId'),
          media: any(named: 'media'),
          progressSeconds: any(named: 'progressSeconds'),
          totalDuration: any(named: 'totalDuration'),
          season: any(named: 'season'),
          episode: any(named: 'episode'),
          series: any(named: 'series'),
          actualSecondsWatched: any(named: 'actualSecondsWatched'),
          initialPosition: any(named: 'initialPosition'),
        ),
      );

      notifier.handlePlaybackEvent(
        const WebPlaybackEvent(
          type: WebPlaybackEventType.timeupdate,
          positionSeconds: 20,
          durationSeconds: 1200,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      verify(
        () => progressRepo.updateProgress(
          userId: 'user-1',
          media: any(named: 'media'),
          progressSeconds: 20,
          totalDuration: 1200,
          season: null,
          episode: null,
          series: null,
          actualSecondsWatched: any(named: 'actualSecondsWatched'),
          initialPosition: 0,
        ),
      ).called(1);

      notifier.handlePlaybackEvent(
        const WebPlaybackEvent(
          type: WebPlaybackEventType.pause,
          positionSeconds: 25,
          durationSeconds: 1200,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      verify(
        () => progressRepo.updateProgress(
          userId: 'user-1',
          media: any(named: 'media'),
          progressSeconds: 25,
          totalDuration: 1200,
          season: null,
          episode: null,
          series: null,
          actualSecondsWatched: any(named: 'actualSecondsWatched'),
          initialPosition: 0,
        ),
      ).called(1);

      notifier.handlePlaybackEvent(
        const WebPlaybackEvent(
          type: WebPlaybackEventType.seeked,
          positionSeconds: 100,
          durationSeconds: 1200,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      verify(
        () => progressRepo.updateProgress(
          userId: 'user-1',
          media: any(named: 'media'),
          progressSeconds: 100,
          totalDuration: 1200,
          season: null,
          episode: null,
          series: null,
          actualSecondsWatched: any(named: 'actualSecondsWatched'),
          initialPosition: 0,
        ),
      ).called(1);

      notifier.handlePlaybackEvent(
        const WebPlaybackEvent(
          type: WebPlaybackEventType.timeupdate,
          positionSeconds: 105,
          durationSeconds: 1200,
        ),
      );
      notifier.flushProgress();
      await Future<void>.delayed(Duration.zero);
      verify(
        () => progressRepo.updateProgress(
          userId: 'user-1',
          media: any(named: 'media'),
          progressSeconds: 105,
          totalDuration: 1200,
          season: null,
          episode: null,
          series: null,
          actualSecondsWatched: any(named: 'actualSecondsWatched'),
          initialPosition: 0,
        ),
      ).called(1);

      notifier.handlePlaybackEvent(
        const WebPlaybackEvent(
          type: WebPlaybackEventType.ended,
          positionSeconds: 1198,
          durationSeconds: 1200,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      verify(
        () => progressRepo.updateProgress(
          userId: 'user-1',
          media: any(named: 'media'),
          progressSeconds: 1200,
          totalDuration: 1200,
          season: null,
          episode: null,
          series: null,
          actualSecondsWatched: any(named: 'actualSecondsWatched'),
          initialPosition: 0,
        ),
      ).called(1);
    },
  );

  test('resolves next episode and marks current watched past 50%', () async {
    when(
      () => tmdb.getMediaDetails('1399', 'tv'),
    ).thenAnswer((_) async => sampleSeries);
    when(() => tmdb.getSeasonEpisodes(1399, 1)).thenAnswer(
      (_) async => EpisodeItem.listFromTmdbSeason({
        'episodes': [
          {'episode_number': 1, 'name': 'Pilot'},
          {'episode_number': 2, 'name': 'Second'},
        ],
      }, 1),
    );

    final container = makeContainer();
    const params = PlayerParams(
      '1399',
      'tv',
      season: 1,
      episode: 1,
      episodeTitle: 'Pilot',
    );
    await waitForData(container, params);
    await Future<void>.delayed(Duration.zero);

    final state = container
        .read(webPlayerControllerProvider(params))
        .requireValue;
    expect(state.nextEpisode?.season, 1);
    expect(state.nextEpisode?.episode, 2);
    expect(state.nextEpisode?.title, 'Second');

    final notifier = container.read(
      webPlayerControllerProvider(params).notifier,
    );
    notifier.handlePlaybackEvent(
      const WebPlaybackEvent(
        type: WebPlaybackEventType.timeupdate,
        positionSeconds: 1800,
        durationSeconds: 3000,
      ),
    );
    final errorMessage = await notifier.completeAndRetireForNextEpisode();
    expect(errorMessage, isNull);
    verify(
      () => progressRepo.completeEpisode(
        userId: 'user-1',
        tmdbId: 1399,
        season: 1,
        episode: 1,
        durationWatched: 1800,
        series: any(named: 'series'),
      ),
    ).called(1);
  });

  test('reportPlaybackError transitions controller to error state', () async {
    when(
      () => tmdb.getMediaDetails('550', 'movie'),
    ).thenAnswer((_) async => sampleMovie);

    final container = makeContainer();
    const params = PlayerParams('550', 'movie');
    await waitForData(container, params);

    container
        .read(webPlayerControllerProvider(params).notifier)
        .reportPlaybackError(const StreamingFailure('HLS failed'));
    final state = container.read(webPlayerControllerProvider(params));
    expect(state.hasError, isTrue);
    expect(state.error, isA<StreamingFailure>());
  });

  test(
    'builds YouTube embed state without querying server addresses or proxy',
    () async {
      final container = makeContainer(addresses: ServerAddresses.empty);
      const params = PlayerParams(
        'dQw4w9WgXcQ',
        'youtube',
        episodeTitle: 'Official Trailer',
      );
      final state = await waitForData(container, params);

      expect(state.isYouTube, isTrue);
      expect(state.title, 'Official Trailer');
      expect(state.youtubeEmbedUrl?.host, 'www.youtube-nocookie.com');
      expect(state.youtubeEmbedUrl?.path, '/embed/dQw4w9WgXcQ');
      verifyNever(
        () => manifestResolver.resolve(
          baseUrl: any(named: 'baseUrl'),
          type: any(named: 'type'),
          tmdbId: any(named: 'tmdbId'),
          season: any(named: 'season'),
          episode: any(named: 'episode'),
          lang: any(named: 'lang'),
          animeLang: any(named: 'animeLang'),
        ),
      );
    },
  );

  group('a title with more videos', () {
    const params = PlayerParams('550', 'movie');
    final a = _source('a');
    final b = _source('b');

    Future<(ProviderContainer, WebPlayerController)> open({
      SettingsNotifier Function()? settings,
      bool isAnime = false,
      int? resumeAt,
    }) async {
      when(
        () => tmdb.getMediaDetails('550', 'movie'),
      ).thenAnswer((_) async => sampleMovie);
      when(
        () => manifestResolver.resolve(
          baseUrl: any(named: 'baseUrl'),
          type: any(named: 'type'),
          tmdbId: any(named: 'tmdbId'),
          season: any(named: 'season'),
          episode: any(named: 'episode'),
          lang: any(named: 'lang'),
          animeLang: any(named: 'animeLang'),
        ),
      ).thenAnswer(
        (_) async => ResolvedWebManifest(sources: [a, b], isAnime: isAnime),
      );
      if (resumeAt != null) {
        when(
          () => historyRepo.getHistoryItem('user-1', '550', 'movie'),
        ).thenAnswer(
          (_) async => WatchHistory(
            userId: 'user-1',
            tmdbId: 550,
            mediaType: MediaKind.movie,
            progressSeconds: resumeAt,
            totalDuration: 8340,
            lastWatchedAt: DateTime.utc(2026),
          ),
        );
      }
      final container = makeContainer(settings: settings);
      await waitForData(container, params);
      return (
        container,
        container.read(webPlayerControllerProvider(params).notifier),
      );
    }

    void report(
      WebPlayerController player,
      WebPlaybackEventType type,
      int position,
    ) => player.handlePlaybackEvent(
      WebPlaybackEvent(
        type: type,
        positionSeconds: position,
        durationSeconds: position == 0 ? 0 : 8340,
      ),
    );

    List<int> savedPositions() => verify(
      () => progressRepo.updateProgress(
        userId: any(named: 'userId'),
        media: any(named: 'media'),
        progressSeconds: captureAny(named: 'progressSeconds'),
        totalDuration: any(named: 'totalDuration'),
        season: any(named: 'season'),
        episode: any(named: 'episode'),
        series: any(named: 'series'),
        actualSecondsWatched: any(named: 'actualSecondsWatched'),
        initialPosition: any(named: 'initialPosition'),
      ),
    ).captured.cast<int>();

    test('an anime plays with the anime languages, a film without', () async {
      final (anime, _) = await open(
        settings: _AnimeSettingsNotifier.new,
        isAnime: true,
      );
      var state = anime.read(webPlayerControllerProvider(params)).requireValue;
      expect(state.preferredAudioLang, 'ja');
      expect(state.showSubtitles, isTrue);
      expect(state.preferredSubtitleLang, 'it');
      verify(
        () => manifestResolver.resolve(
          baseUrl: 'https://proxy.example',
          type: 'movie',
          tmdbId: '550',
          lang: 'en',
          animeLang: 'ja',
        ),
      ).called(1);

      final (film, _) = await open(settings: _AnimeSettingsNotifier.new);
      state = film.read(webPlayerControllerProvider(params)).requireValue;
      expect(state.preferredAudioLang, 'en');
      expect(state.showSubtitles, isFalse);
      expect(state.preferredSubtitleLang, 'en');
    });

    test('a video that fails moves on to the next one from the same minute; '
        'the error comes when none is left', () async {
      final (container, player) = await open();
      WebPlayerState state() =>
          container.read(webPlayerControllerProvider(params)).requireValue;
      expect(state().activeSource, a);

      report(player, WebPlaybackEventType.timeupdate, 600);
      player.reportPlaybackError(const StreamingFailure('a is down'));
      expect(state().activeSource, b);
      expect(state().startPositionSeconds, 600);
      expect(state().notice, AppLocalizationsEn().playerTryingNextSource);

      player.reportPlaybackError(const StreamingFailure('b is down'));
      final last = container.read(webPlayerControllerProvider(params));
      expect(last.error, isA<StreamingFailure>());
      await Future<void>.delayed(Duration.zero);
      expect(savedPositions(), everyElement(600));
    });

    test(
      'a first video that never opens passes the resume minute on',
      () async {
        final (container, player) = await open(resumeAt: 320);
        report(player, WebPlaybackEventType.timeupdate, 0);
        player.reportPlaybackError(const StreamingFailure('a is down'));
        final state = container
            .read(webPlayerControllerProvider(params))
            .requireValue;
        expect(state.activeSource, b);
        expect(state.startPositionSeconds, 320);
      },
    );

    test('changing video keeps the minute and never saves the 0:00 reported '
        'meanwhile', () async {
      final (container, player) = await open();
      report(player, WebPlaybackEventType.timeupdate, 600);
      await Future<void>.delayed(Duration.zero);
      expect(savedPositions(), [600]);

      player.selectSource(b);
      final state = container
          .read(webPlayerControllerProvider(params))
          .requireValue;
      expect(state.activeSource, b);
      expect(state.startPositionSeconds, 600);

      report(player, WebPlaybackEventType.pause, 0);
      report(player, WebPlaybackEventType.timeupdate, 0);
      report(player, WebPlaybackEventType.seeked, 0);
      player.flushProgress();
      report(player, WebPlaybackEventType.seeked, 601);
      report(player, WebPlaybackEventType.timeupdate, 620);
      await Future<void>.delayed(Duration.zero);
      expect(savedPositions(), [600, 601, 620]);

      // Once it is there, going back to the start is the user's choice.
      report(player, WebPlaybackEventType.seeked, 0);
      await Future<void>.delayed(Duration.zero);
      expect(savedPositions(), [0]);
    });

    test('a video picked by hand gets a new try after it failed', () async {
      final (container, player) = await open();
      WebVideoSource? active() => container
          .read(webPlayerControllerProvider(params))
          .requireValue
          .activeSource;

      player.reportPlaybackError(const StreamingFailure('a is down'));
      player.selectSource(a);
      expect(active(), a);
      player.reportPlaybackError(const StreamingFailure('a is down'));
      expect(active(), b);
    });
  });
}
