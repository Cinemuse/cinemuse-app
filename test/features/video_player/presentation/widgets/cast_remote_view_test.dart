import 'package:cinemuse_app/core/application/provider_retry.dart';
import 'package:cinemuse_app/features/live_tv/application/live_tv_providers.dart';
import 'package:cinemuse_app/features/live_tv/domain/channel_model.dart';
import 'package:cinemuse_app/features/live_tv/domain/stream_link.dart';
import 'package:cinemuse_app/features/streaming/models/resolved_stream.dart';
import 'package:cinemuse_app/features/streaming/models/stream_candidate.dart';
import 'package:cinemuse_app/features/video_player/application/player_provider.dart';
import 'package:cinemuse_app/features/video_player/domain/cast_models.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/cast_remote_view.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:mocktail/mocktail.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';

class _MockVideoController extends Mock implements VideoController {}

class _RecordedCalls {
  final List<String> calls = [];
  final List<Duration> seeks = [];
  StreamCandidate? changedSource;
  CastTrack? selectedAudio;
  CastTrack? selectedSubtitle;
  bool clearedSubtitle = false;
}

class _FakePlayerController extends Notifier<AsyncValue<CinemaPlayerState>>
    implements PlayerController {
  _FakePlayerController(this.recorded);

  final _RecordedCalls recorded;

  @override
  AsyncValue<CinemaPlayerState> build() => const AsyncValue.loading();

  @override
  Future<void> seek(Duration position) async {
    recorded.seeks.add(position);
    recorded.calls.add('seek:${position.inSeconds}');
  }

  @override
  Future<void> play() async => recorded.calls.add('play');

  @override
  Future<void> pause() async => recorded.calls.add('pause');

  @override
  Future<void> stopCasting({bool resumeLocal = true}) async =>
      recorded.calls.add('stopCasting');

  @override
  Future<void> setCastVolume(double level) async =>
      recorded.calls.add('volume:${level.toStringAsFixed(1)}');

  @override
  Future<void> toggleCastMute() async => recorded.calls.add('toggleMute');

  @override
  Future<void> changeSource(
    StreamCandidate candidate, {
    bool isManual = true,
  }) async {
    recorded.changedSource = candidate;
    recorded.calls.add('changeSource:${candidate.provider}');
  }

  @override
  Future<void> selectCastAudioTrack(CastTrack track) async {
    recorded.selectedAudio = track;
    recorded.calls.add('audio:${track.trackId}');
  }

  @override
  Future<void> selectCastSubtitleTrack(CastTrack? track) async {
    recorded.selectedSubtitle = track;
    recorded.clearedSubtitle = track == null;
    recorded.calls.add('sub:${track?.trackId ?? 'off'}');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const device = CastDeviceInfo(
    id: 'dev-1',
    name: 'Camera da letto sere',
    host: '192.168.1.17',
  );
  const vodParams = PlayerParams('550', 'movie');
  const liveParams = PlayerParams('live', 'livetv');

  late _RecordedCalls controller;
  late List<String> calls;

  Future<void> pumpView(
    WidgetTester tester, {
    required CinemaPlayerState state,
    PlayerParams params = vodParams,
    VoidCallback? onBackPressed,
    List<Channel> channels = const [],
  }) async {
    controller = _RecordedCalls();
    calls = controller.calls;
    await tester.pumpWidget(
      ProviderScope(
        retry: noProviderRetry,
        overrides: [
          playerControllerProvider.overrideWith2(
            (_) => _FakePlayerController(controller),
          ),
          if (channels.isNotEmpty)
            channelsProvider.overrideWith((_) async => channels),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: CastRemoteView(
            playerState: state,
            params: params,
            onBackPressed: onBackPressed ?? () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  CinemaPlayerState vodState({
    required CastPlayback cast,
    List<StreamCandidate> streams = const [],
    ResolvedStream? currentStream,
  }) => CinemaPlayerState(
    controller: _MockVideoController(),
    availableStreams: streams,
    currentStream: currentStream,
    title: 'Inception',
    cast: cast,
  );

  testWidgets('a drag sends one seek, on release', (tester) async {
    await pumpView(
      tester,
      state: vodState(
        cast: const CastPlayback(
          device: device,
          position: Duration(minutes: 10),
          duration: Duration(minutes: 100),
          isPlaying: true,
        ),
      ),
    );

    await tester.drag(find.byType(Slider).first, const Offset(150, 0));
    await tester.pumpAndSettle();

    expect(controller.seeks, hasLength(1));
    expect(controller.seeks.single, greaterThan(const Duration(minutes: 10)));
  });

  testWidgets('-10 s clamps to 0 and +10 s clamps to duration', (tester) async {
    await pumpView(
      tester,
      state: vodState(
        cast: const CastPlayback(
          device: device,
          position: Duration(seconds: 4),
          duration: Duration(seconds: 100),
          isPlaying: true,
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.replay_10));
    await tester.pump();
    expect(controller.seeks, [Duration.zero]);

    await pumpView(
      tester,
      state: vodState(
        cast: const CastPlayback(
          device: device,
          position: Duration(seconds: 95),
          duration: Duration(seconds: 100),
          isPlaying: true,
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.forward_10));
    await tester.pump();
    expect(controller.seeks, [const Duration(seconds: 100)]);
  });

  testWidgets('pause and play reflect synced state and call controller', (
    tester,
  ) async {
    await pumpView(
      tester,
      state: vodState(
        cast: const CastPlayback(
          device: device,
          isPlaying: true,
          position: Duration(minutes: 5),
          duration: Duration(minutes: 60),
        ),
      ),
    );

    expect(find.byIcon(Icons.pause), findsOneWidget);
    expect(find.text('5:00'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.pause));
    await tester.pump();
    expect(calls, contains('pause'));

    await pumpView(
      tester,
      state: vodState(
        cast: const CastPlayback(
          device: device,
          isPlaying: false,
          isMuted: true,
          position: Duration(minutes: 7),
          duration: Duration(minutes: 60),
        ),
      ),
    );

    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    expect(find.byIcon(Icons.volume_off_rounded), findsOneWidget);
    expect(find.text('7:00'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.play_arrow));
    await tester.pump();
    expect(calls, contains('play'));
  });

  testWidgets('Live TV hides seekbar, shows LIVE badge and channel controls', (
    tester,
  ) async {
    final ch1 = Channel(
      lcn: 1,
      name: 'Rai 1',
      logo: '',
      links: [StreamLink(url: 'https://cdn.example/rai1.m3u8')],
    );

    await pumpView(
      tester,
      params: liveParams,
      channels: [ch1],
      state: CinemaPlayerState(
        controller: _MockVideoController(),
        availableStreams: const [],
        currentStream: null,
        title: 'Rai 1',
        isLive: true,
        live: LivePlayback(channel: ch1),
        cast: const CastPlayback(device: device, isPlaying: true),
      ),
    );

    expect(find.text('LIVE'), findsOneWidget);
    expect(find.byIcon(Icons.replay_10), findsNothing);
    expect(find.byIcon(Icons.forward_10), findsNothing);
    expect(find.byIcon(Icons.skip_previous_rounded), findsOneWidget);
    expect(find.byIcon(Icons.skip_next_rounded), findsOneWidget);
    expect(find.byIcon(Icons.view_list_rounded), findsOneWidget);
    // Only the volume slider remains (no seekbar).
    expect(find.byType(Slider), findsOneWidget);
  });

  testWidgets('switches VOD source, audio track, and subtitles from sheets', (
    tester,
  ) async {
    final s1 = StreamCandidate(
      kind: StreamSourceKind.vod,
      title: 'Source 1',
      provider: 'SourceA',
      url: 'https://cdn.example/1.m3u8',
      isCastable: true,
    );
    final s2 = StreamCandidate(
      kind: StreamSourceKind.vod,
      title: 'Source 2',
      provider: 'SourceB',
      url: 'https://cdn.example/2.m3u8',
      isCastable: true,
    );

    await pumpView(
      tester,
      state: vodState(
        streams: [s1, s2],
        currentStream: ResolvedStream(
          url: s1.url!,
          provider: s1.provider,
          candidate: s1,
          isCastable: true,
        ),
        cast: const CastPlayback(
          device: device,
          isPlaying: true,
          tracks: [
            CastTrack(
              trackId: 1,
              type: 'AUDIO',
              language: 'it',
              name: 'Italian',
            ),
            CastTrack(
              trackId: 2,
              type: 'AUDIO',
              language: 'en',
              name: 'English',
            ),
            CastTrack(
              trackId: 3,
              type: 'TEXT',
              language: 'en',
              name: 'English CC',
            ),
          ],
          activeTrackIds: [1, 3],
        ),
      ),
    );

    // Switch VOD source
    await tester.tap(find.byIcon(Icons.high_quality_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SourceB'));
    await tester.pumpAndSettle();
    expect(controller.changedSource?.provider, 'SourceB');

    // Switch audio track
    await tester.tap(find.byIcon(Icons.audiotrack_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(controller.selectedAudio?.trackId, 2);

    // Disable subtitle track
    await tester.tap(find.byIcon(Icons.subtitles_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Off / Disable'));
    await tester.pumpAndSettle();
    expect(controller.clearedSubtitle, isTrue);
  });

  testWidgets('Stop Casting and Back invoke their callbacks', (tester) async {
    var wentBack = false;
    await pumpView(
      tester,
      onBackPressed: () => wentBack = true,
      state: vodState(
        cast: const CastPlayback(device: device, isPlaying: true),
      ),
    );

    await tester.tap(find.byIcon(Icons.stop));
    await tester.pump();
    expect(calls, contains('stopCasting'));

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pump();
    expect(wentBack, isTrue);
  });
}
