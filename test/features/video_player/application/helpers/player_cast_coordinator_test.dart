import 'package:cinemuse_app/features/settings/application/local_settings_service.dart';
import 'package:cinemuse_app/features/settings/application/settings_service.dart';
import 'package:cinemuse_app/features/settings/domain/subtitle_style.dart';
import 'package:cinemuse_app/features/settings/domain/user_settings.dart';
import 'package:cinemuse_app/features/streaming/models/resolved_stream.dart';
import 'package:cinemuse_app/features/streaming/models/stream_candidate.dart';
import 'package:cinemuse_app/features/streaming/unified_stream_resolver.dart';
import 'package:cinemuse_app/features/video_player/application/handlers/cast_handler.dart';
import 'package:cinemuse_app/features/video_player/application/helpers/player_cast_coordinator.dart';
import 'package:cinemuse_app/features/video_player/application/helpers/player_source_coordinator.dart';
import 'package:cinemuse_app/features/video_player/application/helpers/stream_fallback_manager.dart';
import 'package:cinemuse_app/features/video_player/domain/cast_models.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:mocktail/mocktail.dart';

class _MockPlayer extends Mock implements Player {}

class _MockVideoController extends Mock implements VideoController {}

class _MockResolver extends Mock implements UnifiedStreamResolver {}

class _MockCastHandler extends Mock implements CastHandler {}

class _MockSourceCoordinator extends Mock implements PlayerSourceCoordinator {}

class _FakeSettingsNotifier extends SettingsNotifier {
  @override
  UserSettings build() => const UserSettings();
}

class _FakeLocalSettingsNotifier extends LocalSettingsNotifier {
  @override
  LocalSettings build() => const LocalSettings();
}

void main() {
  const device = CastDeviceInfo(
    id: 'dev-1',
    name: 'Bedroom TV',
    host: '192.168.1.17',
  );
  const otherDevice = CastDeviceInfo(
    id: 'dev-2',
    name: 'Living Room TV',
    host: '192.168.1.22',
  );
  const params = PlayerParams('550', 'movie', startPosition: 720);
  final candidate = StreamCandidate(
    kind: StreamSourceKind.vod,
    title: 'Source 1',
    provider: 'SourceA',
    url: 'https://cdn.example/video.m3u8',
    isCastable: true,
  );
  final resolved = ResolvedStream(
    url: candidate.url!,
    provider: candidate.provider,
    candidate: candidate,
    isCastable: true,
  );

  setUpAll(() {
    registerFallbackValue(device);
    registerFallbackValue(resolved);
    registerFallbackValue(Duration.zero);
    registerFallbackValue(const SubtitleStyle());
    registerFallbackValue(Media('https://cdn.example/fallback.m3u8'));
  });

  Future<
    ({
      PlayerCastCoordinator coordinator,
      _MockPlayer player,
      _MockCastHandler castHandler,
      _MockSourceCoordinator sourceCoordinator,
      StreamFallbackManager fallbackManager,
      void Function(CinemaPlayerState) setState,
    })
  >
  createHarness({
    required PlayerState playerState,
    CastPlayback? initialCast,
    Duration? resumeAt,
    Duration stopReturnPosition = Duration.zero,
  }) async {
    final player = _MockPlayer();
    final videoController = _MockVideoController();
    final resolver = _MockResolver();
    final castHandler = _MockCastHandler();
    final sourceCoordinator = _MockSourceCoordinator();
    final fallbackManager = StreamFallbackManager();
    if (resumeAt != null) fallbackManager.resumeAt(resumeAt);

    when(() => player.state).thenReturn(playerState);
    when(player.pause).thenAnswer((_) async {});
    when(player.play).thenAnswer((_) async {});
    when(() => player.seek(any())).thenAnswer((_) async {});
    when(
      () => player.open(any(), play: any(named: 'play')),
    ).thenAnswer((_) async {});
    when(sourceCoordinator.cancelOpening).thenReturn(null);
    when(
      () => castHandler.startCasting(
        any(),
        any(),
        any(),
        any(),
        isLive: any(named: 'isLive'),
        posterUrl: any(named: 'posterUrl'),
        channelLogoUrl: any(named: 'channelLogoUrl'),
        subtitle: any(named: 'subtitle'),
        season: any(named: 'season'),
        episode: any(named: 'episode'),
        seriesTitle: any(named: 'seriesTitle'),
        detectedMimeType: any(named: 'detectedMimeType'),
        preferredAudioLanguage: any(named: 'preferredAudioLanguage'),
        activeSubtitleTrack: any(named: 'activeSubtitleTrack'),
        subtitleStyle: any(named: 'subtitleStyle'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => castHandler.stopCasting(
        stopReceiverApp: any(named: 'stopReceiverApp'),
      ),
    ).thenAnswer((_) async => stopReturnPosition);

    var currentState = CinemaPlayerState(
      controller: videoController,
      availableStreams: [candidate],
      currentStream: resolved,
      title: 'Inception',
      cast: initialCast,
    );

    final container = ProviderContainer(
      overrides: [
        settingsProvider.overrideWith(_FakeSettingsNotifier.new),
        localSettingsProvider.overrideWith(_FakeLocalSettingsNotifier.new),
      ],
    );
    addTearDown(container.dispose);

    late PlayerCastCoordinator coordinator;
    final coordProvider = Provider<PlayerCastCoordinator>((ref) {
      return PlayerCastCoordinator(
        ref: ref,
        castHandler: castHandler,
        resolver: resolver,
        fallbackManager: fallbackManager,
        getPlayer: () => player,
        getResolvedParams: () => params,
        getProgressTracker: () => null,
        getLiveTvCoordinator: () => null,
        getSourceCoordinator: () => sourceCoordinator,
        isMounted: () => true,
        getCurrentState: () => currentState,
        onStateChanged: (next) => currentState = next,
        saveProgress: () async {},
      );
    });
    coordinator = container.read(coordProvider);

    return (
      coordinator: coordinator,
      player: player,
      castHandler: castHandler,
      sourceCoordinator: sourceCoordinator,
      fallbackManager: fallbackManager,
      setState: (s) => currentState = s,
    );
  }

  test('startCasting before local VOD reaches checkpoint uses saved spot and '
      'cancels pending local open', () async {
    final h = await createHarness(
      playerState: const PlayerState(
        position: Duration.zero,
        duration: Duration.zero,
      ),
      resumeAt: const Duration(minutes: 12),
    );

    await h.coordinator.startCasting(device);

    verify(h.sourceCoordinator.cancelOpening).called(1);
    verify(h.player.pause).called(1);
    final captured = verify(
      () => h.castHandler.startCasting(
        device,
        resolved,
        'Inception',
        captureAny(),
        isLive: false,
        posterUrl: any(named: 'posterUrl'),
        channelLogoUrl: any(named: 'channelLogoUrl'),
        subtitle: any(named: 'subtitle'),
        season: any(named: 'season'),
        episode: any(named: 'episode'),
        seriesTitle: any(named: 'seriesTitle'),
        detectedMimeType: any(named: 'detectedMimeType'),
        preferredAudioLanguage: any(named: 'preferredAudioLanguage'),
        activeSubtitleTrack: any(named: 'activeSubtitleTrack'),
        subtitleStyle: any(named: 'subtitleStyle'),
      ),
    ).captured;
    expect(captured.single, const Duration(minutes: 12));
  });

  test(
    'startCasting after local VOD reached checkpoint uses player position',
    () async {
      final h = await createHarness(
        playerState: const PlayerState(
          position: Duration(minutes: 15),
          duration: Duration(minutes: 90),
        ),
        resumeAt: const Duration(minutes: 12),
      );

      await h.coordinator.startCasting(device);

      final captured = verify(
        () => h.castHandler.startCasting(
          device,
          resolved,
          'Inception',
          captureAny(),
          isLive: false,
          posterUrl: any(named: 'posterUrl'),
          channelLogoUrl: any(named: 'channelLogoUrl'),
          subtitle: any(named: 'subtitle'),
          season: any(named: 'season'),
          episode: any(named: 'episode'),
          seriesTitle: any(named: 'seriesTitle'),
          detectedMimeType: any(named: 'detectedMimeType'),
          preferredAudioLanguage: any(named: 'preferredAudioLanguage'),
          activeSubtitleTrack: any(named: 'activeSubtitleTrack'),
          subtitleStyle: any(named: 'subtitleStyle'),
        ),
      ).captured;
      expect(captured.single, const Duration(minutes: 15));
    },
  );

  test(
    'switching Cast devices preserves the current remote position',
    () async {
      final h = await createHarness(
        playerState: const PlayerState(
          position: Duration(minutes: 2),
          duration: Duration(minutes: 90),
        ),
        initialCast: const CastPlayback(
          device: device,
          position: Duration(minutes: 27),
          duration: Duration(minutes: 90),
          isPlaying: true,
        ),
      );

      await h.coordinator.startCasting(otherDevice);

      final captured = verify(
        () => h.castHandler.startCasting(
          otherDevice,
          resolved,
          'Inception',
          captureAny(),
          isLive: false,
          posterUrl: any(named: 'posterUrl'),
          channelLogoUrl: any(named: 'channelLogoUrl'),
          subtitle: any(named: 'subtitle'),
          season: any(named: 'season'),
          episode: any(named: 'episode'),
          seriesTitle: any(named: 'seriesTitle'),
          detectedMimeType: any(named: 'detectedMimeType'),
          preferredAudioLanguage: any(named: 'preferredAudioLanguage'),
          activeSubtitleTrack: any(named: 'activeSubtitleTrack'),
          subtitleStyle: any(named: 'subtitleStyle'),
        ),
      ).captured;
      expect(captured.single, const Duration(minutes: 27));
    },
  );

  test('stopCasting reopens local stream at remote position when local player '
      'never finished loading', () async {
    final h = await createHarness(
      playerState: const PlayerState(
        position: Duration.zero,
        duration: Duration.zero,
      ),
      initialCast: const CastPlayback(
        device: device,
        position: Duration(minutes: 18),
        duration: Duration(minutes: 90),
        isPlaying: true,
      ),
      stopReturnPosition: const Duration(minutes: 18),
    );

    await h.coordinator.stopCasting(resumeLocal: true);

    expect(
      h.fallbackManager.restartPosition(Duration.zero),
      const Duration(minutes: 18),
    );
    final opened =
        verify(() => h.player.open(captureAny(), play: true)).captured.single
            as Media;
    expect(opened.uri, resolved.url);
    expect(opened.start, const Duration(minutes: 18));
    verifyNever(() => h.player.seek(any()));
  });
}
