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
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/features/video_player/domain/web_embed_models.dart';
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

class _FakeSettingsNotifier extends SettingsNotifier {
  @override
  UserSettings build() => const UserSettings(playerLanguage: 'it');
}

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

  setUp(() {
    tmdb = _MockTmdbService();
    historyRepo = _MockWatchHistoryRepository();
    progressRepo = _MockWatchProgressRepository();
    mediaRepo = _MockMediaRepository();

    when(() => mediaRepo.saveMediaItem(any())).thenAnswer((_) async {});
    when(
      () => historyRepo.getHistoryItem(any(), any(), any()),
    ).thenAnswer((_) async => null);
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

  ProviderContainer makeContainer({ServerAddresses? addresses}) {
    final container = ProviderContainer(
      retry: noProviderRetry,
      overrides: [
        authProvider.overrideWith(() => _SignedInAuthService(fakeUser)),
        settingsProvider.overrideWith(_FakeSettingsNotifier.new),
        tmdbServiceProvider.overrideWithValue(tmdb),
        watchHistoryRepositoryProvider.overrideWithValue(historyRepo),
        watchProgressRepositoryProvider.overrideWithValue(progressRepo),
        mediaRepositoryProvider.overrideWithValue(mediaRepo),
        serverAddressesProvider.overrideWith(
          (ref) async =>
              addresses ??
              ServerAddresses.fromRows([
                {
                  'key': ServerAddress.movieSite.key,
                  'address': 'https://embed.example',
                  'display_name': 'Embed',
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
    // Close the autoDispose listener and flush its final save microtask before
    // container.dispose() tears down the container.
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
    'loads movie embed URL with saved resume position and language',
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
      expect(state.embedUrl.host, 'embed.example');
      expect(state.embedUrl.path, '/movie/550');
      expect(state.embedUrl.queryParameters['startAt'], '320');
      expect(state.embedUrl.queryParameters['lang'], 'it');
      expect(state.durationSeconds, 139 * 60);
    },
  );

  test(
    'fails with StreamingFailure when movieSite address is missing',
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

  test('syncs progress on timeupdate > 15s, pause, and ended', () async {
    when(
      () => tmdb.getMediaDetails('550', 'movie'),
    ).thenAnswer((_) async => sampleMovie);

    final container = makeContainer();
    const params = PlayerParams('550', 'movie');
    await waitForData(container, params);
    final notifier = container.read(
      webPlayerControllerProvider(params).notifier,
    );

    // Small update: should not trigger a save yet.
    notifier.handleEmbedEvent(
      const WebEmbedEvent(
        type: WebEmbedEventType.timeupdate,
        currentTime: 10,
        duration: 1200,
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

    // > 15s delta triggers a save.
    notifier.handleEmbedEvent(
      const WebEmbedEvent(
        type: WebEmbedEventType.timeupdate,
        currentTime: 20,
        duration: 1200,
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

    // Pause saves immediately when position changed.
    notifier.handleEmbedEvent(
      const WebEmbedEvent(
        type: WebEmbedEventType.pause,
        currentTime: 25,
        duration: 1200,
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

    // Ended saves at full duration.
    notifier.handleEmbedEvent(
      const WebEmbedEvent(
        type: WebEmbedEventType.ended,
        currentTime: 1198,
        duration: 1200,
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
  });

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
    expect(state.subtitle, 'S1 E1 • Pilot');

    final notifier = container.read(
      webPlayerControllerProvider(params).notifier,
    );
    notifier.handleEmbedEvent(
      const WebEmbedEvent(
        type: WebEmbedEventType.timeupdate,
        currentTime: 1800,
        duration: 3000,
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

  test(
    'builds YouTube embed state without querying server addresses',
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
      expect(state.embedUrl.host, 'www.youtube-nocookie.com');
      expect(state.embedUrl.path, '/embed/dQw4w9WgXcQ');
    },
  );
}
