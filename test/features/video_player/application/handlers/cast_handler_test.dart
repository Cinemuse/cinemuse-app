import 'dart:async';

import 'package:cinemuse_app/core/network/network_providers.dart';
import 'package:cinemuse_app/features/settings/domain/subtitle_style.dart';
import 'package:cinemuse_app/features/streaming/models/resolved_stream.dart';
import 'package:cinemuse_app/features/streaming/models/stream_candidate.dart';
import 'package:cinemuse_app/features/streaming/subtitles/external_subtitle.dart';
import 'package:cinemuse_app/features/streaming/subtitles/subtitle_service.dart';
import 'package:cinemuse_app/features/video_player/application/handlers/cast_handler.dart';
import 'package:cinemuse_app/features/video_player/data/cast/cast_local_server.dart';
import 'package:cinemuse_app/features/video_player/data/cast/cast_v2_client.dart';
import 'package:cinemuse_app/features/video_player/domain/cast_models.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit/media_kit.dart';
import 'package:mocktail/mocktail.dart';

class _MockDio extends Mock implements Dio {}

class _MockSubtitleService extends Mock implements SubtitleService {}

class _FakeCastLocalServer extends CastLocalServer {
  bool started = false;
  bool stopped = false;
  int clearedCount = 0;
  final List<String> registeredSubs = [];

  @override
  bool get isRunning => started && !stopped;

  @override
  Future<void> start({required String targetHost}) async {
    started = true;
    stopped = false;
  }

  @override
  String registerSubtitle(String content, {bool isVtt = false}) {
    registeredSubs.add(content);
    return 'http://192.168.1.25:55555/tok/sub_${registeredSubs.length}.vtt';
  }

  @override
  void clearEntries() {
    clearedCount++;
  }

  @override
  Future<void> stop() async {
    stopped = true;
  }
}

class _FakeCastV2Client extends CastV2Client {
  _FakeCastV2Client(super.device);

  final statusCtrl = StreamController<CastMediaStatus>.broadcast();
  final externalStopCtrl = StreamController<void>.broadcast();
  final errorCtrl = StreamController<String>.broadcast();

  final List<CastLoadRequest> loads = [];
  final List<String> calls = [];
  List<int>? lastActiveTrackIds;
  int? lastAudioTrackId;
  String? lastAudioLang;
  Duration? lastSeek;
  double? lastVolume;
  bool? lastMuted;
  bool? lastDisconnectStopApp;
  bool launchCalled = false;

  @override
  Stream<CastMediaStatus> get statusStream => statusCtrl.stream;

  @override
  Stream<void> get onExternalStop => externalStopCtrl.stream;

  @override
  Stream<String> get onPlayerError => errorCtrl.stream;

  @override
  Future<void> connect() async => calls.add('connect');

  @override
  Future<void> launchApp() async {
    launchCalled = true;
    calls.add('launch');
  }

  @override
  Future<void> load(CastLoadRequest request) async {
    loads.add(request);
    calls.add('load');
  }

  @override
  Future<void> play() async => calls.add('play');

  @override
  Future<void> pause() async => calls.add('pause');

  @override
  Future<void> seek(Duration position) async {
    lastSeek = position;
    calls.add('seek');
  }

  @override
  Future<void> setVolume(double level) async {
    lastVolume = level;
    calls.add('volume');
  }

  @override
  Future<void> setMuted(bool muted) async {
    lastMuted = muted;
    calls.add('muted');
  }

  @override
  Future<void> setActiveTrackIds(List<int> trackIds) async {
    lastActiveTrackIds = trackIds;
    calls.add('editTracks');
  }

  @override
  Future<void> selectAudioTrack({int? trackId, String? language}) async {
    lastAudioTrackId = trackId;
    lastAudioLang = language;
    calls.add('selectAudio');
  }

  @override
  Future<void> disconnect({bool stopApp = true}) async {
    lastDisconnectStopApp = stopApp;
    calls.add('disconnect');
  }

  @override
  Future<void> dispose() async {
    await statusCtrl.close();
    await externalStopCtrl.close();
    await errorCtrl.close();
  }
}

void main() {
  setUpAll(() {
    registerFallbackValue(Options());
    registerFallbackValue(
      const ExternalSubtitle(
        id: '',
        language: '',
        format: 'srt',
        providerName: '',
        title: '',
      ),
    );
  });

  const device = CastDeviceInfo(
    id: 'dev-1',
    name: 'Camera da letto sere',
    host: '192.168.1.17',
  );

  ResolvedStream vodStream({String url = 'https://cdn.example/vod.m3u8'}) =>
      ResolvedStream(
        url: url,
        castUrl: url,
        provider: 'Native',
        isCastable: true,
        candidate: StreamCandidate(
          kind: StreamSourceKind.vod,
          title: 'Inception',
          url: url,
          castUrl: url,
          provider: 'Native',
          isCastable: true,
        ),
      );

  ResolvedStream liveStream({String url = 'https://cdn.example/rai1.m3u8'}) =>
      ResolvedStream(
        url: url,
        provider: 'Rai',
        isCastable: true,
        candidate: StreamCandidate(
          kind: StreamSourceKind.live,
          title: 'Rai 1',
          url: url,
          provider: 'Rai',
          isCastable: true,
        ),
      );

  late _MockDio dio;
  late _MockSubtitleService subService;
  late _FakeCastV2Client fakeClient;
  late _FakeCastLocalServer fakeServer;
  late ProviderContainer container;
  late CastHandler handler;

  setUp(() {
    dio = _MockDio();
    subService = _MockSubtitleService();
    fakeClient = _FakeCastV2Client(device);
    fakeServer = _FakeCastLocalServer();

    final provider = Provider<CastHandler>((ref) {
      return CastHandler(
        ref,
        clientFactory: (_) => fakeClient,
        serverFactory: () => fakeServer,
      );
    });

    container = ProviderContainer(
      overrides: [
        dioProvider.overrideWithValue(dio),
        subtitleServiceProvider.overrideWithValue(subService),
      ],
    );
    handler = container.read(provider);
  });

  tearDown(() async {
    await handler.stopCasting(stopReceiverApp: false);
    container.dispose();
  });

  test(
    'starts VOD cast with poster, audio preference, and external SRT sub',
    () async {
      when(
        () => dio.get<String>(any(), options: any(named: 'options')),
      ).thenAnswer(
        (_) async => Response<String>(
          requestOptions: RequestOptions(path: 'https://subs.example/en.srt'),
          statusCode: 200,
          data: '1\r\n00:00:01,000 --> 00:00:02,000\r\nHello\r\n',
        ),
      );

      await handler.startCasting(
        device,
        vodStream(),
        'Inception',
        const Duration(seconds: 75),
        isLive: false,
        posterUrl: 'https://image.tmdb.org/t/p/w500/poster.jpg',
        preferredAudioLanguage: 'en',
        activeSubtitleTrack: SubtitleTrack.uri(
          'https://subs.example/en.srt',
          title: 'English SRT',
          language: 'en',
        ),
        subtitleStyle: const SubtitleStyle(),
      );

      expect(fakeClient.launchCalled, isTrue);
      expect(fakeServer.started, isTrue);
      expect(fakeServer.registeredSubs, hasLength(1));
      final load = fakeClient.loads.single;
      expect(load.streamType, 'BUFFERED');
      expect(load.currentTime, const Duration(seconds: 75));
      expect(load.imageUrl, 'https://image.tmdb.org/t/p/w500/poster.jpg');
      expect(load.preferredAudioLanguage, 'en');
      expect(load.tracks, hasLength(1));
      expect(load.activeTrackIds, [CastHandler.externalSubtitleTrackId]);
      expect(load.textTrackStyle, isNotNull);
    },
  );

  test('starts Live TV cast with channel logo and LIVE streamType', () async {
    await handler.startCasting(
      device,
      liveStream(),
      'Rai 1',
      Duration.zero,
      isLive: true,
      channelLogoUrl: 'https://cdn.example/logos/rai1.png',
      subtitle: 'TG1',
    );

    final load = fakeClient.loads.single;
    expect(load.isLive, isTrue);
    expect(load.currentTime, isNull);
    expect(load.title, 'Rai 1');
    expect(load.subtitle, 'TG1');
    expect(load.imageUrl, 'https://cdn.example/logos/rai1.png');
  });

  test(
    'handles pause, play, seek, volume, mute, sync, and track switching',
    () async {
      final updates = <CastPlayback>[];
      var externalStopped = false;
      handler.onStateChanged = updates.add;
      handler.onExternalStop = () => externalStopped = true;

      await handler.startCasting(
        device,
        vodStream(),
        'Inception',
        Duration.zero,
        isLive: false,
      );

      fakeClient.statusCtrl.add(
        const CastMediaStatus(
          mediaSessionId: 1,
          playerState: 'PLAYING',
          currentTime: Duration(seconds: 120),
          duration: Duration(seconds: 3600),
          volumeLevel: 0.6,
          isMuted: false,
          tracks: [
            CastTrack(trackId: 1, type: 'AUDIO', language: 'it', name: 'ITA'),
            CastTrack(trackId: 2, type: 'AUDIO', language: 'en', name: 'ENG'),
            CastTrack(trackId: 3, type: 'TEXT', language: 'en', name: 'EN'),
          ],
          activeTrackIds: [1, 3],
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(handler.playback?.isPlaying, isTrue);
      expect(handler.playback?.position, const Duration(seconds: 120));
      expect(handler.playback?.volumeLevel, 0.6);

      await handler.pause();
      await handler.play();
      await handler.seek(const Duration(seconds: 200));
      await handler.setVolume(0.8);
      await handler.setMuted(true);
      await handler.selectAudioTrack(handler.playback!.audioTracks[1]);
      await handler.selectSubtitleTrack(null);

      expect(
        fakeClient.calls,
        containsAll([
          'pause',
          'play',
          'seek',
          'volume',
          'muted',
          'selectAudio',
          'editTracks',
        ]),
      );
      expect(fakeClient.lastSeek, const Duration(seconds: 200));
      expect(fakeClient.lastVolume, 0.8);
      expect(fakeClient.lastMuted, isTrue);
      expect(fakeClient.lastAudioTrackId, 2);
      // Turning subtitles off keeps the active audio track selected.
      expect(fakeClient.lastActiveTrackIds, [1]);

      fakeClient.externalStopCtrl.add(null);
      await Future<void>.delayed(Duration.zero);
      expect(externalStopped, isTrue);
    },
  );

  test(
    'switches VOD source and Live TV channel without relaunching app',
    () async {
      await handler.startCasting(
        device,
        vodStream(url: 'https://cdn.example/vod1.m3u8'),
        'Inception',
        const Duration(seconds: 50),
        isLive: false,
      );
      fakeClient.statusCtrl.add(
        const CastMediaStatus(
          mediaSessionId: 1,
          playerState: 'PLAYING',
          currentTime: Duration(seconds: 180),
          duration: Duration(seconds: 3600),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      await handler.loadStream(
        vodStream(url: 'https://cdn.example/vod2.m3u8'),
        'Inception',
        handler.currentPosition,
        isLive: false,
      );
      expect(fakeClient.loads, hasLength(2));
      expect(fakeClient.loads.last.contentId, 'https://cdn.example/vod2.m3u8');
      expect(fakeClient.loads.last.currentTime, const Duration(seconds: 180));
      expect(fakeClient.calls.where((c) => c == 'launch'), hasLength(1));

      await handler.loadStream(
        liveStream(url: 'https://cdn.example/canale5.m3u8'),
        'Canale 5',
        Duration.zero,
        isLive: true,
        channelLogoUrl: 'https://cdn.example/logos/canale5.png',
        subtitle: 'News',
      );
      expect(fakeClient.loads.last.isLive, isTrue);
      expect(fakeClient.loads.last.title, 'Canale 5');
      expect(
        fakeClient.loads.last.imageUrl,
        'https://cdn.example/logos/canale5.png',
      );
      expect(fakeClient.calls.where((c) => c == 'launch'), hasLength(1));
    },
  );

  test(
    'applyExternalSubtitle downloads, converts, and reloads at current position',
    () async {
      when(
        () => subService.getDownloadUrl(any()),
      ).thenAnswer((_) async => 'https://subs.example/movie.srt');
      when(
        () => dio.get<String>(any(), options: any(named: 'options')),
      ).thenAnswer(
        (_) async => Response<String>(
          requestOptions: RequestOptions(
            path: 'https://subs.example/movie.srt',
          ),
          statusCode: 200,
          data: '1\n00:00:02,000 --> 00:00:04,000\nCiao\n',
        ),
      );

      await handler.startCasting(
        device,
        vodStream(),
        'Inception',
        const Duration(seconds: 40),
        isLive: false,
      );

      await handler.applyExternalSubtitle(
        const ExternalSubtitle(
          id: '1',
          title: 'Italian Sub',
          language: 'it',
          format: 'srt',
          providerName: 'OpenSubtitles',
        ),
        const SubtitleStyle(),
      );

      expect(fakeServer.registeredSubs, hasLength(1));
      expect(fakeClient.loads, hasLength(2));
      expect(fakeClient.loads.last.activeTrackIds, [
        CastHandler.externalSubtitleTrackId,
      ]);
    },
  );

  test(
    'stopCasting returns last position and cleans up client and server',
    () async {
      when(
        () => dio.get<String>(any(), options: any(named: 'options')),
      ).thenAnswer(
        (_) async => Response<String>(
          requestOptions: RequestOptions(path: 'https://subs.example/en.srt'),
          statusCode: 200,
          data: '1\n00:00:01,000 --> 00:00:02,000\nHi\n',
        ),
      );

      await handler.startCasting(
        device,
        vodStream(),
        'Inception',
        const Duration(seconds: 10),
        isLive: false,
        activeSubtitleTrack: SubtitleTrack.uri(
          'https://subs.example/en.srt',
          title: 'EN',
          language: 'en',
        ),
      );
      fakeClient.statusCtrl.add(
        const CastMediaStatus(
          mediaSessionId: 1,
          playerState: 'PLAYING',
          currentTime: Duration(seconds: 245),
          duration: Duration(seconds: 3600),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      final lastPos = await handler.stopCasting();

      expect(lastPos, const Duration(seconds: 245));
      expect(fakeClient.lastDisconnectStopApp, isTrue);
      expect(fakeServer.stopped, isTrue);
      expect(handler.isCasting, isFalse);
    },
  );
}
