import 'dart:async';
import 'package:cinemuse_app/core/application/l10n_provider.dart';
import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/core/utils/app_logger.dart';
import 'package:cinemuse_app/features/streaming/models/stream_candidate.dart';
import 'package:cinemuse_app/features/streaming/subtitles/external_subtitle.dart';
import 'package:cinemuse_app/features/streaming/unified_stream_resolver.dart';
import 'package:cinemuse_app/features/streaming/unified_stream_resolver_provider.dart';
import 'package:cinemuse_app/features/video_player/application/helpers/player_cast_coordinator.dart';
import 'package:cinemuse_app/features/video_player/data/certificate_bundle_source.dart';
import 'package:cinemuse_app/features/video_player/domain/cast_models.dart';
import 'package:cinemuse_app/features/video_player/data/youtube_service.dart';
import 'package:cinemuse_app/core/utils/mime_resolver.dart';
import 'package:cinemuse_app/features/live_tv/domain/channel_model.dart';
import 'package:cinemuse_app/features/live_tv/domain/stream_link.dart';
import 'package:cinemuse_app/features/settings/application/settings_service.dart';
import 'package:cinemuse_app/features/video_player/application/handlers/cast_handler.dart';
import 'package:cinemuse_app/features/video_player/application/handlers/livetv_playback_coordinator.dart';
import 'package:cinemuse_app/features/video_player/application/handlers/youtube_source_handler.dart';
import 'package:cinemuse_app/features/video_player/application/helpers/player_engine_configurator.dart';
import 'package:cinemuse_app/features/video_player/application/helpers/player_history_manager.dart';
import 'package:cinemuse_app/features/video_player/application/helpers/player_initialization_coordinator.dart';
import 'package:cinemuse_app/features/video_player/application/helpers/player_progress_tracker.dart';
import 'package:cinemuse_app/features/video_player/application/helpers/player_source_coordinator.dart';
import 'package:cinemuse_app/features/video_player/application/helpers/stream_fallback_manager.dart';
import 'package:cinemuse_app/features/video_player/application/managers/event_manager.dart';
import 'package:cinemuse_app/features/video_player/application/managers/track_manager.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

final playerControllerProvider = NotifierProvider.autoDispose
    .family<PlayerController, AsyncValue<CinemaPlayerState>, PlayerParams>(
      PlayerController.new,
    );

/// High-level presentation controller facade for video playback.
///
/// Coordinates media engine setup, lifecycle, track preferences, and user intents,
/// delegating startup and stream failovers to dedicated coordinators.
class PlayerController extends Notifier<AsyncValue<CinemaPlayerState>> {
  PlayerController(this.params);

  /// The params the screen opened the player with (the family key).
  final PlayerParams params;

  late PlayerParams resolvedParams;

  Player? _player;
  VideoController? _controller;
  late YouTubeSourceHandler _youtubeSourceHandler;
  late UnifiedStreamResolver _resolver;
  late CastHandler _castHandler;
  late StreamFallbackManager _fallbackManager;

  PlayerProgressTracker? _progressTracker;
  TrackManager? _trackManager;
  EventManager? _eventManager;
  LiveTvPlaybackCoordinator? _liveTvCoordinator;
  PlayerInitializationCoordinator? _initializationCoordinator;
  PlayerSourceCoordinator? _sourceCoordinator;
  late PlayerCastCoordinator _castCoordinator;

  bool _isCompletionLogged = false;

  /// Set by [retire]: the user moved on to the next episode.
  bool _retired = false;

  /// The progress save running now, if any.
  Future<void>? _lastSave;

  /// This start-up's token, `null` once closed. Retry rebuilds this same
  /// object, so work left from an earlier start-up checks its own token.
  Object? _session;

  bool get _isMounted => _session != null;

  /// Null until the title's details loaded (and for live TV / YouTube).
  PlayerHistoryManager? get historyManager =>
      _initializationCoordinator?.historyManager;

  @override
  AsyncValue<CinemaPlayerState> build() {
    final session = _session = Object();
    resolvedParams = params;
    _isCompletionLogged = false;
    _retired = false;
    _fallbackManager = StreamFallbackManager();
    _resolver = ref.read(unifiedStreamResolverProvider);
    _castHandler = CastHandler(ref);
    _castCoordinator = PlayerCastCoordinator(
      ref: ref,
      castHandler: _castHandler,
      resolver: _resolver,
      fallbackManager: _fallbackManager,
      getPlayer: () => _player,
      getResolvedParams: () => resolvedParams,
      getProgressTracker: () => _progressTracker,
      getLiveTvCoordinator: () => _liveTvCoordinator,
      getSourceCoordinator: () => _sourceCoordinator,
      isMounted: () => identical(_session, session),
      getCurrentState: () => state.value,
      onStateChanged: (newState) => _emit(session, AsyncValue.data(newState)),
      saveProgress: _saveProgress,
    )..attach();

    ref.onDispose(_close);
    // After build: a state set while building would be overwritten.
    unawaited(Future.microtask(() => _initialize(session)));
    return const AsyncValue.loading();
  }

  void _close() {
    _session = null;
    // Can't be awaited here; the position is read before the player goes.
    unawaited(_saveProgress());
    _initializationCoordinator?.skipResolution(); // Ends a search (REV-147).
    _eventManager?.dispose();
    _progressTracker?.dispose();
    _trackManager?.dispose();
    _player?.dispose();
    _castCoordinator.dispose();
    _castHandler.dispose();
    _liveTvCoordinator?.dispose();
    _sourceCoordinator?.dispose();
    // Retry builds again on this object: the next start-up begins empty.
    _player = _controller = _initializationCoordinator = null;
    _eventManager = _progressTracker = _trackManager = null;
    _liveTvCoordinator = _sourceCoordinator = null;
  }

  void _emit(Object session, AsyncValue<CinemaPlayerState> value) {
    if (identical(_session, session)) state = value;
  }

  Future<void> _initialize(Object session) async {
    if (!identical(_session, session)) return; // Closed before it started.
    try {
      final certificateBundlePath = await ref.read(
        certificateBundlePathProvider.future,
      );
      if (!identical(_session, session)) return; // Closed while it waited.
      final engine = PlayerEngineConfigurator.createEngine(
        certificateBundlePath: certificateBundlePath,
      );
      _player = engine.player;
      _controller = engine.controller;
      _youtubeSourceHandler = YouTubeSourceHandler(
        ref.read(youtubeServiceProvider),
        _player!,
      );
      resolvedParams = await PlayerHistoryManager.resolveInitialParams(
        ref: ref,
        params: params,
      );
      // Closed or retried during the history read (REV-147).
      if (!identical(_session, session)) return;
      if (resolvedParams.type != 'youtube' && resolvedParams.type != 'livetv') {
        _resolver = await loadStreamResolver(ref);
        if (!identical(_session, session)) return; // Closed while it waited.
      }

      _initializeManagers(session);
      _initializeCoordinators(session);
      _setupProgressTracking();
      final start = _initializationCoordinator!;
      await switch (resolvedParams.type) {
        'youtube' => start.handleYouTubeInitialization(resolvedParams),
        'livetv' => start.handleLiveTvInitialization(params),
        _ => start.handleVodInitialization(resolvedParams),
      };
    } catch (e, st) {
      // Kept raw: the screen tells "every source failed" apart (REV-164).
      _emit(session, AsyncValue.error(e, st));
    }
  }

  void _initializeManagers(Object session) {
    _trackManager = TrackManager(
      ref: ref,
      player: _player!,
      params: resolvedParams,
      subtitlesKey: params,
    );
    _applyTrackPreferences();

    _eventManager = EventManager(
      ref: ref,
      player: _player!,
      onStateChanged: _triggerStateUpdate,
      onError: (err) => _sourceCoordinator?.handlePlayerError(err),
      onCompleted: () => _sourceCoordinator?.handlePlaybackCompleted(),
      onFormatDetected: _handleFormatDetected,
    );
    _eventManager!.initialize();

    // Live TV only: its buffering watch suggested a lower quality on films.
    if (resolvedParams.type != 'livetv') return;
    _liveTvCoordinator = LiveTvPlaybackCoordinator(
      player: _player!,
      controller: _controller!,
      getSettings: () => ref.read(settingsProvider),
      isMounted: () => identical(_session, session),
      getCurrentState: () => state.value,
      onStateChanged: (newState) => _emit(session, AsyncValue.data(newState)),
      onError: (e, st) => _emit(session, AsyncValue.error(e, st)),
      unavailableMessage: () =>
          ref.read(localizationsProvider).liveTvStreamUnavailable,
      lowerSizeSuggestion: () =>
          ref.read(localizationsProvider).playerPictureSizeSuggestLower,
    );
  }

  void _initializeCoordinators(Object session) {
    _initializationCoordinator = PlayerInitializationCoordinator(
      ref: ref,
      player: _player!,
      controller: _controller!,
      youtubeSourceHandler: _youtubeSourceHandler,
      resolver: _resolver,
      fallbackManager: _fallbackManager,
      getTrackManager: () => _trackManager,
      getLiveTvCoordinator: () => _liveTvCoordinator,
      isMounted: () => identical(_session, session),
      getCurrentState: () => state.value,
      onStateChanged: (newState) => _emit(session, AsyncValue.data(newState)),
      onError: (e, st) => _emit(session, AsyncValue.error(e, st)),
      changeChannel: changeChannel,
      applyTrackPreferences: _applyTrackPreferences,
      openFirstSource: (stream) =>
          _sourceCoordinator?.openFirstSource(stream) ?? Future.value(false),
      // The first source is the app's pick, so it may be skipped.
      onVodSourceStarted: () => unawaited(
        _sourceCoordinator!.skipIfSoundLanguageMissing(isManual: false),
      ),
    );

    _sourceCoordinator = PlayerSourceCoordinator(
      ref: ref,
      player: _player!,
      getResolvedParams: () => resolvedParams,
      youtubeSourceHandler: _youtubeSourceHandler,
      resolver: _resolver,
      fallbackManager: _fallbackManager,
      getTrackManager: () => _trackManager,
      getLiveTvCoordinator: () => _liveTvCoordinator,
      isMounted: () => identical(_session, session),
      getCurrentState: () => state.value,
      onStateChanged: (newState) => _emit(session, AsyncValue.data(newState)),
      // Called only when no source is left to try (REV-164).
      onError: (err, st) {
        final failure = StreamingFailure('No source left: $err', cause: err);
        _emit(session, AsyncValue.error(failure, st));
      },
      saveProgress: _saveProgress,
    );
  }

  void _setupProgressTracking() {
    _progressTracker = PlayerProgressTracker(
      player: _player!,
      onProgress: (pos, dur) => _saveProgress(),
    )..start();

    state = AsyncValue.data(
      CinemaPlayerState(
        controller: _controller!,
        availableStreams: const [],
        currentStream: null,
        title: resolvedParams.episodeTitle ?? resolvedParams.queryId,
        isResolving: true,
        activeAudioTrack: _player!.state.track.audio,
        activeSubtitleTrack: _player!.state.track.subtitle,
        isLive: resolvedParams.type == 'livetv',
      ),
    );
  }

  void skipResolution() => _initializationCoordinator?.skipResolution();

  /// The user moved on to the next episode: this player stops while its
  /// screen goes. It pauses and saves nothing more: its last save, as it
  /// closed, put the old episode back in Continue Watching. Nor does it
  /// reconnect or change source, which would start it playing out of sight.
  /// Done once a save already on its way has arrived.
  Future<void> retire() async {
    _retired = true;
    _session = null;
    await _player?.pause();
    await _lastSave;
  }

  Future<void> changeChannel(Channel channel, {bool isFailover = false}) async {
    if (_player == null) return;
    if (state.value?.isCasting ?? false) {
      if (isFailover) return;
      await _castCoordinator.changeChannel(channel, channel.link);
      return;
    }
    await _liveTvCoordinator?.changeChannel(channel, isFailover: isFailover);
  }

  Future<void> switchLiveSource(StreamLink link) async {
    if (_player == null) return;
    final channel = state.value?.live.channel;
    if ((state.value?.isCasting ?? false) && channel != null) {
      await _castCoordinator.changeChannel(channel, link);
      return;
    }
    await _liveTvCoordinator?.switchLiveSource(link);
  }

  /// Plays the live channel at [height] until the channel changes.
  void pickPictureSize(int height) =>
      _liveTvCoordinator?.pickPictureSize(height);

  Future<void> changeSource(
    StreamCandidate candidate, {
    bool isManual = true,
  }) async {
    if (state.value?.isCasting ?? false) {
      await _castCoordinator.changeVodSource(candidate, isManual: isManual);
      return;
    }
    await _sourceCoordinator?.changeSource(candidate, isManual: isManual);
  }

  Future<void> changeFile(int fileId) async =>
      _sourceCoordinator?.changeFile(fileId);

  void clearError() {
    // value: `value` rethrows in the error state (REV-155).
    final current = state.value;
    if (current != null) state = AsyncValue.data(current.copyWith(error: null));
  }

  Future<void> pause() async {
    if (state.value?.isCasting ?? false) {
      unawaited(_castHandler.pause());
    } else {
      // Not awaited, as before: callers do not expect player errors here.
      unawaited(_player?.pause());
    }
  }

  Future<void> play() async {
    if (state.value?.isCasting ?? false) {
      unawaited(_castHandler.play());
    } else {
      // Not awaited, as before: callers do not expect player errors here.
      unawaited(_player?.play());
    }
  }

  Future<void> seek(Duration position) async {
    if (state.value?.isCasting ?? false) {
      await _castHandler.seek(position);
    } else {
      _liveTvCoordinator?.onSeek();
      _fallbackManager.forgetResumePoint();
      await _player?.seek(position);
    }
  }

  Future<void> toggleCastMute() async {
    final cast = state.value?.cast;
    if (cast != null) {
      await _castHandler.setMuted(!cast.isMuted);
    }
  }

  Future<void> setCastVolume(double level) async {
    final cast = state.value?.cast;
    if (cast == null) return;
    final clamped = level.clamp(0.0, 1.0);
    if (cast.isMuted && clamped > 0) {
      await _castHandler.setMuted(false);
    }
    await _castHandler.setVolume(clamped);
  }

  void setCastAppInBackground(bool inBackground) =>
      _castHandler.setAppInBackground(inBackground);

  Future<bool> reconnectCastIfNeeded() => _castHandler.reconnectIfNeeded();

  Future<void> selectCastAudioTrack(CastTrack track) async {
    if (state.value?.isCasting ?? false) {
      await _castHandler.selectAudioTrack(track);
    }
  }

  Future<void> selectCastSubtitleTrack(CastTrack? track) async {
    if (state.value?.isCasting ?? false) {
      await _castHandler.selectSubtitleTrack(track);
    }
  }

  Future<void> startCasting(CastDeviceInfo device) =>
      _castCoordinator.startCasting(device);

  Future<void> stopCasting({bool resumeLocal = true}) =>
      _castCoordinator.stopCasting(resumeLocal: resumeLocal);

  void updateSubtitleDelay(double delaySeconds) {
    if (_player == null || !_isMounted) return;
    PlayerEngineConfigurator.setSubtitleDelay(_player!, delaySeconds);
    if (state.hasValue) {
      state = AsyncValue.data(
        state.value!.copyWith(subtitleDelay: delaySeconds),
      );
    }
  }

  /// Turns on the audio or subtitle [track] the user picked. Throws
  /// [StreamingFailure] if the player refuses it.
  Future<void> selectTrack(Object track) async {
    await _trackManager?.selectTrack(track);
  }

  /// Downloads the external [subtitle] the user picked and turns it on.
  /// Throws [StreamingFailure] if that fails.
  Future<void> applyExternalSubtitle(ExternalSubtitle subtitle) async {
    if (state.value?.isCasting ?? false) {
      await _castCoordinator.applyExternalSubtitle(subtitle);
      return;
    }
    await _trackManager?.applyExternalSubtitle(subtitle);
  }

  Future<void> _saveProgress() {
    if (_retired) return Future.value();
    return _lastSave = _writeProgress();
  }

  Future<void> _writeProgress() async {
    final historyManager = _initializationCoordinator?.historyManager;
    if (_player == null || historyManager == null) return;
    final cast = _castHandler.playback;
    final position = cast != null
        ? cast.position.inSeconds
        : _player!.state.position.inSeconds;
    final duration = cast != null
        ? cast.duration.inSeconds
        : _player!.state.duration.inSeconds;

    await historyManager.saveProgress(
      position: position,
      duration: duration,
      actualSecondsWatched: _progressTracker?.actualSecondsWatched ?? 0,
      initialPosition: resolvedParams.startPosition ?? 0,
      isCompletionLogged: _isCompletionLogged,
      onCompletionLogged: (val) => _isCompletionLogged = val,
    );
  }

  void _applyTrackPreferences() {
    _trackManager?.applyEnginePreferences(
      isAnime: state.value?.isAnime ?? false,
    );
  }

  void _triggerStateUpdate() {
    if (_isMounted && state.hasValue) {
      state = AsyncValue.data(
        state.value!.copyWith(
          activeAudioTrack: _player?.state.track.audio,
          activeSubtitleTrack: _player?.state.track.subtitle,
        ),
      );
    }
  }

  void _handleFormatDetected(String? format) {
    if (format == null) return;

    final mimeType = MimeResolver.fromEngineFormat(format);
    final current = state.value;
    if (mimeType != null && mimeType != current?.detectedMimeType) {
      AppLogger.debug(
        'PlayerController',
        'Engine detected format: $format -> $mimeType',
      );
      if (_isMounted && current != null) {
        state = AsyncValue.data(current.copyWith(detectedMimeType: mimeType));
      }
    }
  }
}
