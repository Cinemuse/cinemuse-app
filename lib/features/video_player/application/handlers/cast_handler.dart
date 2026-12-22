import 'dart:async';

import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/core/network/network_providers.dart';
import 'package:cinemuse_app/core/utils/app_logger.dart';
import 'package:cinemuse_app/core/utils/local_file_reader.dart';
import 'package:cinemuse_app/core/utils/mime_resolver.dart';
import 'package:cinemuse_app/features/settings/domain/subtitle_style.dart';
import 'package:cinemuse_app/features/streaming/models/resolved_stream.dart';
import 'package:cinemuse_app/features/streaming/subtitles/external_subtitle.dart';
import 'package:cinemuse_app/features/streaming/subtitles/subtitle_service.dart';
import 'package:cinemuse_app/features/video_player/data/cast/cast_local_server.dart';
import 'package:cinemuse_app/features/video_player/data/cast/cast_v2_client.dart';
import 'package:cinemuse_app/features/video_player/domain/cast_models.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart';

/// Coordinates casting a resolved stream to a Chromecast / Android TV receiver,
/// including local HTTP serving for converted subtitles or fallback manifests,
/// mid-playback track/volume control, and seamless source/channel switching.
class CastHandler {
  static const String _logTag = 'CastHandler';
  static const int externalSubtitleTrackId = 99;

  final Ref _ref;
  final CastV2Client Function(CastDeviceInfo device) _clientFactory;
  final CastLocalServer Function() _serverFactory;

  CastV2Client? _client;
  CastLocalServer? _localServer;
  CastDeviceInfo? _device;
  CastLoadRequest? _lastRequest;
  CastPlayback? _playback;
  String? _pendingSubtitleLanguage;

  StreamSubscription<CastMediaStatus>? _statusSub;
  StreamSubscription<void>? _externalStopSub;
  StreamSubscription<String>? _errorSub;

  void Function(CastPlayback playback)? onStateChanged;
  void Function()? onExternalStop;
  void Function(String error)? onError;

  CastHandler(
    this._ref, {
    CastV2Client Function(CastDeviceInfo device)? clientFactory,
    CastLocalServer Function()? serverFactory,
  }) : _clientFactory = clientFactory ?? CastV2Client.new,
       _serverFactory = serverFactory ?? CastLocalServer.new;

  bool get isCasting => _device != null && _client != null;
  CastPlayback? get playback => _playback;
  CastDeviceInfo? get device => _device;
  CastLoadRequest? get lastRequest => _lastRequest;
  Duration get currentPosition => _playback?.position ?? Duration.zero;
  Duration get duration => _playback?.duration ?? Duration.zero;

  /// Connects to [device], launches the custom receiver app, and starts
  /// casting [stream].
  Future<void> startCasting(
    CastDeviceInfo device,
    ResolvedStream stream,
    String title,
    Duration startPosition, {
    required bool isLive,
    String? posterUrl,
    String? channelLogoUrl,
    String? subtitle,
    int? season,
    int? episode,
    String? seriesTitle,
    String? detectedMimeType,
    String? preferredAudioLanguage,
    SubtitleTrack? activeSubtitleTrack,
    SubtitleStyle? subtitleStyle,
  }) async {
    await stopCasting(
      stopReceiverApp: _device != null && _device!.id != device.id,
    );

    _device = device;
    _playback = CastPlayback(device: device, isConnecting: true);
    onStateChanged?.call(_playback!);

    final client = _clientFactory(device);
    _client = client;

    _statusSub = client.statusStream.listen(_handleStatusUpdate);
    _externalStopSub = client.onExternalStop.listen((_) {
      AppLogger.info(_logTag, 'Cast session ended externally');
      onExternalStop?.call();
    });
    _errorSub = client.onPlayerError.listen((err) {
      AppLogger.warn(_logTag, 'Cast receiver error: $err');
      onError?.call(err);
    });

    try {
      await client.connect();
      await client.launchApp();
      await loadStream(
        stream,
        title,
        startPosition,
        isLive: isLive,
        posterUrl: posterUrl,
        channelLogoUrl: channelLogoUrl,
        subtitle: subtitle,
        season: season,
        episode: episode,
        seriesTitle: seriesTitle,
        detectedMimeType: detectedMimeType,
        preferredAudioLanguage: preferredAudioLanguage,
        activeSubtitleTrack: activeSubtitleTrack,
        subtitleStyle: subtitleStyle,
      );
    } catch (e) {
      AppLogger.warn(_logTag, 'Failed to start casting', error: e);
      await stopCasting(stopReceiverApp: false);
      rethrow;
    }
  }

  /// Loads a new stream (or reloads with a new external subtitle) on the
  /// already-active Cast session without relaunching the receiver app.
  Future<void> loadStream(
    ResolvedStream stream,
    String title,
    Duration startPosition, {
    required bool isLive,
    String? posterUrl,
    String? channelLogoUrl,
    String? subtitle,
    int? season,
    int? episode,
    String? seriesTitle,
    String? detectedMimeType,
    String? preferredAudioLanguage,
    SubtitleTrack? activeSubtitleTrack,
    SubtitleStyle? subtitleStyle,
  }) async {
    final client = _client;
    final device = _device;
    if (client == null || device == null) {
      throw const StreamingFailure('No active Cast session');
    }

    _localServer?.clearEntries();
    _pendingSubtitleLanguage = null;

    final rawContent = (stream.castUrl != null && stream.castUrl!.isNotEmpty)
        ? stream.castUrl!
        : stream.url;
    final contentId = await _resolveContentUrl(rawContent, device.host);
    final contentType = _resolveContentType(
      rawContent,
      stream.mimeType,
      detectedMimeType,
    );

    final tracks = <CastTrack>[];
    final activeTrackIds = <int>[];
    Map<String, dynamic>? textTrackStyle;

    if (activeSubtitleTrack != null &&
        activeSubtitleTrack.id != 'no' &&
        activeSubtitleTrack.id != 'auto') {
      if (activeSubtitleTrack.uri &&
          activeSubtitleTrack.id.startsWith('http')) {
        try {
          final subTrack = await _prepareExternalSubtitleUrl(
            url: activeSubtitleTrack.id,
            targetHost: device.host,
            title: activeSubtitleTrack.title ?? 'Subtitles',
            language: activeSubtitleTrack.language ?? 'und',
          );
          if (subTrack != null) {
            tracks.add(subTrack);
            activeTrackIds.add(subTrack.trackId);
            if (subtitleStyle != null) {
              textTrackStyle = buildTextTrackStyle(subtitleStyle);
            }
          }
        } catch (e) {
          AppLogger.warn(_logTag, 'Could not attach active subtitle', error: e);
        }
      } else {
        final lang = activeSubtitleTrack.language?.trim();
        if (lang != null && lang.isNotEmpty) {
          _pendingSubtitleLanguage = lang.toLowerCase();
        }
      }
    }

    final imageUrl = isLive ? channelLogoUrl : posterUrl;
    final request = CastLoadRequest(
      contentId: contentId,
      contentType: contentType,
      streamType: isLive ? 'LIVE' : 'BUFFERED',
      currentTime: isLive ? null : startPosition,
      title: title,
      subtitle: subtitle,
      seriesTitle: seriesTitle,
      season: season,
      episode: episode,
      imageUrl: (imageUrl != null && imageUrl.isNotEmpty) ? imageUrl : null,
      tracks: tracks,
      activeTrackIds: activeTrackIds,
      textTrackStyle: textTrackStyle,
      preferredAudioLanguage: preferredAudioLanguage,
    );
    _lastRequest = request;

    _playback = (_playback ?? CastPlayback(device: device)).copyWith(
      isConnecting: false,
      isBuffering: true,
      position: isLive ? Duration.zero : startPosition,
      duration: isLive ? Duration.zero : _playback?.duration ?? Duration.zero,
      tracks: tracks,
      activeTrackIds: activeTrackIds,
    );
    onStateChanged?.call(_playback!);

    await client.load(request);
  }

  Future<void> play() async => _client?.play();
  Future<void> pause() async => _client?.pause();
  Future<void> seek(Duration position) async => _client?.seek(position);
  Future<void> setVolume(double level) async => _client?.setVolume(level);
  Future<void> setMuted(bool muted) async => _client?.setMuted(muted);
  void setAppInBackground(bool inBackground) =>
      _client?.setAppInBackground(inBackground);
  Future<bool> reconnectIfNeeded() async =>
      await _client?.reconnectIfNeeded() ?? false;

  /// Switches the active audio track via the custom receiver namespace while
  /// preserving any active subtitle track.
  Future<void> selectAudioTrack(CastTrack track) async {
    final client = _client;
    if (client == null) return;
    await client.selectAudioTrack(
      trackId: track.trackId,
      language: track.language,
    );
  }

  /// Activates [track] or disables subtitles when [track] is `null`, while
  /// keeping the currently active audio track selected.
  Future<void> selectSubtitleTrack(CastTrack? track) async {
    final client = _client;
    final current = _playback;
    if (client == null || current == null) return;
    final activeAudioId = current.activeAudioTrackId;
    final nextIds = <int>[?activeAudioId, if (track != null) track.trackId];
    await client.setActiveTrackIds(nextIds);
  }

  /// Downloads an external subtitle (e.g. OpenSubtitles), converts SRT to VTT
  /// via [CastLocalServer], and reloads the current stream at its current
  /// position with the subtitle attached.
  Future<void> applyExternalSubtitle(
    ExternalSubtitle subtitle,
    SubtitleStyle style,
  ) async {
    final client = _client;
    final device = _device;
    final last = _lastRequest;
    if (client == null || device == null || last == null) return;

    final downloadUrl = await _ref
        .read(subtitleServiceProvider)
        .getDownloadUrl(subtitle);
    if (downloadUrl == null || downloadUrl.isEmpty) {
      throw const NotFoundFailure('Subtitle has no download link');
    }

    final subTrack = await _prepareExternalSubtitleUrl(
      url: downloadUrl,
      targetHost: device.host,
      title: subtitle.title,
      language: subtitle.language,
    );
    if (subTrack == null) {
      throw const StreamingFailure('Subtitle download returned empty content');
    }

    final updated = last.copyWith(
      currentTime: last.isLive
          ? null
          : (_playback?.position ?? last.currentTime),
      tracks: [subTrack],
      activeTrackIds: [subTrack.trackId],
      textTrackStyle: buildTextTrackStyle(style),
    );
    _lastRequest = updated;
    await client.load(updated);
  }

  /// Stops casting (optionally stopping the receiver app on the TV), closes
  /// the socket and local HTTP server, and returns the last known remote
  /// playback position.
  Future<Duration> stopCasting({bool stopReceiverApp = true}) async {
    final lastPosition = _playback?.position ?? Duration.zero;

    await _statusSub?.cancel();
    _statusSub = null;
    await _externalStopSub?.cancel();
    _externalStopSub = null;
    await _errorSub?.cancel();
    _errorSub = null;

    final client = _client;
    _client = null;
    if (client != null) {
      await client.disconnect(stopApp: stopReceiverApp);
      await client.dispose();
    }

    final server = _localServer;
    _localServer = null;
    if (server != null) {
      await server.stop();
    }

    _device = null;
    _lastRequest = null;
    _playback = null;
    _pendingSubtitleLanguage = null;
    return lastPosition;
  }

  /// Leaving the player stops the TV too and cleans up resources.
  void dispose() {
    onStateChanged = null;
    onExternalStop = null;
    onError = null;
    unawaited(stopCasting(stopReceiverApp: true));
  }

  void _handleStatusUpdate(CastMediaStatus status) {
    final device = _device;
    if (device == null) return;

    final mergedTracks = status.tracks.isNotEmpty
        ? status.tracks
        : (_playback?.tracks ?? const <CastTrack>[]);
    final mergedActiveIds =
        status.activeTrackIds.isNotEmpty ||
            status.playerState == 'PLAYING' ||
            status.playerState == 'PAUSED'
        ? status.activeTrackIds
        : (_playback?.activeTrackIds ?? const <int>[]);

    _playback = CastPlayback(
      device: device,
      isConnecting: false,
      isPlaying: status.isPlaying,
      isBuffering: status.isBuffering,
      position: status.currentTime,
      duration: status.duration,
      volumeLevel: status.volumeLevel,
      isMuted: status.isMuted,
      tracks: mergedTracks,
      activeTrackIds: mergedActiveIds,
    );
    onStateChanged?.call(_playback!);

    // Auto-select matching embedded HLS subtitle track once the receiver
    // reports its tracks for the first time.
    final pendingLang = _pendingSubtitleLanguage;
    if (pendingLang != null && mergedTracks.isNotEmpty) {
      _pendingSubtitleLanguage = null;
      final match = mergedTracks.where((t) {
        if (t.type != 'TEXT') return false;
        final lang = (t.language ?? '').toLowerCase();
        return lang == pendingLang ||
            lang.startsWith('$pendingLang-') ||
            pendingLang.startsWith('$lang-');
      }).firstOrNull;
      if (match != null) {
        unawaited(selectSubtitleTrack(match));
      }
    }
  }

  Future<CastLocalServer> _ensureLocalServer(String targetHost) async {
    var server = _localServer;
    if (server == null) {
      server = _serverFactory();
      _localServer = server;
    }
    if (!server.isRunning) {
      await server.start(targetHost: targetHost);
    }
    return server;
  }

  Future<String> _resolveContentUrl(String rawUrl, String targetHost) async {
    if (rawUrl.startsWith('http://') || rawUrl.startsWith('https://')) {
      return rawUrl;
    }
    final filePath = rawUrl.startsWith('file://')
        ? Uri.parse(rawUrl).toFilePath()
        : rawUrl;
    if (!localFileExists(filePath)) {
      return rawUrl;
    }
    final server = await _ensureLocalServer(targetHost);
    return server.registerLocalManifestPath(filePath);
  }

  Future<CastTrack?> _prepareExternalSubtitleUrl({
    required String url,
    required String targetHost,
    required String title,
    required String language,
  }) async {
    final dio = _ref.read(dioProvider);
    final response = await dio.get<String>(
      url,
      options: Options(responseType: ResponseType.plain),
    );
    final body = response.data;
    if (body == null || body.trim().isEmpty) return null;

    final server = await _ensureLocalServer(targetHost);
    final isVtt =
        url.toLowerCase().contains('.vtt') ||
        body.trimLeft().startsWith('WEBVTT');
    final hostedUrl = server.registerSubtitle(body, isVtt: isVtt);
    return CastTrack(
      trackId: externalSubtitleTrackId,
      type: 'TEXT',
      subtype: 'SUBTITLES',
      trackContentId: hostedUrl,
      trackContentType: 'text/vtt',
      name: title,
      language: language,
      isExternal: true,
    );
  }

  static String _resolveContentType(
    String url,
    String? streamMimeType,
    String? detectedMimeType,
  ) {
    final lower = url.toLowerCase().split('?').first;
    if (lower.endsWith('.m3u8')) return 'application/x-mpegURL';
    if (lower.endsWith('.mp4')) return 'video/mp4';
    return detectedMimeType ?? MimeResolver.resolve(url, streamMimeType);
  }

  /// Maps the user's [SubtitleStyle] to Google Cast's `TextTrackStyle` JSON.
  static Map<String, dynamic> buildTextTrackStyle(SubtitleStyle style) {
    String argbHex(int value) {
      final a = ((value >> 24) & 0xFF).toRadixString(16).padLeft(2, '0');
      final r = ((value >> 16) & 0xFF).toRadixString(16).padLeft(2, '0');
      final g = ((value >> 8) & 0xFF).toRadixString(16).padLeft(2, '0');
      final b = (value & 0xFF).toRadixString(16).padLeft(2, '0');
      return '#$r$g$b$a'.toUpperCase();
    }

    final fg = argbHex(style.color.toARGB32());
    final bg = argbHex(style.backgroundColor.toARGB32());
    final fontScale = (style.fontSize / 24.0).clamp(0.5, 2.5);
    return {
      'foregroundColor': fg,
      'backgroundColor': bg,
      'fontScale': fontScale,
      'edgeType': style.backgroundColor.a == 0 ? 'DROP_SHADOW' : 'NONE',
      'edgeColor': '#000000FF',
    };
  }
}
