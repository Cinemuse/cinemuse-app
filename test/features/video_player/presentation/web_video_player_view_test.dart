import 'package:cinemuse_app/core/application/provider_retry.dart';
import 'package:cinemuse_app/core/data/server_addresses_model.dart';
import 'package:cinemuse_app/core/data/server_addresses_repository.dart';
import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:cinemuse_app/features/auth/application/auth_service.dart';
import 'package:cinemuse_app/features/media/data/media_repository.dart';
import 'package:cinemuse_app/features/media/data/tmdb_service.dart';
import 'package:cinemuse_app/features/media/data/watch_history_repository.dart';
import 'package:cinemuse_app/features/media/data/watch_progress_repository.dart';
import 'package:cinemuse_app/features/media/domain/episode_item.dart';
import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/video_player/application/language_mapper.dart';
import 'package:cinemuse_app/features/video_player/data/web_manifest_resolver.dart';
import 'package:cinemuse_app/features/video_player/domain/web_hls_models.dart';
import 'package:cinemuse_app/features/video_player/presentation/video_player_screen.dart';
import 'package:cinemuse_app/features/video_player/presentation/web_video_player_view.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/player_seekbar.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/video_playback_controls.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/video_top_bar.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/l10n/app_localizations_en.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockTmdbService extends Mock implements TmdbService {}

class _MockWatchHistoryRepository extends Mock
    implements WatchHistoryRepository {}

class _MockWatchProgressRepository extends Mock
    implements WatchProgressRepository {}

class _MockMediaRepository extends Mock implements MediaRepository {}

class _MockWebManifestResolver extends Mock implements WebManifestResolver {}

class _SignedOutAuthService extends AuthService {
  @override
  AsyncValue<User?> build() => const AsyncValue.data(null);
}

class _SignedInAuthService extends AuthService {
  _SignedInAuthService(this._user);
  final User _user;

  @override
  AsyncValue<User?> build() => AsyncValue.data(_user);
}

class _FakeWebHlsController implements WebHlsController {
  int togglePlayPauseCalls = 0;
  int? selectedAudio;
  int? selectedSubtitle;
  Duration? lastSeek;
  int toggleMuteCalls = 0;
  final List<double> volumes = [];
  int toggleFullscreenCalls = 0;

  @override
  void selectAudioTrack(int index) => selectedAudio = index;

  @override
  void selectSubtitleTrack(int index) => selectedSubtitle = index;

  @override
  void seekTo(Duration position) => lastSeek = position;

  @override
  void seekToLive() {}

  @override
  void toggleFullscreen() => toggleFullscreenCalls++;

  @override
  void toggleMute() => toggleMuteCalls++;

  @override
  void setVolume(double volume) => volumes.add(volume);

  @override
  void togglePlayPause() => togglePlayPauseCalls++;
}

void main() {
  final sampleSeries = MediaItem.fromTmdbDetails({
    'id': 1399,
    'name': 'Sample Show',
    'seasons': [
      {'season_number': 1, 'episode_count': 2, 'air_date': '2020-01-01'},
    ],
  }, MediaKind.tv);

  final fakeUser = User(
    id: 'user-1',
    appMetadata: const {},
    userMetadata: const {},
    aud: 'authenticated',
    createdAt: '2026-01-01T00:00:00Z',
  );

  setUpAll(() {
    registerFallbackValue(sampleSeries);
  });

  setUp(() => PlatformInfo.setWebForTesting(true));
  tearDown(() => PlatformInfo.setWebForTesting(null));

  testWidgets('VideoPlayerScreen branches to WebVideoPlayerView on Web', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: noProviderRetry,
        overrides: [authProvider.overrideWith(_SignedOutAuthService.new)],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: VideoPlayerScreen(
            queryId: 'dQw4w9WgXcQ',
            type: 'youtube',
            episodeTitle: 'Trailer',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(WebVideoPlayerView), findsOneWidget);
    expect(find.byType(PointerInterceptor), findsOneWidget);
    expect(find.text('Trailer'), findsOneWidget);
    expect(find.text(AppLocalizationsEn().playerOpenOnYoutube), findsOneWidget);
  });

  testWidgets(
    'renders shared player controls, switches tracks, and saves on pagehide',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final tmdb = _MockTmdbService();
      final historyRepo = _MockWatchHistoryRepository();
      final progressRepo = _MockWatchProgressRepository();
      final mediaRepo = _MockMediaRepository();
      final resolver = _MockWebManifestResolver();
      final fakeController = _FakeWebHlsController();
      final l10n = AppLocalizationsEn();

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
      when(
        () => resolver.resolve(
          baseUrl: any(named: 'baseUrl'),
          type: any(named: 'type'),
          tmdbId: any(named: 'tmdbId'),
          season: any(named: 'season'),
          episode: any(named: 'episode'),
          lang: any(named: 'lang'),
        ),
      ).thenAnswer(
        (_) async => ResolvedWebManifest(
          manifestUrl: Uri.parse('https://proxy.example/s/abc/master.m3u8'),
        ),
      );

      Uri? loadedUrl;
      ValueChanged<WebPlaybackEvent>? emitEvent;
      VoidCallback? triggerPageHide;

      final container = ProviderContainer(
        retry: noProviderRetry,
        overrides: [
          authProvider.overrideWith(() => _SignedInAuthService(fakeUser)),
          tmdbServiceProvider.overrideWithValue(tmdb),
          watchHistoryRepositoryProvider.overrideWithValue(historyRepo),
          watchProgressRepositoryProvider.overrideWithValue(progressRepo),
          mediaRepositoryProvider.overrideWithValue(mediaRepo),
          webManifestResolverProvider.overrideWithValue(resolver),
          serverAddressesProvider.overrideWith(
            (ref) async => ServerAddresses.fromRows([
              {
                'key': ServerAddress.webManifestProxy.key,
                'address': 'https://proxy.example',
              },
            ]),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: WebVideoPlayerView(
              queryId: '1399',
              type: 'tv',
              season: 1,
              episode: 1,
              episodeTitle: 'Pilot',
              hlsViewBuilder:
                  (
                    _,
                    state,
                    onControllerReady,
                    onSnapshotChanged,
                    onPlaybackEvent,
                    onPageHide,
                    _,
                  ) {
                    loadedUrl = state.manifestUrl;
                    emitEvent = onPlaybackEvent;
                    triggerPageHide = onPageHide;
                    onControllerReady(fakeController);
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      onSnapshotChanged(
                        const WebPlaybackSnapshot(
                          isPlaying: false,
                          position: Duration(seconds: 120),
                          duration: Duration(seconds: 1800),
                          audioTracks: [
                            WebMediaTrack(
                              index: 0,
                              id: '0',
                              language: 'en',
                              title: 'English',
                            ),
                            WebMediaTrack(
                              index: 1,
                              id: '1',
                              language: 'it',
                              title: 'Italian',
                            ),
                          ],
                          activeAudioIndex: 0,
                          subtitleTracks: [
                            WebMediaTrack(
                              index: 0,
                              id: '0',
                              language: 'en',
                              title: 'English CC',
                              kind: SubtitleKind.cc,
                            ),
                          ],
                          activeSubtitleIndex: -1,
                        ),
                      );
                    });
                    return const ColoredBox(
                      key: ValueKey('fake_hls_video'),
                      color: Colors.black,
                    );
                  },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(loadedUrl, Uri.parse('https://proxy.example/s/abc/master.m3u8'));
      expect(find.byKey(const ValueKey('fake_hls_video')), findsOneWidget);
      expect(find.byType(VideoTopBar), findsOneWidget);
      expect(find.byType(VodSeekbar), findsOneWidget);
      expect(find.byType(VideoPlaybackControls), findsOneWidget);
      expect(find.text('Sample Show'), findsOneWidget);
      expect(
        find.text(
          '${l10n.detailsSeasonNumber(1)}, ${l10n.detailsEpisodeNumber(1)} - Pilot',
        ),
        findsOneWidget,
      );
      expect(find.byTooltip(l10n.playerQuality), findsNothing);
      expect(find.byTooltip(l10n.playerTracks), findsOneWidget);
      expect(find.byTooltip(l10n.playerNextEpisode), findsOneWidget);

      // Tap Play in bottom bar.
      final playButtons = find.byTooltip(l10n.playerPlay);
      await tester.tap(playButtons.last);
      await tester.pump(const Duration(milliseconds: 500));
      expect(fakeController.togglePlayPauseCalls, 1);

      // Desktop Web shows inline volume control and supports + / -.
      expect(find.byTooltip(l10n.playerMute), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.minus);
      await tester.pump();
      expect(fakeController.volumes, [0.95]);
      await tester.pump(const Duration(milliseconds: 950));

      // Open Audio & Subtitles sheet and switch audio + subtitle.
      await tester.tap(find.byTooltip(l10n.playerTracks));
      await tester.pumpAndSettle();
      expect(find.text(l10n.playerAudioTracks), findsOneWidget);
      await tester.tap(find.text('Italiano – Italian'));
      await tester.pump();
      expect(fakeController.selectedAudio, 1);

      await tester.tap(find.text(l10n.playerSubtitles.toUpperCase()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('English · CC'));
      await tester.pump();
      expect(fakeController.selectedSubtitle, 0);

      // Close sheet cleanly before triggering pagehide.
      Navigator.of(tester.element(find.text('English · CC'))).pop();
      await tester.pumpAndSettle();

      emitEvent?.call(
        const WebPlaybackEvent(
          type: WebPlaybackEventType.timeupdate,
          positionSeconds: 10,
          durationSeconds: 1800,
        ),
      );
      // Small delta (10s from 0) shouldn't save until pagehide flushes it.
      await tester.pump();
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
      triggerPageHide?.call();
      await tester.pump();
      verify(
        () => progressRepo.updateProgress(
          userId: 'user-1',
          media: any(named: 'media'),
          progressSeconds: 10,
          totalDuration: 1800,
          season: 1,
          episode: 1,
          series: any(named: 'series'),
          actualSecondsWatched: any(named: 'actualSecondsWatched'),
          initialPosition: 0,
        ),
      ).called(1);

      // Unmount the player while the container is still alive so the dispose save finishes.
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const SizedBox.shrink(),
        ),
      );
      await tester.pump();
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets(
    'mobile Web uses touch layout with no Stop or volume at 390x844',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final tmdb = _MockTmdbService();
      final historyRepo = _MockWatchHistoryRepository();
      final progressRepo = _MockWatchProgressRepository();
      final mediaRepo = _MockMediaRepository();
      final resolver = _MockWebManifestResolver();
      final fakeController = _FakeWebHlsController();
      final l10n = AppLocalizationsEn();

      when(() => mediaRepo.saveMediaItem(any())).thenAnswer((_) async {});
      when(
        () => historyRepo.getHistoryItem(any(), any(), any()),
      ).thenAnswer((_) async => null);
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
      when(
        () => resolver.resolve(
          baseUrl: any(named: 'baseUrl'),
          type: any(named: 'type'),
          tmdbId: any(named: 'tmdbId'),
          season: any(named: 'season'),
          episode: any(named: 'episode'),
          lang: any(named: 'lang'),
        ),
      ).thenAnswer(
        (_) async => ResolvedWebManifest(
          manifestUrl: Uri.parse('https://proxy.example/s/abc/master.m3u8'),
        ),
      );

      final container = ProviderContainer(
        retry: noProviderRetry,
        overrides: [
          authProvider.overrideWith(() => _SignedInAuthService(fakeUser)),
          tmdbServiceProvider.overrideWithValue(tmdb),
          watchHistoryRepositoryProvider.overrideWithValue(historyRepo),
          watchProgressRepositoryProvider.overrideWithValue(progressRepo),
          mediaRepositoryProvider.overrideWithValue(mediaRepo),
          webManifestResolverProvider.overrideWithValue(resolver),
          serverAddressesProvider.overrideWith(
            (ref) async => ServerAddresses.fromRows([
              {
                'key': ServerAddress.webManifestProxy.key,
                'address': 'https://proxy.example',
              },
            ]),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: WebVideoPlayerView(
              queryId: '1399',
              type: 'tv',
              season: 1,
              episode: 1,
              episodeTitle: 'Pilot',
              hlsViewBuilder:
                  (_, state, onControllerReady, onSnapshotChanged, _, _, _) {
                    onControllerReady(fakeController);
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      onSnapshotChanged(
                        const WebPlaybackSnapshot(
                          isPlaying: false,
                          position: Duration(seconds: 120),
                          duration: Duration(seconds: 1800),
                        ),
                      );
                    });
                    return const ColoredBox(color: Colors.black);
                  },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byTooltip(l10n.playerStop), findsNothing);
      expect(find.byTooltip(l10n.playerMute), findsNothing);
      expect(find.byTooltip(l10n.playerTracks), findsOneWidget);
      expect(find.byTooltip(l10n.playerNextEpisode), findsOneWidget);
      expect(find.byTooltip(l10n.playerFullscreen), findsOneWidget);

      // A tap hides the controls and the next one brings them back to stay.
      final tracksButton = find.byTooltip(l10n.playerTracks).hitTestable();
      Future<void> tapLikeABrowser() async {
        const position = Offset(60, 250);
        await tester.tapAt(position);
        // Browsers send this when the finger leaves the screen.
        tester.binding.handlePointerEvent(
          const PointerHoverEvent(
            position: position,
            kind: PointerDeviceKind.touch,
          ),
        );
        // Long enough for the tap not to become a double tap.
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));
      }

      expect(tracksButton, findsOneWidget);
      await tapLikeABrowser();
      expect(tracksButton, findsNothing);
      await tapLikeABrowser();
      expect(tracksButton, findsOneWidget);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const SizedBox.shrink(),
        ),
      );
      await tester.pump();
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}
