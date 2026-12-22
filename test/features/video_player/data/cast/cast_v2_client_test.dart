import 'dart:async';
import 'dart:convert';

import 'package:cinemuse_app/features/video_player/data/cast/cast_message_codec.dart';
import 'package:cinemuse_app/features/video_player/data/cast/cast_socket.dart';
import 'package:cinemuse_app/features/video_player/data/cast/cast_v2_client.dart';
import 'package:cinemuse_app/features/video_player/domain/cast_models.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeCastTransport implements CastTransport {
  final _incoming = StreamController<CastMessage>.broadcast();
  final List<CastMessage> sent = [];
  bool _closed = false;

  @override
  Stream<CastMessage> get messages => _incoming.stream;

  @override
  bool get isClosed => _closed;

  @override
  Future<void> send(CastMessage message) async {
    sent.add(message);
  }

  void receiveJson(
    String sourceId,
    String namespace,
    Map<String, dynamic> body,
  ) {
    _incoming.add(
      CastMessage(
        sourceId: sourceId,
        destinationId: CastV2Client.senderId,
        namespace: namespace,
        payloadUtf8: jsonEncode(body),
      ),
    );
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _incoming.close();
  }
}

void main() {
  const device = CastDeviceInfo(
    id: 'test-cast-id',
    name: 'Living Room TV',
    host: '192.168.1.17',
  );

  late _FakeCastTransport transport;
  late CastV2Client client;

  setUp(() {
    transport = _FakeCastTransport();
    client = CastV2Client(
      device,
      transportFactory: (_) async => transport,
      heartbeatInterval: const Duration(hours: 1),
      statusPollInterval: const Duration(hours: 1),
      launchTimeout: const Duration(seconds: 2),
    );
  });

  tearDown(() async {
    await client.dispose();
  });

  Future<void> connectWithStatus(Map<String, dynamic> receiverStatus) async {
    final future = client.connect();
    await Future<void>.delayed(Duration.zero);
    transport.receiveJson(CastV2Client.receiverId, CastV2Client.nsReceiver, {
      'type': 'RECEIVER_STATUS',
      'status': receiverStatus,
    });
    await future;
  }

  test(
    'routes receiver messages to receiver-0 even when another app runs',
    () async {
      await connectWithStatus({
        'volume': {'level': 0.7, 'muted': false},
        'applications': [
          {
            'appId': 'OTHERAPP',
            'sessionId': 'other-session',
            'transportId': 'other-transport',
          },
        ],
      });

      final launchFuture = client.launchApp();
      await Future<void>.delayed(Duration.zero);
      final launchMsg = transport.sent.lastWhere(
        (m) => m.jsonPayload?['type'] == 'LAUNCH',
      );
      expect(launchMsg.destinationId, CastV2Client.receiverId);
      expect(launchMsg.jsonPayload?['appId'], CastV2Client.defaultAppId);

      transport.receiveJson(CastV2Client.receiverId, CastV2Client.nsReceiver, {
        'type': 'RECEIVER_STATUS',
        'status': {
          'applications': [
            {
              'appId': CastV2Client.defaultAppId,
              'sessionId': 'cm-session',
              'transportId': 'cm-transport',
            },
          ],
        },
      });
      await launchFuture;

      await client.setVolume(0.4);
      final volMsg = transport.sent.lastWhere(
        (m) => m.jsonPayload?['type'] == 'SET_VOLUME',
      );
      expect(volMsg.destinationId, CastV2Client.receiverId);
      expect(volMsg.jsonPayload?['volume'], {'level': 0.4});

      final appConnect = transport.sent.lastWhere(
        (m) =>
            m.namespace == CastV2Client.nsConnection &&
            m.destinationId == 'cm-transport',
      );
      expect(appConnect.jsonPayload?['type'], 'CONNECT');
    },
  );

  test('rejoins existing 470EC56A session without sending LAUNCH', () async {
    await connectWithStatus({
      'applications': [
        {
          'appId': CastV2Client.defaultAppId,
          'sessionId': 'existing-session',
          'transportId': 'existing-transport',
        },
      ],
    });

    await client.launchApp();

    expect(
      transport.sent.where((m) => m.jsonPayload?['type'] == 'LAUNCH'),
      isEmpty,
    );
    expect(client.appSessionId, 'existing-session');
    expect(client.transportId, 'existing-transport');
  });

  test('sends rich metadata for Movie, TV Show, and Live TV', () async {
    await connectWithStatus({
      'applications': [
        {
          'appId': CastV2Client.defaultAppId,
          'sessionId': 's1',
          'transportId': 't1',
        },
      ],
    });
    await client.launchApp();

    await client.load(
      const CastLoadRequest(
        contentId: 'https://cdn.example/movie.m3u8',
        contentType: 'application/x-mpegURL',
        streamType: 'BUFFERED',
        currentTime: Duration(seconds: 90),
        title: 'Inception',
        imageUrl: 'https://image.tmdb.org/t/p/w500/poster.jpg',
        preferredAudioLanguage: 'en',
      ),
    );
    var load = transport.sent.lastWhere(
      (m) => m.jsonPayload?['type'] == 'LOAD',
    );
    expect(load.destinationId, 't1');
    expect(load.jsonPayload?['media']['metadata'], {
      'metadataType': 1,
      'title': 'Inception',
      'images': [
        {'url': 'https://image.tmdb.org/t/p/w500/poster.jpg'},
      ],
    });
    expect(load.jsonPayload?['customData'], {'preferredAudioLanguage': 'en'});

    await client.load(
      const CastLoadRequest(
        contentId: 'https://cdn.example/ep.m3u8',
        contentType: 'application/x-mpegURL',
        streamType: 'BUFFERED',
        title: 'Pilot',
        seriesTitle: 'My Show',
        season: 1,
        episode: 2,
      ),
    );
    load = transport.sent.lastWhere((m) => m.jsonPayload?['type'] == 'LOAD');
    expect(load.jsonPayload?['media']['metadata'], {
      'metadataType': 2,
      'title': 'Pilot',
      'seriesTitle': 'My Show',
      'season': 1,
      'episode': 2,
    });

    await client.load(
      const CastLoadRequest(
        contentId: 'https://cdn.example/live.m3u8',
        contentType: 'application/x-mpegURL',
        streamType: 'LIVE',
        title: 'Rai 1',
        subtitle: 'TG1',
        imageUrl: 'https://cdn.example/logos/rai1.png',
      ),
    );
    load = transport.sent.lastWhere((m) => m.jsonPayload?['type'] == 'LOAD');
    expect(load.jsonPayload?['media']['streamType'], 'LIVE');
    expect(load.jsonPayload?['media']['metadata'], {
      'metadataType': 0,
      'title': 'Rai 1',
      'subtitle': 'TG1',
      'images': [
        {'url': 'https://cdn.example/logos/rai1.png'},
      ],
    });
    expect(load.jsonPayload!.containsKey('currentTime'), isFalse);
  });

  test('syncs pause, play, seek, volume, tracks, and external stop', () async {
    await connectWithStatus({
      'volume': {'level': 0.5, 'muted': false},
      'applications': [
        {
          'appId': CastV2Client.defaultAppId,
          'sessionId': 's1',
          'transportId': 't1',
        },
      ],
    });
    await client.launchApp();

    final statuses = <CastMediaStatus>[];
    final sub = client.statusStream.listen(statuses.add);
    var externalStopped = false;
    final stopSub = client.onExternalStop.listen((_) => externalStopped = true);

    transport.receiveJson('t1', CastV2Client.nsMedia, {
      'type': 'MEDIA_STATUS',
      'status': [
        {
          'mediaSessionId': 1,
          'playerState': 'PLAYING',
          'currentTime': 120.5,
          'activeTrackIds': [10, 20],
          'media': {
            'duration': 3600,
            'streamType': 'BUFFERED',
            'tracks': [
              {'trackId': 10, 'type': 'AUDIO', 'language': 'it', 'name': 'ITA'},
              {'trackId': 11, 'type': 'AUDIO', 'language': 'en', 'name': 'ENG'},
              {'trackId': 20, 'type': 'TEXT', 'language': 'en', 'name': 'EN'},
            ],
          },
        },
      ],
    });
    await Future<void>.delayed(Duration.zero);

    expect(client.status.isPlaying, isTrue);
    expect(client.status.currentTime, const Duration(milliseconds: 120500));
    expect(client.status.duration, const Duration(seconds: 3600));
    expect(client.status.tracks, hasLength(3));

    await client.pause();
    await client.play();
    await client.seek(const Duration(seconds: 150));
    await client.setActiveTrackIds([10]);
    await client.selectAudioTrack(trackId: 11);

    expect(
      transport.sent.any(
        (m) =>
            m.destinationId == 't1' &&
            m.jsonPayload?['type'] == 'PAUSE' &&
            m.jsonPayload?['mediaSessionId'] == 1,
      ),
      isTrue,
    );
    expect(
      transport.sent.any(
        (m) =>
            m.destinationId == 't1' &&
            m.jsonPayload?['type'] == 'PLAY' &&
            m.jsonPayload?['mediaSessionId'] == 1,
      ),
      isTrue,
    );
    expect(
      transport.sent.any(
        (m) =>
            m.destinationId == 't1' &&
            m.jsonPayload?['type'] == 'SEEK' &&
            m.jsonPayload?['currentTime'] == 150.0,
      ),
      isTrue,
    );
    expect(
      transport.sent.any(
        (m) =>
            m.destinationId == 't1' &&
            m.jsonPayload?['type'] == 'EDIT_TRACKS_INFO' &&
            (m.jsonPayload?['activeTrackIds'] as List).single == 10,
      ),
      isTrue,
    );
    expect(
      transport.sent.any(
        (m) =>
            m.namespace == CastV2Client.nsCustom &&
            m.jsonPayload?['type'] == 'SET_AUDIO_TRACK' &&
            m.jsonPayload?['trackId'] == 11,
      ),
      isTrue,
    );

    // External volume change from Google Home
    transport.receiveJson(CastV2Client.receiverId, CastV2Client.nsReceiver, {
      'type': 'RECEIVER_STATUS',
      'status': {
        'volume': {'level': 0.25, 'muted': true},
        'applications': [
          {
            'appId': CastV2Client.defaultAppId,
            'sessionId': 's1',
            'transportId': 't1',
          },
        ],
      },
    });
    await Future<void>.delayed(Duration.zero);
    expect(client.status.volumeLevel, 0.25);
    expect(client.status.isMuted, isTrue);

    // External stop from Google Home
    transport.receiveJson(CastV2Client.receiverId, CastV2Client.nsReceiver, {
      'type': 'RECEIVER_STATUS',
      'status': {'applications': []},
    });
    await Future<void>.delayed(Duration.zero);
    expect(externalStopped, isTrue);

    await sub.cancel();
    await stopSub.cancel();
  });

  test('retires old mediaSessionId when switching media mid-session', () async {
    await connectWithStatus({
      'applications': [
        {
          'appId': CastV2Client.defaultAppId,
          'sessionId': 's1',
          'transportId': 't1',
        },
      ],
    });
    await client.launchApp();

    transport.receiveJson('t1', CastV2Client.nsMedia, {
      'type': 'MEDIA_STATUS',
      'status': [
        {'mediaSessionId': 1, 'playerState': 'PLAYING', 'currentTime': 40},
      ],
    });
    await Future<void>.delayed(Duration.zero);
    expect(client.mediaSessionId, 1);

    await client.load(
      const CastLoadRequest(
        contentId: 'https://cdn.example/ch2.m3u8',
        contentType: 'application/x-mpegURL',
        streamType: 'LIVE',
        title: 'Channel 2',
      ),
    );

    // Stale INTERRUPTED from retired session 1 must be ignored.
    transport.receiveJson('t1', CastV2Client.nsMedia, {
      'type': 'MEDIA_STATUS',
      'status': [
        {
          'mediaSessionId': 1,
          'playerState': 'IDLE',
          'idleReason': 'INTERRUPTED',
        },
      ],
    });
    await Future<void>.delayed(Duration.zero);
    expect(client.status.playerState, 'BUFFERING');

    // New session 2 takes over cleanly.
    transport.receiveJson('t1', CastV2Client.nsMedia, {
      'type': 'MEDIA_STATUS',
      'status': [
        {'mediaSessionId': 2, 'playerState': 'PLAYING', 'currentTime': 1},
      ],
    });
    await Future<void>.delayed(Duration.zero);
    expect(client.mediaSessionId, 2);
    expect(client.status.isPlaying, isTrue);
  });

  test('disconnect(stopApp: true) stops media and app on receiver-0', () async {
    await connectWithStatus({
      'applications': [
        {
          'appId': CastV2Client.defaultAppId,
          'sessionId': 's1',
          'transportId': 't1',
        },
      ],
    });
    await client.launchApp();
    transport.receiveJson('t1', CastV2Client.nsMedia, {
      'type': 'MEDIA_STATUS',
      'status': [
        {'mediaSessionId': 5, 'playerState': 'PLAYING', 'currentTime': 10},
      ],
    });
    await Future<void>.delayed(Duration.zero);

    await client.disconnect(stopApp: true);

    expect(
      transport.sent.any(
        (m) =>
            m.namespace == CastV2Client.nsMedia &&
            m.destinationId == 't1' &&
            m.jsonPayload?['type'] == 'STOP' &&
            m.jsonPayload?['mediaSessionId'] == 5,
      ),
      isTrue,
    );
    expect(
      transport.sent.any(
        (m) =>
            m.namespace == CastV2Client.nsReceiver &&
            m.destinationId == CastV2Client.receiverId &&
            m.jsonPayload?['type'] == 'STOP' &&
            m.jsonPayload?['sessionId'] == 's1',
      ),
      isTrue,
    );
    expect(transport.isClosed, isTrue);
  });

  test(
    'reconnects and rejoins 470EC56A when socket closes unexpectedly',
    () async {
      final transports = <_FakeCastTransport>[
        _FakeCastTransport(),
        _FakeCastTransport(),
      ];
      var attempt = 0;
      final reconnectingClient = CastV2Client(
        device,
        transportFactory: (_) async => transports[attempt++],
        heartbeatInterval: const Duration(hours: 1),
        statusPollInterval: const Duration(hours: 1),
        reconnectDelays: const [Duration.zero],
      );
      addTearDown(reconnectingClient.dispose);

      var externalStops = 0;
      final stopSub = reconnectingClient.onExternalStop.listen(
        (_) => externalStops++,
      );
      addTearDown(stopSub.cancel);

      final connectFuture = reconnectingClient.connect();
      await Future<void>.delayed(Duration.zero);
      transports[0].receiveJson(
        CastV2Client.receiverId,
        CastV2Client.nsReceiver,
        {
          'type': 'RECEIVER_STATUS',
          'status': {
            'applications': [
              {
                'appId': CastV2Client.defaultAppId,
                'sessionId': 's1',
                'transportId': 't1',
              },
            ],
          },
        },
      );
      await connectFuture;
      await reconnectingClient.launchApp();

      // Simulate OS dropping the TLS socket while TV keeps playing.
      await transports[0].close();
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(attempt, 2);
      transports[1].receiveJson(
        CastV2Client.receiverId,
        CastV2Client.nsReceiver,
        {
          'type': 'RECEIVER_STATUS',
          'status': {
            'applications': [
              {
                'appId': CastV2Client.defaultAppId,
                'sessionId': 's1',
                'transportId': 't1',
              },
            ],
          },
        },
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(externalStops, 0);
      expect(reconnectingClient.isConnected, isTrue);
      expect(
        transports[1].sent.any(
          (m) =>
              m.namespace == CastV2Client.nsConnection &&
              m.destinationId == 't1' &&
              m.jsonPayload?['type'] == 'CONNECT',
        ),
        isTrue,
      );
      expect(
        transports[1].sent.any(
          (m) =>
              m.namespace == CastV2Client.nsMedia &&
              m.destinationId == 't1' &&
              m.jsonPayload?['type'] == 'GET_STATUS',
        ),
        isTrue,
      );

      transports[1].receiveJson('t1', CastV2Client.nsMedia, {
        'type': 'MEDIA_STATUS',
        'status': [
          {'mediaSessionId': 9, 'playerState': 'PLAYING', 'currentTime': 321},
        ],
      });
      await Future<void>.delayed(Duration.zero);
      expect(
        reconnectingClient.status.currentTime,
        const Duration(seconds: 321),
      );
    },
  );

  test(
    'emits external stop on reconnect when 470EC56A is no longer running',
    () async {
      final transports = <_FakeCastTransport>[
        _FakeCastTransport(),
        _FakeCastTransport(),
      ];
      var attempt = 0;
      final reconnectingClient = CastV2Client(
        device,
        transportFactory: (_) async => transports[attempt++],
        heartbeatInterval: const Duration(hours: 1),
        statusPollInterval: const Duration(hours: 1),
        reconnectDelays: const [Duration.zero],
      );
      addTearDown(reconnectingClient.dispose);

      var externalStops = 0;
      final stopSub = reconnectingClient.onExternalStop.listen(
        (_) => externalStops++,
      );
      addTearDown(stopSub.cancel);

      final connectFuture = reconnectingClient.connect();
      await Future<void>.delayed(Duration.zero);
      transports[0].receiveJson(
        CastV2Client.receiverId,
        CastV2Client.nsReceiver,
        {
          'type': 'RECEIVER_STATUS',
          'status': {
            'applications': [
              {
                'appId': CastV2Client.defaultAppId,
                'sessionId': 's1',
                'transportId': 't1',
              },
            ],
          },
        },
      );
      await connectFuture;
      await reconnectingClient.launchApp();

      await transports[0].close();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      transports[1].receiveJson(
        CastV2Client.receiverId,
        CastV2Client.nsReceiver,
        {
          'type': 'RECEIVER_STATUS',
          'status': {'applications': []},
        },
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(externalStops, 1);
    },
  );

  test(
    'defers external stop while backgrounded and rejoins when resumed',
    () async {
      final resumedTransport = _FakeCastTransport();
      var attempt = 0;
      final reconnectingClient = CastV2Client(
        device,
        transportFactory: (_) async {
          attempt++;
          if (attempt == 1) return transport;
          if (attempt == 2) throw Exception('Device unreachable in doze');
          return resumedTransport;
        },
        heartbeatInterval: const Duration(hours: 1),
        statusPollInterval: const Duration(hours: 1),
        reconnectDelays: const [Duration.zero],
      );
      addTearDown(reconnectingClient.dispose);

      var externalStops = 0;
      final stopSub = reconnectingClient.onExternalStop.listen(
        (_) => externalStops++,
      );
      addTearDown(stopSub.cancel);

      final connectFuture = reconnectingClient.connect();
      await Future<void>.delayed(Duration.zero);
      transport.receiveJson(CastV2Client.receiverId, CastV2Client.nsReceiver, {
        'type': 'RECEIVER_STATUS',
        'status': {
          'applications': [
            {
              'appId': CastV2Client.defaultAppId,
              'sessionId': 's1',
              'transportId': 't1',
            },
          ],
        },
      });
      await connectFuture;
      await reconnectingClient.launchApp();

      reconnectingClient.setAppInBackground(true);
      await transport.close();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(externalStops, 0);
      expect(reconnectingClient.isConnected, isFalse);

      // Resuming the app triggers reconnect and rejoins the running session.
      reconnectingClient.setAppInBackground(false);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      resumedTransport.receiveJson(
        CastV2Client.receiverId,
        CastV2Client.nsReceiver,
        {
          'type': 'RECEIVER_STATUS',
          'status': {
            'applications': [
              {
                'appId': CastV2Client.defaultAppId,
                'sessionId': 's1',
                'transportId': 't1',
              },
            ],
          },
        },
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(externalStops, 0);
      expect(reconnectingClient.isConnected, isTrue);
    },
  );

  test(
    'emits external stop in foreground when all reconnect attempts fail',
    () async {
      var attempt = 0;
      final reconnectingClient = CastV2Client(
        device,
        transportFactory: (_) async {
          attempt++;
          if (attempt == 1) return transport;
          throw Exception('Network down');
        },
        heartbeatInterval: const Duration(hours: 1),
        statusPollInterval: const Duration(hours: 1),
        reconnectDelays: const [Duration.zero, Duration.zero],
      );
      addTearDown(reconnectingClient.dispose);

      var externalStops = 0;
      final stopSub = reconnectingClient.onExternalStop.listen(
        (_) => externalStops++,
      );
      addTearDown(stopSub.cancel);

      final connectFuture = reconnectingClient.connect();
      await Future<void>.delayed(Duration.zero);
      transport.receiveJson(CastV2Client.receiverId, CastV2Client.nsReceiver, {
        'type': 'RECEIVER_STATUS',
        'status': {
          'applications': [
            {
              'appId': CastV2Client.defaultAppId,
              'sessionId': 's1',
              'transportId': 't1',
            },
          ],
        },
      });
      await connectFuture;
      await reconnectingClient.launchApp();

      await transport.close();
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(attempt, 3);
      expect(externalStops, 1);
    },
  );
}
