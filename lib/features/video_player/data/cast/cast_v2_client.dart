import 'dart:async';
import 'dart:convert';

import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/core/utils/app_logger.dart';
import 'package:cinemuse_app/features/video_player/data/cast/cast_message_codec.dart';
import 'package:cinemuse_app/features/video_player/data/cast/cast_protocol_messages.dart';
import 'package:cinemuse_app/features/video_player/data/cast/cast_socket.dart';
import 'package:cinemuse_app/features/video_player/domain/cast_models.dart';

/// Pure-Dart CastV2 protocol client targeting Cinemuse's published CAF v3
/// receiver (`470EC56A`) with strict `'receiver-0'` vs app `transportId`
/// routing, session rejoin, two-way status/volume sync, and custom audio track
/// switching.
class CastV2Client {
  static const String _logTag = 'CastV2Client';

  static const String defaultAppId = '470EC56A';
  static const String receiverId = 'receiver-0';
  static const String senderId = 'sender-0';

  static const String nsConnection = 'urn:x-cast:com.google.cast.tp.connection';
  static const String nsHeartbeat = 'urn:x-cast:com.google.cast.tp.heartbeat';
  static const String nsReceiver = 'urn:x-cast:com.google.cast.receiver';
  static const String nsMedia = 'urn:x-cast:com.google.cast.media';
  static const String nsCustom = 'urn:x-cast:app.cinemuse.cast';

  final CastDeviceInfo device;
  final String appId;
  final Future<CastTransport> Function(CastDeviceInfo device) _transportFactory;
  final Duration heartbeatInterval;
  final Duration statusPollInterval;
  final Duration launchTimeout;
  final List<Duration> reconnectDelays;

  CastTransport? _transport;
  StreamSubscription<CastMessage>? _messageSub;
  Timer? _heartbeatTimer;
  Timer? _statusPollTimer;
  Timer? _positionTickTimer;

  int _requestId = 1;
  String? _appSessionId;
  String? _transportId;
  int? _mediaSessionId;
  final Set<int> _retiredMediaSessionIds = {};

  bool _appConnected = false;
  bool _isDisconnecting = false;
  bool _isReconnecting = false;
  bool _isInBackground = false;
  bool _needsReconnectOnResume = false;
  bool _hasLaunchedOrJoined = false;
  DateTime? _lastStatusAt;

  CastMediaStatus _status = const CastMediaStatus();
  Completer<void>? _launchCompleter;
  Completer<void>? _initialStatusCompleter;
  Completer<bool>? _reconnectCompleter;

  final StreamController<CastMediaStatus> _statusController =
      StreamController<CastMediaStatus>.broadcast();
  final StreamController<void> _externalStopController =
      StreamController<void>.broadcast();
  final StreamController<String> _errorController =
      StreamController<String>.broadcast();

  CastV2Client(
    this.device, {
    this.appId = defaultAppId,
    Future<CastTransport> Function(CastDeviceInfo device)? transportFactory,
    this.heartbeatInterval = const Duration(seconds: 5),
    this.statusPollInterval = const Duration(seconds: 5),
    this.launchTimeout = const Duration(seconds: 15),
    this.reconnectDelays = const [
      Duration(milliseconds: 500),
      Duration(seconds: 2),
      Duration(seconds: 5),
    ],
  }) : _transportFactory =
           transportFactory ??
           ((d) => CastTlsSocket.connect(d.host, port: d.port));

  Stream<CastMediaStatus> get statusStream => _statusController.stream;
  Stream<void> get onExternalStop => _externalStopController.stream;
  Stream<String> get onPlayerError => _errorController.stream;

  CastMediaStatus get status => _status;
  bool get isConnected => _transport != null && !_transport!.isClosed;
  String? get transportId => _transportId;
  String? get appSessionId => _appSessionId;
  int? get mediaSessionId => _mediaSessionId;

  /// Connects to the receiver over TLS and queries initial `RECEIVER_STATUS`.
  Future<void> connect() async {
    _isDisconnecting = false;
    final transport = await _transportFactory(device);
    await _attachTransportAndQueryStatus(transport);
  }

  Future<void> _attachTransportAndQueryStatus(CastTransport transport) async {
    _transport = transport;
    _messageSub = transport.messages.listen(
      _handleMessage,
      onError: (Object error, StackTrace st) {
        AppLogger.warn(_logTag, 'Cast socket error', error: error);
        if (!_errorController.isClosed) _errorController.add(error.toString());
      },
      onDone: _handleTransportClosed,
    );

    await _sendJson(receiverId, nsConnection, {'type': 'CONNECT'});
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(heartbeatInterval, (_) {
      unawaited(_sendJson(receiverId, nsHeartbeat, {'type': 'PING'}));
    });

    _initialStatusCompleter = Completer<void>();
    await _sendJson(receiverId, nsReceiver, {
      'type': 'GET_STATUS',
      'requestId': _requestId++,
    });

    try {
      await _initialStatusCompleter!.future.timeout(const Duration(seconds: 5));
    } catch (_) {
      // Initial status is best-effort; callers check _transportId / status.
    } finally {
      _initialStatusCompleter = null;
    }
  }

  /// Launches [appId] on the Chromecast, or rejoins if it is already running.
  Future<void> launchApp() async {
    if (!isConnected) {
      throw const NetworkFailure('Cast device is not connected');
    }

    if (_transportId != null && _appSessionId != null) {
      await _connectToApp();
      return;
    }

    final completer = Completer<void>();
    _launchCompleter = completer;

    await _sendJson(receiverId, nsReceiver, {
      'type': 'LAUNCH',
      'appId': appId,
      'requestId': _requestId++,
    });

    try {
      await completer.future.timeout(launchTimeout);
    } on TimeoutException catch (e, st) {
      throw NetworkFailure(
        'Timed out launching Cast app $appId',
        cause: e,
        stackTrace: st,
      );
    } finally {
      if (identical(_launchCompleter, completer)) _launchCompleter = null;
    }

    await _connectToApp();
  }

  Future<void> _connectToApp() async {
    final target = _transportId;
    if (target == null) {
      throw StreamingFailure(
        'Receiver did not report a transportId for $appId',
      );
    }
    if (!_appConnected) {
      await _sendJson(target, nsConnection, {'type': 'CONNECT'});
      _appConnected = true;
    }
    _hasLaunchedOrJoined = true;

    _statusPollTimer?.cancel();
    _statusPollTimer = Timer.periodic(statusPollInterval, (_) {
      unawaited(requestMediaStatus());
    });
  }

  /// Loads media on the active receiver app. Retires any previous
  /// `mediaSessionId` so its `IDLE / INTERRUPTED` event is ignored cleanly.
  Future<void> load(CastLoadRequest request) async {
    final target = _transportId;
    if (target == null) {
      throw StreamingFailure('Cast receiver app $appId is not launched');
    }
    if (_mediaSessionId != null) {
      _retiredMediaSessionIds.add(_mediaSessionId!);
      _mediaSessionId = null;
    }

    _status = _status.copyWith(
      mediaSessionId: null,
      playerState: 'BUFFERING',
      idleReason: null,
      currentTime: request.isLive
          ? Duration.zero
          : (request.currentTime ?? Duration.zero),
      duration: request.isLive ? Duration.zero : _status.duration,
      isLive: request.isLive,
      tracks: request.tracks,
      activeTrackIds: request.activeTrackIds,
    );
    _emitStatus();

    await _sendJson(
      target,
      nsMedia,
      CastProtocolMessages.buildLoadPayload(request, _requestId++),
    );
  }

  Future<void> requestMediaStatus() async {
    final target = _transportId;
    if (!isConnected || target == null) return;
    await _sendJson(target, nsMedia, {
      'type': 'GET_STATUS',
      'requestId': _requestId++,
    });
  }

  Future<void> play() => _sendMediaCommand('PLAY');
  Future<void> pause() => _sendMediaCommand('PAUSE');

  Future<void> seek(Duration position) async {
    final clamped = position < Duration.zero ? Duration.zero : position;
    _status = _status.copyWith(currentTime: clamped);
    _lastStatusAt = DateTime.now();
    _emitStatus();
    await _sendMediaCommand('SEEK', {
      'currentTime': clamped.inMilliseconds / 1000.0,
    });
  }

  /// Sets the Chromecast device volume (`0.0` to `1.0`) via `'receiver-0'`.
  Future<void> setVolume(double level) async {
    if (!isConnected) return;
    final clamped = level.clamp(0.0, 1.0);
    _status = _status.copyWith(volumeLevel: clamped);
    _emitStatus();
    await _sendJson(receiverId, nsReceiver, {
      'type': 'SET_VOLUME',
      'volume': {'level': clamped},
      'requestId': _requestId++,
    });
  }

  /// Sets mute state on the Chromecast device via `'receiver-0'`.
  Future<void> setMuted(bool muted) async {
    if (!isConnected) return;
    _status = _status.copyWith(isMuted: muted);
    _emitStatus();
    await _sendJson(receiverId, nsReceiver, {
      'type': 'SET_VOLUME',
      'volume': {'muted': muted},
      'requestId': _requestId++,
    });
  }

  /// Updates the active audio/text track IDs via `EDIT_TRACKS_INFO`.
  Future<void> setActiveTrackIds(List<int> trackIds) =>
      _sendMediaCommand('EDIT_TRACKS_INFO', {'activeTrackIds': trackIds});

  /// Switches audio via the custom receiver namespace (`urn:x-cast:app.cinemuse.cast`).
  Future<void> selectAudioTrack({int? trackId, String? language}) async {
    final target = _transportId;
    if (target == null) return;
    if (trackId != null) {
      await _sendJson(target, nsCustom, {
        'type': 'SET_AUDIO_TRACK',
        'trackId': trackId,
      });
    } else if (language != null && language.isNotEmpty) {
      await _sendJson(target, nsCustom, {
        'type': 'SET_AUDIO_LANGUAGE',
        'language': language,
      });
    }
  }

  Future<void> stopMedia() async {
    final sessionId = _mediaSessionId;
    if (_transportId == null || sessionId == null) return;
    _retiredMediaSessionIds.add(sessionId);
    await _sendMediaCommand('STOP');
    _mediaSessionId = null;
  }

  Future<void> stopApp() async {
    final sessionId = _appSessionId;
    if (!isConnected || sessionId == null) return;
    await _sendJson(receiverId, nsReceiver, {
      'type': 'STOP',
      'sessionId': sessionId,
      'requestId': _requestId++,
    });
    _appSessionId = null;
    _transportId = null;
    _appConnected = false;
  }

  /// Tracks whether the sender app is backgrounded/locked so socket drops
  /// wait to reconnect on resume instead of terminating the UI session.
  void setAppInBackground(bool inBackground) {
    _isInBackground = inBackground;
    if (!inBackground &&
        (_needsReconnectOnResume || (_hasLaunchedOrJoined && !isConnected))) {
      unawaited(reconnectIfNeeded());
    }
  }

  /// Refreshes status if still connected, or attempts to reconnect and rejoin
  /// [appId] if the socket dropped while sleeping or on a transient Wi-Fi blip.
  Future<bool> reconnectIfNeeded() async {
    if (_isDisconnecting || !_hasLaunchedOrJoined) return false;
    if (isConnected) {
      unawaited(
        _sendJson(receiverId, nsReceiver, {
          'type': 'GET_STATUS',
          'requestId': _requestId++,
        }),
      );
      unawaited(requestMediaStatus());
      return true;
    }
    return _attemptReconnect();
  }

  /// Cleanly stops media/app (when [stopApp] is true) and closes the socket.
  Future<void> disconnect({bool stopApp = true}) async {
    if (_isDisconnecting) return;
    _isDisconnecting = true;
    _needsReconnectOnResume = false;
    _stopTimers();

    final initial = _initialStatusCompleter;
    if (initial != null && !initial.isCompleted) initial.complete();

    if (stopApp && isConnected) {
      try {
        await stopMedia();
        await this.stopApp();
      } catch (e) {
        AppLogger.warn(_logTag, 'Error stopping remote app', error: e);
      }
    }

    await _messageSub?.cancel();
    _messageSub = null;
    final transport = _transport;
    _transport = null;
    if (transport != null) await transport.close();

    _appSessionId = null;
    _transportId = null;
    _mediaSessionId = null;
    _appConnected = false;
    _hasLaunchedOrJoined = false;
    _retiredMediaSessionIds.clear();
  }

  /// Releases stream controllers after the client is no longer used.
  Future<void> dispose() async {
    await disconnect(stopApp: false);
    if (!_statusController.isClosed) await _statusController.close();
    if (!_externalStopController.isClosed) {
      await _externalStopController.close();
    }
    if (!_errorController.isClosed) await _errorController.close();
  }

  Future<void> _sendMediaCommand(
    String type, [
    Map<String, dynamic> extra = const {},
  ]) async {
    final target = _transportId;
    final sessionId = _mediaSessionId;
    if (target == null || sessionId == null) return;
    await _sendJson(target, nsMedia, {
      'type': type,
      'mediaSessionId': sessionId,
      'requestId': _requestId++,
      ...extra,
    });
  }

  Future<void> _sendJson(
    String destinationId,
    String namespace,
    Map<String, dynamic> payload,
  ) async {
    final transport = _transport;
    if (transport == null || transport.isClosed) return;
    try {
      await transport.send(
        CastMessage(
          sourceId: senderId,
          destinationId: destinationId,
          namespace: namespace,
          payloadUtf8: jsonEncode(payload),
        ),
      );
    } catch (e) {
      AppLogger.warn(_logTag, 'Cast send failed; closing transport', error: e);
      await transport.close();
    }
  }

  void _handleMessage(CastMessage message) {
    final json = message.jsonPayload;
    if (json == null) return;
    final type = json['type'] as String?;

    if (message.namespace == nsHeartbeat && type == 'PING') {
      unawaited(_sendJson(receiverId, nsHeartbeat, {'type': 'PONG'}));
      return;
    }
    if (message.namespace == nsReceiver) {
      _handleReceiverMessage(type, json);
    } else if (message.namespace == nsMedia) {
      _handleMediaMessage(type, json);
    } else if (message.namespace == nsCustom && type == 'PLAYER_ERROR') {
      final err =
          json['detailedErrorCode']?.toString() ??
          json['reason']?.toString() ??
          'Receiver playback error';
      if (!_errorController.isClosed) _errorController.add(err);
    }
  }

  void _handleReceiverMessage(String? type, Map<String, dynamic> json) {
    if (type == 'LAUNCH_ERROR') {
      final reason = json['reason']?.toString() ?? 'LAUNCH_ERROR';
      final error = StreamingFailure('Cast launch failed: $reason');
      final completer = _launchCompleter;
      if (completer != null && !completer.isCompleted) {
        completer.completeError(error);
      }
      if (!_errorController.isClosed) _errorController.add(error.message);
      return;
    }
    if (type != 'RECEIVER_STATUS') return;
    final status = json['status'];
    if (status is! Map) return;

    final vol = CastProtocolMessages.parseVolume(status, _status);
    if (vol.changed) {
      _status = _status.copyWith(volumeLevel: vol.level, isMuted: vol.muted);
    }

    final app = CastProtocolMessages.findApplication(status, appId);
    if (app != null) {
      if (app.sessionId != null && app.sessionId!.isNotEmpty) {
        _appSessionId = app.sessionId;
      }
      if (app.transportId != null && app.transportId!.isNotEmpty) {
        if (_transportId != app.transportId) _appConnected = false;
        _transportId = app.transportId;
      }
      final completer = _launchCompleter;
      if (completer != null && !completer.isCompleted && _transportId != null) {
        completer.complete();
      }
    } else if (_hasLaunchedOrJoined && !_isDisconnecting) {
      _hasLaunchedOrJoined = false;
      _appSessionId = null;
      _transportId = null;
      _mediaSessionId = null;
      _appConnected = false;
      _positionTickTimer?.cancel();
      if (!_externalStopController.isClosed) _externalStopController.add(null);
    }

    final initial = _initialStatusCompleter;
    if (initial != null && !initial.isCompleted) initial.complete();
    if (vol.changed) _emitStatus();
  }

  void _handleMediaMessage(String? type, Map<String, dynamic> json) {
    if (type == 'LOAD_FAILED' || type == 'INVALID_REQUEST') {
      final reason =
          json['detailedErrorCode']?.toString() ??
          json['reason']?.toString() ??
          type!;
      if (!_errorController.isClosed) _errorController.add(reason);
      return;
    }
    if (type != 'MEDIA_STATUS') return;
    final updated = CastProtocolMessages.parseMediaStatus(
      json,
      _status,
      _retiredMediaSessionIds,
    );
    if (updated == null) return;
    _mediaSessionId = updated.mediaSessionId;
    _status = updated;
    _lastStatusAt = DateTime.now();
    _syncPositionTicker();
    _emitStatus();
  }

  void _syncPositionTicker() {
    if (_status.isPlaying && !_status.isLive && !_isDisconnecting) {
      _positionTickTimer ??= Timer.periodic(const Duration(seconds: 1), (_) {
        if (!_status.isPlaying || _status.isLive || _isDisconnecting) {
          _positionTickTimer?.cancel();
          _positionTickTimer = null;
          return;
        }
        final now = DateTime.now();
        final elapsed = now.difference(_lastStatusAt ?? now);
        if (elapsed <= Duration.zero) return;
        _lastStatusAt = now;
        var next = _status.currentTime + elapsed;
        if (_status.duration > Duration.zero && next > _status.duration) {
          next = _status.duration;
        }
        _status = _status.copyWith(currentTime: next);
        _emitStatus();
      });
    } else {
      _positionTickTimer?.cancel();
      _positionTickTimer = null;
    }
  }

  void _stopTimers() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _statusPollTimer?.cancel();
    _statusPollTimer = null;
    _positionTickTimer?.cancel();
    _positionTickTimer = null;
  }

  void _handleTransportClosed() {
    if (_isDisconnecting || _isReconnecting) return;
    _stopTimers();
    _messageSub = null;
    _transport = null;
    _appConnected = false;

    final completer = _launchCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.completeError(const NetworkFailure('Cast connection closed'));
    }
    final initial = _initialStatusCompleter;
    if (initial != null && !initial.isCompleted) initial.complete();

    if (_hasLaunchedOrJoined) {
      unawaited(_attemptReconnect());
    }
  }

  Future<bool> _attemptReconnect() async {
    final inFlight = _reconnectCompleter;
    if (inFlight != null) return inFlight.future;

    final completer = Completer<bool>();
    _reconnectCompleter = completer;
    _isReconnecting = true;
    _needsReconnectOnResume = false;
    var reconnected = false;

    try {
      final delays = _isInBackground ? const [Duration.zero] : reconnectDelays;
      for (final delay in delays) {
        if (_isDisconnecting || !_hasLaunchedOrJoined) break;
        if (delay > Duration.zero) {
          await Future<void>.delayed(delay);
        }
        if (_isDisconnecting || !_hasLaunchedOrJoined) break;

        CastTransport? attempt;
        try {
          _appConnected = false;
          _appSessionId = null;
          _transportId = null;

          attempt = await _transportFactory(device);
          if (_isDisconnecting || !_hasLaunchedOrJoined) {
            await attempt.close();
            break;
          }
          await _attachTransportAndQueryStatus(attempt);

          if (_isDisconnecting) break;
          if (!_hasLaunchedOrJoined) {
            // TV explicitly reported the receiver app is no longer running.
            await _closeCurrentTransport();
            return false;
          }
          if (_transportId != null && _appSessionId != null && isConnected) {
            await _connectToApp();
            await requestMediaStatus();
            reconnected = true;
            AppLogger.info(_logTag, 'Reconnected and rejoined Cast session');
            return true;
          }

          await _closeCurrentTransport();
        } catch (e) {
          AppLogger.debug(_logTag, 'Cast reconnect attempt failed: $e');
          await _closeCurrentTransport(fallback: attempt);
        }
      }

      if (!_isDisconnecting && _hasLaunchedOrJoined) {
        if (_isInBackground) {
          _needsReconnectOnResume = true;
        } else {
          _hasLaunchedOrJoined = false;
          if (!_externalStopController.isClosed) {
            _externalStopController.add(null);
          }
        }
      }
      return reconnected;
    } finally {
      _isReconnecting = false;
      if (!completer.isCompleted) completer.complete(reconnected);
      if (identical(_reconnectCompleter, completer)) {
        _reconnectCompleter = null;
      }
    }
  }

  Future<void> _closeCurrentTransport({CastTransport? fallback}) async {
    _stopTimers();
    final sub = _messageSub;
    _messageSub = null;
    await sub?.cancel();
    final transport = _transport ?? fallback;
    _transport = null;
    if (transport != null && !transport.isClosed) {
      await transport.close();
    }
  }

  void _emitStatus() {
    if (!_statusController.isClosed) _statusController.add(_status);
  }
}
