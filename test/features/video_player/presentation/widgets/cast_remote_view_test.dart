import 'dart:async';

import 'package:cinemuse_app/core/application/provider_retry.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/services/system/app_full_screen.dart';
import 'package:cinemuse_app/features/live_tv/application/live_tv_providers.dart';
import 'package:cinemuse_app/features/live_tv/domain/channel_model.dart';
import 'package:cinemuse_app/features/live_tv/domain/epg_program.dart';
import 'package:cinemuse_app/features/live_tv/domain/stream_link.dart';
import 'package:cinemuse_app/features/live_tv/presentation/widgets/number_input_osd.dart';
import 'package:cinemuse_app/features/media/application/details_provider.dart';
import 'package:cinemuse_app/features/media/domain/episode_item.dart';
import 'package:cinemuse_app/features/settings/application/settings_service.dart';
import 'package:cinemuse_app/features/settings/domain/user_settings.dart';
import 'package:cinemuse_app/features/streaming/models/resolved_stream.dart';
import 'package:cinemuse_app/features/streaming/models/stream_candidate.dart';
import 'package:cinemuse_app/features/streaming/subtitles/subtitle_service.dart';
import 'package:cinemuse_app/features/video_player/application/cast_providers.dart';
import 'package:cinemuse_app/features/video_player/application/player_provider.dart';
import 'package:cinemuse_app/features/video_player/domain/cast_models.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/cast_remote_view.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/overlays/volume_brightness_hud.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/player_settings_panel.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/settings/cast_devices_view.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/settings/selectable_option_tile.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/video_playback_controls.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:mocktail/mocktail.dart';

class _MockVideoController extends Mock implements VideoController {}

class _FakeSettingsNotifier extends SettingsNotifier {
  @override
  UserSettings build() => const UserSettings();
}

class _FakeAppWindow extends AppWindow {
  final List<bool> fullScreenCalls = [];

  @override
  Future<void> setFullScreen(bool on) async => fullScreenCalls.add(on);
}

class _RecordedCalls {
  final List<String> calls = [];
  final List<Duration> seeks = [];
  final List<double> volumes = [];
  StreamCandidate? changedSource;
  CastTrack? selectedAudio;
  CastTrack? selectedSubtitle;
  bool clearedSubtitle = false;
  CastDeviceInfo? startedDevice;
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
  Future<void> startCasting(CastDeviceInfo device) async {
    recorded.startedDevice = device;
    recorded.calls.add('startCasting:${device.id}');
  }

  @override
  Future<void> stopCasting({bool resumeLocal = true}) async =>
      recorded.calls.add('stopCasting');

  @override
  Future<void> toggleCastMute() async => recorded.calls.add('toggleMute');

  @override
  Future<void> setCastVolume(double level) async {
    recorded.volumes.add(level);
    recorded.calls.add('volume:${(level * 100).round()}');
  }

  @override
  void setCastAppInBackground(bool inBackground) {
    recorded.calls.add('bg:$inBackground');
  }

  @override
  Future<bool> reconnectCastIfNeeded() async {
    recorded.calls.add('reconnect');
    return true;
  }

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
    name: 'Bedroom TV',
    host: '192.168.1.17',
    modelName: 'Chromecast',
  );
  const otherDevice = CastDeviceInfo(
    id: 'dev-2',
    name: 'Living Room TV',
    host: '192.168.1.22',
    modelName: 'Google TV',
  );
  const vodParams = PlayerParams('550', 'movie');
  const liveParams = PlayerParams('live', 'livetv');

  late _RecordedCalls controller;
  late List<String> calls;
  late _FakeAppWindow appWindow;
  late int discoveryBuildCount;

  void setViewport(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Future<void> pumpView(
    WidgetTester tester, {
    required CinemaPlayerState state,
    PlayerParams params = vodParams,
    Size viewport = const Size(1280, 720),
    VoidCallback? onBackPressed,
    List<Channel> channels = const [],
    List<CastDeviceInfo> discoveredDevices = const [device],
    EpgProgram? currentProgram,
    List<EpisodeItem>? seasonEpisodes,
  }) async {
    setViewport(tester, viewport);
    controller = _RecordedCalls();
    calls = controller.calls;
    appWindow = _FakeAppWindow();
    discoveryBuildCount = 0;
    await tester.pumpWidget(
      ProviderScope(
        retry: noProviderRetry,
        overrides: [
          playerControllerProvider.overrideWith2(
            (_) => _FakePlayerController(controller),
          ),
          settingsProvider.overrideWith(_FakeSettingsNotifier.new),
          subtitleServiceProvider.overrideWithValue(SubtitleService(const [])),
          appWindowProvider.overrideWithValue(appWindow),
          castDiscoveredDevicesProvider.overrideWith((_) {
            discoveryBuildCount++;
            return Stream.value(discoveredDevices);
          }),
          if (channels.isNotEmpty)
            channelsProvider.overrideWith((_) async => channels),
          if (currentProgram != null)
            currentProgramProvider.overrideWith((_, _) => currentProgram),
          if (seasonEpisodes != null)
            seasonEpisodesProvider.overrideWith((_, _) async => seasonEpisodes),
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
    String? overview,
  }) => CinemaPlayerState(
    controller: _MockVideoController(),
    availableStreams: streams,
    currentStream: currentStream,
    title: 'Inception',
    overview: overview,
    cast: cast,
  );

  Channel rai1() => Channel(
    lcn: 1,
    name: 'Rai 1',
    logo: '',
    links: [StreamLink(url: 'https://cdn.example/rai1.m3u8')],
  );

  CinemaPlayerState liveState(Channel channel) => CinemaPlayerState(
    controller: _MockVideoController(),
    availableStreams: const [],
    currentStream: null,
    title: 'Rai 1',
    isLive: true,
    live: LivePlayback(channel: channel),
    cast: const CastPlayback(device: device, isPlaying: true),
  );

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
  final notCastable = StreamCandidate(
    kind: StreamSourceKind.vod,
    title: 'Debrid Only',
    provider: 'SourceC',
    url: 'https://cdn.example/3.mkv',
  );

  const tracks = [
    CastTrack(trackId: 1, type: 'AUDIO', language: 'it', name: 'Italian'),
    CastTrack(trackId: 2, type: 'AUDIO', language: 'en', name: 'English'),
    CastTrack(trackId: 3, type: 'TEXT', language: 'fr', name: 'French'),
  ];

  testWidgets('a drag on VodSeekbar sends one seek, on release', (
    tester,
  ) async {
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

  testWidgets(
    '-10 s clamps to 0 and +10 s clamps to duration',
    (tester) async {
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

      await tester.tap(find.byIcon(Icons.replay_10_rounded));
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

      await tester.tap(find.byIcon(Icons.forward_10_rounded));
      await tester.pump();
      expect(controller.seeks, [const Duration(seconds: 100)]);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets(
    'pause and play reflect synced state and call controller',
    (tester) async {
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

      expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
      expect(find.text('5:00 / 1:00:00'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.pause_rounded));
      await tester.pump();
      expect(calls, contains('pause'));

      await pumpView(
        tester,
        state: vodState(
          cast: const CastPlayback(
            device: device,
            isPlaying: false,
            position: Duration(minutes: 7),
            duration: Duration(minutes: 60),
          ),
        ),
      );

      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
      expect(find.text('7:00 / 1:00:00'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      await tester.pump();
      expect(calls, contains('play'));
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets(
    'desktop Live TV reuses VideoPlaybackControls, places filled cast icon '
    'top-right, shows volume control, and has no unlink button',
    (tester) async {
      final ch1 = rai1();
      await pumpView(
        tester,
        params: liveParams,
        channels: [ch1],
        state: liveState(ch1),
      );

      expect(find.byType(VideoPlaybackControls), findsOneWidget);
      expect(find.text('LIVE'), findsOneWidget);
      expect(find.byIcon(Icons.replay_10_rounded), findsNothing);
      expect(find.byIcon(Icons.forward_10_rounded), findsNothing);
      expect(find.byIcon(Icons.skip_previous_rounded), findsOneWidget);
      expect(find.byIcon(Icons.skip_next_rounded), findsOneWidget);
      expect(find.byIcon(Icons.view_list_rounded), findsOneWidget);
      expect(find.byIcon(Icons.link_off_rounded), findsNothing);
      expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);
      expect(find.byIcon(Icons.stop_rounded), findsNothing);
      // Slider lives in the floating popup until focused or hovered.
      expect(find.byType(Slider), findsNothing);
      expect(
        find.descendant(
          of: find.byType(VideoPlaybackControls),
          matching: find.byIcon(Icons.cast_connected_rounded),
        ),
        findsNothing,
      );

      final topCastIcon = tester.widget<Icon>(
        find.byIcon(Icons.cast_connected_rounded).last,
      );
      expect(topCastIcon.color, AppTheme.accent);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets('sources open the player settings panel with castable sources '
      'only', (tester) async {
    await pumpView(
      tester,
      state: vodState(
        streams: [s1, s2, notCastable],
        currentStream: ResolvedStream(
          url: s1.url!,
          provider: s1.provider,
          candidate: s1,
          isCastable: true,
        ),
        cast: const CastPlayback(device: device, isPlaying: true),
      ),
    );

    await tester.tap(find.byIcon(Icons.high_quality_rounded));
    await tester.pumpAndSettle();

    expect(find.byType(PlayerSettingsPanel), findsOneWidget);
    expect(find.text('SELECT SOURCE'), findsOneWidget);
    expect(find.text('Debrid Only'), findsNothing);

    await tester.tap(find.text('Source 2').first);
    await tester.pumpAndSettle();
    expect(controller.changedSource?.provider, 'SourceB');
    expect(find.byType(PlayerSettingsPanel), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('tracks open the player settings panel with Audio and '
      'Subtitles tabs, no Look tab', (tester) async {
    await pumpView(
      tester,
      state: vodState(
        cast: const CastPlayback(
          device: device,
          isPlaying: true,
          tracks: tracks,
          activeTrackIds: [1, 3],
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.subtitles_rounded));
    await tester.pumpAndSettle();

    expect(find.byType(PlayerSettingsPanel), findsOneWidget);
    expect(find.text('AUDIO'), findsOneWidget);
    expect(find.text('SUBTITLES'), findsOneWidget);
    expect(find.text('LOOK'), findsNothing);
    expect(find.text('AUDIO TRACKS'), findsOneWidget);

    // Same labels as the local player (LanguageMapper); the panel stays open.
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(controller.selectedAudio?.trackId, 2);
    expect(find.byType(PlayerSettingsPanel), findsOneWidget);

    await tester.tap(find.text('SUBTITLES'));
    await tester.pumpAndSettle();
    expect(find.text('INTERNAL TRACKS'), findsOneWidget);
    await tester.tap(find.text('Off / Disable'));
    await tester.pumpAndSettle();
    expect(controller.clearedSubtitle, isTrue);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets(
    'Back exits the player; no Stop or unlink button exists',
    (tester) async {
      var backCount = 0;
      await pumpView(
        tester,
        onBackPressed: () => backCount++,
        state: vodState(
          cast: const CastPlayback(device: device, isPlaying: true),
        ),
      );

      expect(find.byIcon(Icons.link_off_rounded), findsNothing);
      expect(find.byIcon(Icons.stop_rounded), findsNothing);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pump();
      expect(backCount, 1);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets('status pill and PC cast icon open the shared Cast devices sheet '
      'with highlight, refresh, switching, and disconnect', (tester) async {
    await pumpView(
      tester,
      discoveredDevices: const [device, otherDevice],
      state: vodState(
        cast: const CastPlayback(device: device, isPlaying: true),
      ),
    );

    // Open via the top-center casting status pill.
    await tester.tap(find.text('Casting to Bedroom TV'));
    await tester.pumpAndSettle();

    expect(find.byType(PlayerSettingsPanel), findsOneWidget);
    expect(find.byType(CastDevicesView), findsOneWidget);
    expect(discoveryBuildCount, 1);

    final activeTile = tester.widget<SelectableOptionTile>(
      find.ancestor(
        of: find.text('Bedroom TV').last,
        matching: find.byType(SelectableOptionTile),
      ),
    );
    expect(activeTile.isSelected, isTrue);

    final otherTile = tester.widget<SelectableOptionTile>(
      find.ancestor(
        of: find.text('Living Room TV'),
        matching: find.byType(SelectableOptionTile),
      ),
    );
    expect(otherTile.isSelected, isFalse);

    // Refresh re-runs discovery.
    await tester.tap(find.byIcon(Icons.refresh_rounded));
    await tester.pumpAndSettle();
    expect(discoveryBuildCount, 2);

    // Switching devices calls startCasting and closes the sheet.
    await tester.tap(find.text('Living Room TV'));
    await tester.pumpAndSettle();
    expect(controller.startedDevice, otherDevice);
    expect(find.byType(PlayerSettingsPanel), findsNothing);

    // Re-open via the top-right filled cast icon and disconnect.
    await tester.tap(find.byTooltip('Connect to device'));
    await tester.pumpAndSettle();
    expect(find.byType(CastDevicesView), findsOneWidget);

    await tester.tap(find.text('Stop casting'));
    await tester.pumpAndSettle();
    expect(calls, contains('stopCasting'));
    expect(find.byType(PlayerSettingsPanel), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('CastDevicesView hides Disconnect when not casting', (
    tester,
  ) async {
    final recorded = _RecordedCalls();
    final state = CinemaPlayerState(
      controller: _MockVideoController(),
      availableStreams: const [],
      currentStream: null,
      title: 'Inception',
    );
    await tester.pumpWidget(
      ProviderScope(
        retry: noProviderRetry,
        overrides: [
          playerControllerProvider.overrideWith2(
            (_) => _FakePlayerController(recorded),
          ),
          castDiscoveredDevicesProvider.overrideWith(
            (_) => Stream.value(const [device]),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: CastDevicesView(state: state, params: vodParams),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Stop casting'), findsNothing);
    final tile = tester.widget<SelectableOptionTile>(
      find.byType(SelectableOptionTile),
    );
    expect(tile.isSelected, isFalse);

    await tester.tap(find.text('Bedroom TV'));
    await tester.pumpAndSettle();
    expect(recorded.startedDevice, device);
  });

  testWidgets('PC shows the fullscreen button and toggles app full screen', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    try {
      await pumpView(
        tester,
        state: vodState(
          cast: const CastPlayback(device: device, isPlaying: true),
        ),
      );

      expect(find.byIcon(Icons.fullscreen_rounded), findsOneWidget);
      await tester.tap(find.byIcon(Icons.fullscreen_rounded));
      await tester.pumpAndSettle();

      expect(appWindow.fullScreenCalls, [true]);
      expect(find.byIcon(Icons.fullscreen_exit_rounded), findsOneWidget);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets(
    'mobile VOD: no volume, no stop or unlink button, status pill between '
    'metadata and playback bar, settings below transport controls',
    (tester) async {
      await pumpView(
        tester,
        viewport: const Size(360, 800),
        state: vodState(
          streams: [s1],
          currentStream: ResolvedStream(
            url: s1.url!,
            provider: s1.provider,
            candidate: s1,
            isCastable: true,
          ),
          cast: const CastPlayback(
            device: device,
            isPlaying: true,
            position: Duration(minutes: 2),
            duration: Duration(minutes: 50),
            tracks: tracks,
            activeTrackIds: [1],
          ),
        ),
      );

      expect(find.byIcon(Icons.volume_up_rounded), findsNothing);
      expect(find.byIcon(Icons.volume_off_rounded), findsNothing);
      expect(find.byIcon(Icons.stop_rounded), findsNothing);
      expect(find.byIcon(Icons.link_off_rounded), findsNothing);
      expect(find.byIcon(Icons.fullscreen_rounded), findsNothing);
      // Only VodSeekbar slider is present (no volume slider).
      expect(find.byType(Slider), findsOneWidget);

      final title = tester.getRect(find.text('Inception'));
      final pill = tester.getRect(find.text('Casting to Bedroom TV'));
      final playPause = tester.getRect(find.byIcon(Icons.pause_rounded));
      final sources = tester.getRect(find.byIcon(Icons.high_quality_rounded));
      final tracksButton = tester.getRect(find.byIcon(Icons.subtitles_rounded));

      expect(pill.top, greaterThan(title.bottom));
      expect(pill.bottom, lessThan(playPause.top));
      expect(sources.top, greaterThan(playPause.bottom));
      expect(tracksButton.top, greaterThan(playPause.bottom));

      // Tapping status pill opens the shared Cast devices sheet.
      await tester.tap(find.text('Casting to Bedroom TV'));
      await tester.pumpAndSettle();
      expect(find.byType(CastDevicesView), findsOneWidget);
      expect(find.text('Stop casting'), findsOneWidget);
      await tester.tap(find.text('Stop casting'));
      await tester.pumpAndSettle();
      expect(calls, contains('stopCasting'));

      await tester.tap(find.byIcon(Icons.subtitles_rounded));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(PlayerSettingsPanel), findsOneWidget);
      expect(find.text('AUDIO'), findsOneWidget);
      expect(find.text('SUBTITLES'), findsOneWidget);
    },
  );

  testWidgets(
    'mobile Live TV: no volume, no stop or unlink button, channel list icon',
    (tester) async {
      final ch1 = rai1();
      await pumpView(
        tester,
        viewport: const Size(360, 800),
        params: liveParams,
        channels: [ch1],
        state: liveState(ch1),
      );

      expect(find.byIcon(Icons.volume_up_rounded), findsNothing);
      expect(find.byIcon(Icons.volume_off_rounded), findsNothing);
      expect(find.byIcon(Icons.stop_rounded), findsNothing);
      expect(find.byIcon(Icons.link_off_rounded), findsNothing);
      expect(find.byType(Slider), findsNothing);
      expect(find.byIcon(Icons.view_list_rounded), findsOneWidget);
    },
  );

  testWidgets('Live TV typing digits shows NumberInputOsd and Enter selects '
      'matching channel without toggling play/pause', (tester) async {
    final ch1 = rai1();
    final ch5 = Channel(
      lcn: 5,
      name: 'Canale 5',
      logo: '',
      links: [StreamLink(url: 'https://cdn.example/canale5.m3u8')],
    );
    await pumpView(
      tester,
      params: liveParams,
      channels: [ch1, ch5],
      state: liveState(ch1),
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(CastRemoteView)),
    );
    // Warm channelsProvider so ChannelNumberEntryNotifier.confirm() sees it.
    await container.read(channelsProvider.future);
    container.read(selectedChannelProvider.notifier).select(ch1);

    await tester.sendKeyEvent(LogicalKeyboardKey.digit5);
    await tester.pump();
    expect(find.byType(NumberInputOsd), findsOneWidget);
    expect(find.text('5'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(find.byType(NumberInputOsd), findsNothing);
    expect(container.read(selectedChannelProvider)?.lcn, 5);
    expect(calls, isNot(contains('pause')));
    expect(calls, isNot(contains('play')));
  });

  testWidgets('Live TV multi-digit channel number auto-confirms after delay', (
    tester,
  ) async {
    final ch1 = rai1();
    final ch50 = Channel(
      lcn: 50,
      name: 'Sky TG24',
      logo: '',
      links: [StreamLink(url: 'https://cdn.example/skytg24.m3u8')],
    );
    await pumpView(
      tester,
      params: liveParams,
      channels: [ch1, ch50],
      state: liveState(ch1),
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(CastRemoteView)),
    );
    await container.read(channelsProvider.future);
    container.read(selectedChannelProvider.notifier).select(ch1);

    await tester.sendKeyEvent(LogicalKeyboardKey.digit5);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.numpad0);
    await tester.pump();
    expect(find.text('50'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1600));
    expect(find.byType(NumberInputOsd), findsNothing);
    expect(container.read(selectedChannelProvider)?.lcn, 50);
  });

  testWidgets('Escape while typing clears NumberInputOsd without leaving', (
    tester,
  ) async {
    var backCount = 0;
    final ch1 = rai1();
    await pumpView(
      tester,
      params: liveParams,
      channels: [ch1],
      onBackPressed: () => backCount++,
      state: liveState(ch1),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.digit5);
    await tester.pump();
    expect(find.byType(NumberInputOsd), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(find.byType(NumberInputOsd), findsNothing);
    expect(backCount, 0);
  });

  testWidgets('VOD ignores digit keys and does not show NumberInputOsd', (
    tester,
  ) async {
    await pumpView(
      tester,
      state: vodState(
        cast: const CastPlayback(device: device, isPlaying: true),
      ),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.digit5);
    await tester.pump();
    expect(find.byType(NumberInputOsd), findsNothing);
  });

  testWidgets('movie Cast screen shows synopsis when overview is provided', (
    tester,
  ) async {
    const synopsis = 'A thief who steals corporate secrets through dreams.';
    await pumpView(
      tester,
      state: vodState(
        overview: synopsis,
        cast: const CastPlayback(device: device, isPlaying: true),
      ),
    );

    expect(find.text(synopsis), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('movie Cast screen omits synopsis when overview is empty', (
    tester,
  ) async {
    await pumpView(
      tester,
      state: vodState(
        overview: '   ',
        cast: const CastPlayback(device: device, isPlaying: true),
      ),
    );

    expect(find.text('   '), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TV episode Cast screen shows episode name and overview from '
      'seasonEpisodesProvider', (tester) async {
    const tvParams = PlayerParams('1396', 'tv', season: 1, episode: 2);
    const episodeOverview = 'Walt and Jesse deal with the aftermath.';
    await pumpView(
      tester,
      params: tvParams,
      seasonEpisodes: const [
        EpisodeItem(
          seasonNumber: 1,
          episodeNumber: 2,
          name: "Cat's in the Bag...",
          overview: episodeOverview,
        ),
      ],
      state: CinemaPlayerState(
        controller: _MockVideoController(),
        availableStreams: const [],
        currentStream: null,
        title: 'Breaking Bad',
        overview: 'Series fallback overview.',
        cast: const CastPlayback(device: device, isPlaying: true),
      ),
    );

    expect(find.text("Cat's in the Bag..."), findsOneWidget);
    expect(find.text(episodeOverview), findsOneWidget);
    expect(find.text('Series fallback overview.'), findsNothing);
  });

  testWidgets('TV episode Cast screen falls back to series overview when '
      'episode overview is empty', (tester) async {
    const tvParams = PlayerParams('1396', 'tv', season: 1, episode: 2);
    const seriesOverview = 'A chemistry teacher turns to cooking.';
    await pumpView(
      tester,
      params: tvParams,
      seasonEpisodes: const [
        EpisodeItem(
          seasonNumber: 1,
          episodeNumber: 2,
          name: "Cat's in the Bag...",
          overview: '   ',
        ),
      ],
      state: CinemaPlayerState(
        controller: _MockVideoController(),
        availableStreams: const [],
        currentStream: null,
        title: 'Breaking Bad',
        overview: seriesOverview,
        cast: const CastPlayback(device: device, isPlaying: true),
      ),
    );

    expect(find.text("Cat's in the Bag..."), findsOneWidget);
    expect(find.text(seriesOverview), findsOneWidget);
  });

  testWidgets('Live TV Cast screen shows program name, time range, and '
      'description on desktop', (tester) async {
    final ch1 = rai1();
    final program = EpgProgram(
      name: 'Evening News',
      startTime: DateTime(2026, 12, 21, 20, 0),
      endTime: DateTime(2026, 12, 21, 20, 35),
      description: 'Top national and international stories.',
    );
    await pumpView(
      tester,
      params: liveParams,
      channels: [ch1],
      currentProgram: program,
      state: liveState(ch1),
    );

    expect(find.text('Evening News'), findsOneWidget);
    expect(find.text(program.timeRange), findsOneWidget);
    expect(find.text(program.description!), findsOneWidget);
    expect(find.byIcon(Icons.schedule_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Live TV Cast screen shows program name, time range, and '
      'description on mobile without overflow', (tester) async {
    final ch1 = rai1();
    final program = EpgProgram(
      name: 'Evening News',
      startTime: DateTime(2026, 12, 21, 20, 0),
      endTime: DateTime(2026, 12, 21, 20, 35),
      description:
          'Top national and international stories from around the world.',
    );
    await pumpView(
      tester,
      viewport: const Size(360, 800),
      params: liveParams,
      channels: [ch1],
      currentProgram: program,
      state: liveState(ch1),
    );

    expect(find.text('Evening News'), findsOneWidget);
    expect(find.text(program.timeRange), findsOneWidget);
    expect(find.text(program.description!), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('VOD volume keys (+ / -) adjust Cast volume and show '
      'VolumeBrightnessHud; Up/Down do not change volume', (tester) async {
    await pumpView(
      tester,
      state: vodState(
        cast: const CastPlayback(
          device: device,
          isPlaying: true,
          volumeLevel: 0.5,
        ),
      ),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    expect(find.byType(VolumeBrightnessHud), findsNothing);
    expect(controller.volumes, isEmpty);

    await tester.sendKeyEvent(LogicalKeyboardKey.equal);
    await tester.pump();
    expect(find.byType(VolumeBrightnessHud), findsOneWidget);
    expect(find.text('55%'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.numpadAdd);
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('60%'), findsOneWidget);
    expect(controller.volumes, [0.6]);

    await tester.sendKeyEvent(LogicalKeyboardKey.minus);
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('55%'), findsOneWidget);
    expect(controller.volumes, [0.6, 0.55]);

    await tester.pump(const Duration(milliseconds: 950));
    expect(find.byType(VolumeBrightnessHud), findsNothing);
  });

  testWidgets('mouse scroll wheel adjusts Cast volume and shows HUD', (
    tester,
  ) async {
    await pumpView(
      tester,
      state: vodState(
        cast: const CastPlayback(
          device: device,
          isPlaying: true,
          volumeLevel: 0.4,
        ),
      ),
    );

    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(pointer.hover(const Offset(400, 300)));
    await tester.sendEventToBinding(pointer.scroll(const Offset(0, -100)));
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.byType(VolumeBrightnessHud), findsOneWidget);
    expect(find.text('45%'), findsOneWidget);
    expect(controller.volumes, [0.45]);

    await tester.sendEventToBinding(pointer.scroll(const Offset(0, 100)));
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('40%'), findsOneWidget);
    expect(controller.volumes, [0.45, 0.4]);

    await tester.pump(const Duration(milliseconds: 950));
  });

  testWidgets('M key toggles mute and flashes VolumeBrightnessHud at 0%', (
    tester,
  ) async {
    await pumpView(
      tester,
      state: vodState(
        cast: const CastPlayback(
          device: device,
          isPlaying: true,
          volumeLevel: 0.65,
        ),
      ),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.keyM);
    await tester.pump();
    expect(calls, contains('toggleMute'));
    expect(find.byType(VolumeBrightnessHud), findsOneWidget);
    expect(find.text('0%'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 950));
  });

  testWidgets('remote volume update flashes VolumeBrightnessHud', (
    tester,
  ) async {
    await pumpView(
      tester,
      state: vodState(
        cast: const CastPlayback(
          device: device,
          isPlaying: true,
          volumeLevel: 0.5,
        ),
      ),
    );
    expect(find.byType(VolumeBrightnessHud), findsNothing);

    await tester.pumpWidget(
      ProviderScope(
        retry: noProviderRetry,
        overrides: [
          playerControllerProvider.overrideWith2(
            (_) => _FakePlayerController(controller),
          ),
          settingsProvider.overrideWith(_FakeSettingsNotifier.new),
          subtitleServiceProvider.overrideWithValue(SubtitleService(const [])),
          appWindowProvider.overrideWithValue(appWindow),
          castDiscoveredDevicesProvider.overrideWith(
            (_) => Stream.value(const [device]),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: CastRemoteView(
            playerState: vodState(
              cast: const CastPlayback(
                device: device,
                isPlaying: true,
                volumeLevel: 0.75,
              ),
            ),
            params: vodParams,
            onBackPressed: () {},
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(VolumeBrightnessHud), findsOneWidget);
    expect(find.text('75%'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 950));
    expect(find.byType(VolumeBrightnessHud), findsNothing);
  });
}
