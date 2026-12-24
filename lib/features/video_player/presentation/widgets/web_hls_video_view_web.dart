import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:ui_web' as ui_web;

import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/core/utils/app_logger.dart';
import 'package:cinemuse_app/features/video_player/application/language_mapper.dart';
import 'package:cinemuse_app/features/video_player/domain/web_hls_models.dart';
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

/// Full-bleed HTML5 `<video>` HLS player for Flutter Web.
///
/// Uses native HLS when available (Safari on macOS and iPhone/iPad) and falls
/// back to the bundled `hls.js` engine (Chrome, Firefox, Edge). Pointer events
/// are disabled on the DOM video so Flutter's shared player controls handle
/// every click, tap, hover, and shortcut.
class WebHlsVideoView extends StatefulWidget {
  /// Null keeps the player with nothing to play: iPhones allow sound only on
  /// a video element the user already started, so it outlives a channel.
  final Uri? manifestUrl;

  /// Live TV: the browser picks the quality, and any broken connection is
  /// reported at once, so the channel's next source is tried.
  final bool isLive;

  /// A new number opens [manifestUrl] again, even when it is the same.
  final int attempt;
  final int startPositionSeconds;
  final String preferredAudioLang;
  final bool showSubtitles;
  final String preferredSubtitleLang;
  final ValueChanged<WebHlsController>? onControllerReady;
  final ValueChanged<WebPlaybackSnapshot>? onSnapshotChanged;
  final ValueChanged<WebPlaybackEvent>? onPlaybackEvent;
  final VoidCallback? onPageHide;
  final ValueChanged<AppFailure>? onError;

  const WebHlsVideoView({
    super.key,
    required this.manifestUrl,
    this.isLive = false,
    this.attempt = 0,
    this.startPositionSeconds = 0,
    this.preferredAudioLang = '',
    this.showSubtitles = true,
    this.preferredSubtitleLang = '',
    this.onControllerReady,
    this.onSnapshotChanged,
    this.onPlaybackEvent,
    this.onPageHide,
    this.onError,
  });

  @override
  State<WebHlsVideoView> createState() => _WebHlsVideoViewState();
}

class _WebHlsVideoViewState extends State<WebHlsVideoView>
    implements WebHlsController {
  static const _logTag = 'WebHlsVideoView';
  static int _nextViewId = 0;

  late final String _viewType;
  late final web.HTMLDivElement _container;
  late final web.HTMLVideoElement _video;
  late final List<(web.EventTarget, String, JSFunction)> _domListeners;
  final List<(JSObject, String, JSFunction)> _trackListListeners = [];

  JSObject? _hls;
  bool _usingNativeHls = false;
  bool _webkitFullscreen = false;
  bool _isBuffering = true;
  bool _appliedStartPosition = false;
  bool _appliedInitialAudio = false;
  bool _appliedInitialSubtitle = false;
  bool _recoveredNetworkError = false;
  bool _recoveredMediaError = false;
  bool _errorReported = false;
  bool _disposed = false;

  List<WebMediaTrack> _audioTracks = const [];
  int _activeAudioIndex = -1;
  List<WebMediaTrack> _subtitleTracks = const [];
  List<int> _nativeTextTrackIndices = const [];
  int _activeSubtitleIndex = -1;
  WebPlaybackSnapshot? _lastSnapshot;

  @override
  void initState() {
    super.initState();
    _viewType = 'cinemuse-web-hls-${_nextViewId++}';
    _video = web.HTMLVideoElement()
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'contain'
      ..style.display = 'block'
      ..style.pointerEvents = 'none'
      ..controls = false
      ..playsInline = true
      ..preload = 'auto';
    _video.setAttribute('webkit-playsinline', 'true');

    _container = web.HTMLDivElement()
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.backgroundColor = '#000'
      ..style.pointerEvents = 'none'
      ..append(_video);

    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId) => _container,
    );

    _domListeners = [
      (_video, 'play', _onPlay.toJS),
      (_video, 'pause', _onPause.toJS),
      (_video, 'playing', _onPlaying.toJS),
      (_video, 'waiting', _onBuffering.toJS),
      (_video, 'stalled', _onBuffering.toJS),
      (_video, 'canplay', _onCanPlay.toJS),
      (_video, 'seeked', _onSeeked.toJS),
      (_video, 'ended', _onEnded.toJS),
      (_video, 'timeupdate', _onTimeUpdate.toJS),
      (_video, 'loadedmetadata', _onLoadedMetadata.toJS),
      (_video, 'durationchange', _onStateOnlyEvent.toJS),
      (_video, 'progress', _onStateOnlyEvent.toJS),
      (_video, 'volumechange', _onStateOnlyEvent.toJS),
      (_video, 'error', _onVideoError.toJS),
      (_video, 'webkitbeginfullscreen', _onWebkitBeginFullscreen.toJS),
      (_video, 'webkitendfullscreen', _onWebkitEndFullscreen.toJS),
      (web.document, 'fullscreenchange', _onStateOnlyEvent.toJS),
      (web.window, 'pagehide', _onPageHide.toJS),
      (web.document, 'visibilitychange', _onVisibilityChange.toJS),
    ];

    for (final (target, type, listener) in _domListeners) {
      target.addEventListener(type, listener);
    }

    widget.onControllerReady?.call(this);
    _attachSource();
  }

  @override
  void didUpdateWidget(covariant WebHlsVideoView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.manifestUrl != widget.manifestUrl ||
        oldWidget.attempt != widget.attempt) {
      _detachSource();
      _attachSource();
    }
  }

  void _attachSource() {
    _isBuffering = true;
    _appliedStartPosition = false;
    _appliedInitialAudio = false;
    _appliedInitialSubtitle = false;
    _recoveredNetworkError = false;
    _recoveredMediaError = false;
    _errorReported = false;
    _audioTracks = const [];
    _activeAudioIndex = -1;
    _subtitleTracks = const [];
    _nativeTextTrackIndices = const [];
    _activeSubtitleIndex = -1;

    final manifestUrl = widget.manifestUrl;
    if (manifestUrl == null) {
      _emitSnapshot();
      return;
    }
    final manifest = manifestUrl.toString();
    final hlsCtor = globalContext.getProperty<JSAny?>('Hls'.toJS);
    final hlsSupported =
        hlsCtor != null &&
        hlsCtor.typeofEquals('function') &&
        ((hlsCtor as JSFunction) as JSObject)
            .callMethod<JSBoolean>('isSupported'.toJS)
            .toDart;

    if (!hlsSupported) {
      if (_video.canPlayType('application/vnd.apple.mpegurl').isNotEmpty) {
        _usingNativeHls = true;
        _video.src = manifest;
        _bindNativeTrackListeners();
        _emitSnapshot();
        _tryPlay();
        return;
      }
      _reportError(
        const StreamingFailure('HLS playback is not supported in this browser'),
      );
      return;
    }

    _usingNativeHls = false;
    final ctorObj = hlsCtor;

    final config = JSObject()
      ..setProperty(
        'startPosition'.toJS,
        (widget.startPositionSeconds > 0 ? widget.startPositionSeconds : -1)
            .toJS,
      )
      ..setProperty('enableWorker'.toJS, true.toJS);

    final hls = ctorObj.callAsConstructor<JSObject>(config);
    _hls = hls;

    final events = (ctorObj as JSObject).getProperty<JSObject>('Events'.toJS);
    final errorTypes = (ctorObj as JSObject).getProperty<JSObject>(
      'ErrorTypes'.toJS,
    );

    void onHlsEvent(String eventName, JSFunction handler) {
      final eventKey = events.getProperty<JSString>(eventName.toJS);
      hls.callMethod<JSAny?>('on'.toJS, eventKey, handler);
    }

    onHlsEvent(
      'MANIFEST_PARSED',
      ((JSAny? _, JSAny? _) {
        if (_disposed) return;
        if (!widget.isLive) _playBestQuality(hls);
        _syncHlsTracks();
        _tryPlay();
      }).toJS,
    );
    onHlsEvent(
      'AUDIO_TRACKS_UPDATED',
      ((JSAny? _, JSAny? _) {
        if (_disposed) return;
        _syncHlsTracks();
      }).toJS,
    );
    onHlsEvent(
      'AUDIO_TRACK_SWITCHED',
      ((JSAny? _, JSAny? _) {
        if (_disposed) return;
        _syncHlsTracks();
      }).toJS,
    );
    onHlsEvent(
      'SUBTITLE_TRACKS_UPDATED',
      ((JSAny? _, JSAny? _) {
        if (_disposed) return;
        _syncHlsTracks();
      }).toJS,
    );
    onHlsEvent(
      'SUBTITLE_TRACK_SWITCH',
      ((JSAny? _, JSAny? _) {
        if (_disposed) return;
        _syncHlsTracks();
      }).toJS,
    );
    onHlsEvent(
      'ERROR',
      ((JSAny? _, JSAny? rawData) {
        if (_disposed || rawData == null || !rawData.isA<JSObject>()) return;
        _handleHlsError(rawData as JSObject, errorTypes);
      }).toJS,
    );

    hls.callMethod<JSAny?>('loadSource'.toJS, manifest.toJS);
    hls.callMethod<JSAny?>('attachMedia'.toJS, _video);
    hls.setProperty('subtitleDisplay'.toJS, true.toJS);
    _emitSnapshot();
  }

  void _detachSource() {
    _unbindNativeTrackListeners();
    final hls = _hls;
    _hls = null;
    if (hls != null) {
      try {
        hls.callMethod<JSAny?>('destroy'.toJS);
      } catch (e) {
        AppLogger.warn(_logTag, 'Error destroying hls.js instance', error: e);
      }
    }
    _video.pause();
    _video.removeAttribute('src');
    _video.load();
  }

  /// Stays on the best quality. The automatic choice measures the download
  /// speed, but the stream's host sends each quality at a fixed speed: once
  /// on a lower one, the speed always looks too slow to go back up.
  void _playBestQuality(JSObject hls) {
    final levels = hls.getProperty<JSArray<JSObject>>('levels'.toJS).toDart;
    if (levels.isEmpty) return;
    // hls.js sorts them from the lowest to the best.
    final best = (levels.length - 1).toJS;
    hls
      ..setProperty('startLevel'.toJS, best)
      ..setProperty('loadLevel'.toJS, best);
  }

  void _tryPlay() {
    try {
      _video.play().toDart.catchError((Object error) {
        // The browser wants a tap first: it is paused, not loading.
        if (!_disposed && '$error'.contains('NotAllowedError')) {
          _isBuffering = false;
          _emitSnapshot();
        }
        return null;
      });
    } catch (_) {
      // Autoplay can be refused until a user gesture; controls stay visible.
    }
  }

  void _bindNativeTrackListeners() {
    _unbindNativeTrackListeners();
    final handler = ((web.Event _) {
      if (_disposed) return;
      _syncNativeTracks();
    }).toJS;

    void attach(String property, List<String> eventTypes) {
      final list = _video.getProperty<JSAny?>(property.toJS);
      if (list == null || !list.isA<JSObject>()) return;
      final obj = list as JSObject;
      for (final type in eventTypes) {
        obj.callMethod<JSAny?>('addEventListener'.toJS, type.toJS, handler);
        _trackListListeners.add((obj, type, handler));
      }
    }

    attach('audioTracks', const ['addtrack', 'removetrack', 'change']);
    attach('textTracks', const ['addtrack', 'removetrack', 'change']);
  }

  void _unbindNativeTrackListeners() {
    for (final (target, type, listener) in _trackListListeners) {
      try {
        target.callMethod<JSAny?>(
          'removeEventListener'.toJS,
          type.toJS,
          listener,
        );
      } catch (_) {
        // Track list may already be detached during teardown.
      }
    }
    _trackListListeners.clear();
  }

  void _handleHlsError(JSObject data, JSObject errorTypes) {
    final fatal = _readBool(data, 'fatal');
    if (!fatal) return;

    final type = _readString(data, 'type');
    final details = _readString(data, 'details');
    final networkError = _readString(errorTypes, 'NETWORK_ERROR');
    final mediaError = _readString(errorTypes, 'MEDIA_ERROR');
    final hls = _hls;

    AppLogger.warn(_logTag, 'Fatal HLS error: type=$type details=$details');

    // Without the stream's list hls.js has nothing to start again: retrying
    // would wait forever.
    if (details.startsWith('manifest') ||
        (widget.isLive && type == networkError)) {
      _reportError(StreamingFailure('HLS playback error ($type: $details)'));
      return;
    }
    if (hls != null && type == networkError && !_recoveredNetworkError) {
      _recoveredNetworkError = true;
      AppLogger.warn(_logTag, 'Fatal HLS network error, retrying load');
      hls.callMethod<JSAny?>('startLoad'.toJS);
      return;
    }
    if (hls != null && type == mediaError && !_recoveredMediaError) {
      _recoveredMediaError = true;
      AppLogger.warn(_logTag, 'Fatal HLS media error, attempting recovery');
      hls.callMethod<JSAny?>('recoverMediaError'.toJS);
      return;
    }

    _reportError(StreamingFailure('HLS playback error ($type: $details)'));
  }

  void _syncHlsTracks() {
    final hls = _hls;
    if (hls == null) return;

    final rawAudio = _readArray(hls, 'audioTracks');
    final audioTracks = <WebMediaTrack>[];
    for (var i = 0; i < rawAudio.length; i++) {
      final item = rawAudio[i];
      audioTracks.add(
        WebMediaTrack(
          index: i,
          id: '$i',
          title: _readNullableString(item, 'name'),
          language: _readNullableString(item, 'lang'),
          isDefault: _readBool(item, 'default'),
        ),
      );
    }

    var activeAudio = _readInt(hls, 'audioTrack', fallback: -1);
    if (!_appliedInitialAudio && audioTracks.isNotEmpty) {
      _appliedInitialAudio = true;
      final preferred = pickInitialWebAudioTrack(
        audioTracks,
        widget.preferredAudioLang,
      );
      if (preferred != null && preferred != activeAudio) {
        hls.setProperty('audioTrack'.toJS, preferred.toJS);
        activeAudio = preferred;
      }
    }

    final rawSubs = _readArray(hls, 'subtitleTracks');
    final subtitleTracks = <WebMediaTrack>[];
    for (var i = 0; i < rawSubs.length; i++) {
      final item = rawSubs[i];
      final title = _readNullableString(item, 'name');
      final language = _readNullableString(item, 'lang');
      final forced = _readBool(item, 'forced');
      subtitleTracks.add(
        WebMediaTrack(
          index: i,
          id: '$i',
          title: title,
          language: language,
          kind: LanguageMapper.detectSubtitleKind(
            title: title,
            language: language,
            forced: forced,
          ),
          isDefault: _readBool(item, 'default'),
        ),
      );
    }

    var activeSub = _readInt(hls, 'subtitleTrack', fallback: -1);
    if (!_appliedInitialSubtitle && subtitleTracks.isNotEmpty) {
      _appliedInitialSubtitle = true;
      final activeAudioLang = _activeAudioLanguage(audioTracks, activeAudio);
      final targetSub = pickInitialWebSubtitleTrack(
        subtitleTracks: subtitleTracks,
        showSubtitles: widget.showSubtitles,
        preferredSubLang: widget.preferredSubtitleLang,
        activeAudioLang: activeAudioLang,
      );
      if (targetSub != activeSub) {
        hls.setProperty('subtitleTrack'.toJS, targetSub.toJS);
        activeSub = targetSub;
      }
      hls.setProperty('subtitleDisplay'.toJS, (targetSub >= 0).toJS);
    }

    _audioTracks = audioTracks;
    _activeAudioIndex = activeAudio;
    _subtitleTracks = subtitleTracks;
    _activeSubtitleIndex = activeSub;
    _emitSnapshot();
  }

  void _syncNativeTracks() {
    final audioList = _video.getProperty<JSAny?>('audioTracks'.toJS);
    final audioTracks = <WebMediaTrack>[];
    var activeAudio = -1;
    if (audioList != null && audioList.isA<JSObject>()) {
      final listObj = audioList as JSObject;
      final len = _readInt(listObj, 'length');
      for (var i = 0; i < len; i++) {
        final item = listObj.getProperty<JSAny?>(i.toJS);
        if (item == null || !item.isA<JSObject>()) continue;
        final trackObj = item as JSObject;
        final enabled = _readBool(trackObj, 'enabled');
        if (enabled) activeAudio = i;
        audioTracks.add(
          WebMediaTrack(
            index: i,
            id: _readNullableString(trackObj, 'id') ?? '$i',
            title: _readNullableString(trackObj, 'label'),
            language: _readNullableString(trackObj, 'language'),
            isDefault: enabled,
          ),
        );
      }
    }

    if (!_appliedInitialAudio && audioTracks.isNotEmpty) {
      _appliedInitialAudio = true;
      final preferred = pickInitialWebAudioTrack(
        audioTracks,
        widget.preferredAudioLang,
      );
      if (preferred != null && preferred != activeAudio) {
        _setNativeAudioTrack(preferred);
        activeAudio = preferred;
      }
    }

    final textList = _video.getProperty<JSAny?>('textTracks'.toJS);
    final subtitleTracks = <WebMediaTrack>[];
    final textIndices = <int>[];
    var activeSub = -1;
    if (textList != null && textList.isA<JSObject>()) {
      final listObj = textList as JSObject;
      final len = _readInt(listObj, 'length');
      for (var i = 0; i < len; i++) {
        final item = listObj.getProperty<JSAny?>(i.toJS);
        if (item == null || !item.isA<JSObject>()) continue;
        final trackObj = item as JSObject;
        final kind = _readString(trackObj, 'kind');
        if (kind != 'subtitles' && kind != 'captions') continue;
        final idx = subtitleTracks.length;
        final title = _readNullableString(trackObj, 'label');
        final language = _readNullableString(trackObj, 'language');
        final forced = _readBool(trackObj, 'forced');
        if (_readString(trackObj, 'mode') == 'showing') {
          activeSub = idx;
        }
        textIndices.add(i);
        subtitleTracks.add(
          WebMediaTrack(
            index: idx,
            id: _readNullableString(trackObj, 'id') ?? '$idx',
            title: title,
            language: language,
            kind: LanguageMapper.detectSubtitleKind(
              title: title,
              language: language,
              forced: forced,
            ),
          ),
        );
      }
    }

    _nativeTextTrackIndices = textIndices;
    if (!_appliedInitialSubtitle && subtitleTracks.isNotEmpty) {
      _appliedInitialSubtitle = true;
      final activeAudioLang = _activeAudioLanguage(audioTracks, activeAudio);
      final targetSub = pickInitialWebSubtitleTrack(
        subtitleTracks: subtitleTracks,
        showSubtitles: widget.showSubtitles,
        preferredSubLang: widget.preferredSubtitleLang,
        activeAudioLang: activeAudioLang,
      );
      if (targetSub != activeSub) {
        _setNativeSubtitleTrack(targetSub);
        activeSub = targetSub;
      }
    }

    _audioTracks = audioTracks;
    _activeAudioIndex = activeAudio;
    _subtitleTracks = subtitleTracks;
    _activeSubtitleIndex = activeSub;
    _emitSnapshot();
  }

  String? _activeAudioLanguage(List<WebMediaTrack> tracks, int activeIndex) {
    if (activeIndex < 0 || activeIndex >= tracks.length) {
      return widget.preferredAudioLang.isEmpty
          ? null
          : widget.preferredAudioLang;
    }
    return tracks[activeIndex].language ?? tracks[activeIndex].title;
  }

  void _setNativeAudioTrack(int index) {
    final audioList = _video.getProperty<JSAny?>('audioTracks'.toJS);
    if (audioList == null || !audioList.isA<JSObject>()) return;
    final listObj = audioList as JSObject;
    final len = _readInt(listObj, 'length');
    for (var i = 0; i < len; i++) {
      final item = listObj.getProperty<JSAny?>(i.toJS);
      if (item == null || !item.isA<JSObject>()) continue;
      (item as JSObject).setProperty('enabled'.toJS, (i == index).toJS);
    }
  }

  void _setNativeSubtitleTrack(int index) {
    final textList = _video.getProperty<JSAny?>('textTracks'.toJS);
    if (textList == null || !textList.isA<JSObject>()) return;
    final listObj = textList as JSObject;
    for (var i = 0; i < _nativeTextTrackIndices.length; i++) {
      final nativeIdx = _nativeTextTrackIndices[i];
      final item = listObj.getProperty<JSAny?>(nativeIdx.toJS);
      if (item == null || !item.isA<JSObject>()) continue;
      (item as JSObject).setProperty(
        'mode'.toJS,
        (i == index ? 'showing' : 'disabled').toJS,
      );
    }
  }

  void _onLoadedMetadata(web.Event _) {
    if (_disposed) return;
    if (_usingNativeHls) {
      if (!_appliedStartPosition && widget.startPositionSeconds > 0) {
        _appliedStartPosition = true;
        final dur = _safeDurationSeconds();
        final target = dur > 0
            ? widget.startPositionSeconds.clamp(0, dur)
            : widget.startPositionSeconds;
        _video.currentTime = target.toDouble();
      }
      _syncNativeTracks();
    } else {
      _emitSnapshot();
    }
  }

  void _onPlay(web.Event _) {
    _emitSnapshot();
    _emitEvent(WebPlaybackEventType.play);
  }

  void _onPause(web.Event _) {
    _isBuffering = false;
    _emitSnapshot();
    _emitEvent(WebPlaybackEventType.pause);
  }

  void _onPlaying(web.Event _) {
    _isBuffering = false;
    _emitSnapshot();
  }

  void _onBuffering(web.Event _) {
    _isBuffering = true;
    _emitSnapshot();
  }

  void _onCanPlay(web.Event _) {
    _isBuffering = false;
    _emitSnapshot();
  }

  void _onSeeked(web.Event _) {
    _isBuffering = false;
    _emitSnapshot();
    _emitEvent(WebPlaybackEventType.seeked);
  }

  void _onEnded(web.Event _) {
    _isBuffering = false;
    _emitSnapshot();
    _emitEvent(WebPlaybackEventType.ended);
  }

  void _onTimeUpdate(web.Event _) {
    // "stalled" can arrive while the video still plays from its buffer.
    if (_video.readyState >= web.HTMLMediaElement.HAVE_FUTURE_DATA) {
      _isBuffering = false;
    }
    _emitSnapshot();
    _emitEvent(WebPlaybackEventType.timeupdate);
  }

  void _onStateOnlyEvent(web.Event _) {
    _emitSnapshot();
  }

  void _onVideoError(web.Event _) {
    if (_disposed) return;
    if (_usingNativeHls || _hls == null) {
      _reportError(const StreamingFailure('Video playback failed'));
    }
  }

  void _onWebkitBeginFullscreen(web.Event _) {
    _webkitFullscreen = true;
    _emitSnapshot();
  }

  void _onWebkitEndFullscreen(web.Event _) {
    _webkitFullscreen = false;
    _emitSnapshot();
  }

  void _onPageHide(web.Event _) {
    widget.onPageHide?.call();
  }

  void _onVisibilityChange(web.Event _) {
    if (web.document.visibilityState == 'hidden') {
      widget.onPageHide?.call();
    }
  }

  void _reportError(AppFailure failure) {
    if (_errorReported || _disposed) return;
    _errorReported = true;
    widget.onError?.call(failure);
  }

  int _safePositionSeconds() {
    final raw = _video.currentTime;
    if (raw.isNaN || raw.isInfinite || raw < 0) return 0;
    return raw.floor();
  }

  int _safeDurationSeconds() {
    final raw = _video.duration;
    if (raw.isNaN || raw.isInfinite || raw <= 0) return 0;
    return raw.floor();
  }

  /// Where the newest moment is, in seconds; null when not known yet.
  double? _liveEdge() {
    final hls = _hls;
    if (hls != null) {
      final edge = hls.getProperty<JSAny?>('liveSyncPosition'.toJS);
      return edge != null && edge.isA<JSNumber>()
          ? (edge as JSNumber).toDartDouble
          : null;
    }
    final seekable = _video.seekable;
    return seekable.length > 0 ? seekable.end(seekable.length - 1) : null;
  }

  Duration _behindLive() {
    final edge = widget.isLive ? _liveEdge() : null;
    if (edge == null || !edge.isFinite) return Duration.zero;
    final seconds = (edge - _video.currentTime).floor();
    return Duration(seconds: seconds > 0 ? seconds : 0);
  }

  void _emitEvent(WebPlaybackEventType type) {
    if (_disposed) return;
    widget.onPlaybackEvent?.call(
      WebPlaybackEvent(
        type: type,
        positionSeconds: _safePositionSeconds(),
        durationSeconds: _safeDurationSeconds(),
      ),
    );
  }

  double _safeVolume() {
    final raw = _video.volume;
    if (raw.isNaN || raw.isInfinite) return 1.0;
    return raw.clamp(0.0, 1.0);
  }

  void _emitSnapshot() {
    if (_disposed) return;
    final snapshot = WebPlaybackSnapshot(
      isPlaying: !_video.paused && !_video.ended,
      isBuffering: _isBuffering,
      isMuted: _video.muted,
      volume: _safeVolume(),
      isFullscreen: web.document.fullscreenElement != null || _webkitFullscreen,
      position: Duration(seconds: _safePositionSeconds()),
      duration: Duration(seconds: _safeDurationSeconds()),
      behindLive: _behindLive(),
      audioTracks: _audioTracks,
      activeAudioIndex: _activeAudioIndex,
      subtitleTracks: _subtitleTracks,
      activeSubtitleIndex: _activeSubtitleIndex,
    );
    if (snapshot == _lastSnapshot) return;
    _lastSnapshot = snapshot;
    widget.onSnapshotChanged?.call(snapshot);
  }

  @override
  void togglePlayPause() {
    if (_disposed) return;
    if (_video.paused || _video.ended) {
      _tryPlay();
    } else {
      _video.pause();
    }
  }

  @override
  void seekTo(Duration position) {
    if (_disposed) return;
    final dur = _safeDurationSeconds();
    final target = dur > 0
        ? position.inSeconds.clamp(0, dur)
        : position.inSeconds.clamp(0, 1 << 30);
    _video.currentTime = target.toDouble();
    _emitSnapshot();
  }

  @override
  void seekToLive() {
    if (_disposed) return;
    final edge = _liveEdge();
    if (edge != null && edge.isFinite) _video.currentTime = edge;
    _tryPlay();
  }

  @override
  void toggleMute() {
    if (_disposed) return;
    if (_video.muted) {
      _video.muted = false;
      if (_safeVolume() <= 0) {
        _video.volume = 1.0;
      }
    } else {
      _video.muted = true;
    }
    _emitSnapshot();
  }

  @override
  void setVolume(double volume) {
    if (_disposed) return;
    final clamped = volume.clamp(0.0, 1.0);
    _video.volume = clamped;
    if (clamped > 0 && _video.muted) {
      _video.muted = false;
    }
    _emitSnapshot();
  }

  @override
  void toggleFullscreen() {
    if (_disposed) return;
    if (web.document.fullscreenElement != null) {
      web.document.exitFullscreen().toDart.catchError((Object _) => null);
      return;
    }
    if (web.document.fullscreenEnabled) {
      web.document.documentElement?.requestFullscreen().toDart.catchError(
        (Object _) => null,
      );
      return;
    }
    if (_video.hasProperty('webkitEnterFullscreen'.toJS).toDart) {
      _video.callMethod<JSAny?>('webkitEnterFullscreen'.toJS);
    }
  }

  @override
  void selectAudioTrack(int index) {
    if (_disposed || index < 0 || index >= _audioTracks.length) return;
    if (_usingNativeHls) {
      _setNativeAudioTrack(index);
    } else {
      _hls?.setProperty('audioTrack'.toJS, index.toJS);
    }
    _activeAudioIndex = index;
    _emitSnapshot();
  }

  @override
  void selectSubtitleTrack(int index) {
    if (_disposed) return;
    final target = (index >= 0 && index < _subtitleTracks.length) ? index : -1;
    if (_usingNativeHls) {
      _setNativeSubtitleTrack(target);
    } else {
      _hls?.setProperty('subtitleTrack'.toJS, target.toJS);
      _hls?.setProperty('subtitleDisplay'.toJS, (target >= 0).toJS);
    }
    _activeSubtitleIndex = target;
    _emitSnapshot();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final (target, type, listener) in _domListeners) {
      target.removeEventListener(type, listener);
    }
    _detachSource();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(viewType: _viewType);
  }
}

List<JSObject> _readArray(JSObject obj, String property) {
  final raw = obj.getProperty<JSAny?>(property.toJS);
  if (raw == null || !raw.isA<JSObject>()) return const [];
  final listObj = raw as JSObject;
  final length = _readInt(listObj, 'length');
  final result = <JSObject>[];
  for (var i = 0; i < length; i++) {
    final item = listObj.getProperty<JSAny?>(i.toJS);
    if (item != null && item.isA<JSObject>()) {
      result.add(item as JSObject);
    }
  }
  return result;
}

bool _readBool(JSObject obj, String property) {
  final raw = obj.getProperty<JSAny?>(property.toJS);
  return raw != null && raw.isA<JSBoolean>() && (raw as JSBoolean).toDart;
}

int _readInt(JSObject obj, String property, {int fallback = 0}) {
  final raw = obj.getProperty<JSAny?>(property.toJS);
  if (raw != null && raw.isA<JSNumber>()) {
    final val = (raw as JSNumber).toDartDouble;
    if (!val.isNaN && !val.isInfinite) return val.toInt();
  }
  return fallback;
}

String _readString(JSObject obj, String property) =>
    _readNullableString(obj, property) ?? '';

String? _readNullableString(JSObject obj, String property) {
  final raw = obj.getProperty<JSAny?>(property.toJS);
  if (raw == null || !raw.isA<JSString>()) return null;
  final value = (raw as JSString).toDart.trim();
  return value.isEmpty ? null : value;
}
