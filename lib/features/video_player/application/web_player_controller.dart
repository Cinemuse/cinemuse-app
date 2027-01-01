import 'dart:async';

import 'package:cinemuse_app/core/application/l10n_provider.dart';
import 'package:cinemuse_app/core/data/server_addresses_model.dart';
import 'package:cinemuse_app/core/data/server_addresses_repository.dart';
import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/core/utils/app_logger.dart';
import 'package:cinemuse_app/features/media/data/tmdb_service.dart';
import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/media/domain/series_domain_service.dart';
import 'package:cinemuse_app/features/settings/application/settings_service.dart';
import 'package:cinemuse_app/features/video_player/application/helpers/player_history_manager.dart';
import 'package:cinemuse_app/features/video_player/application/track_choices.dart';
import 'package:cinemuse_app/features/video_player/data/web_manifest_resolver.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/features/video_player/domain/web_embed_models.dart';
import 'package:cinemuse_app/features/video_player/domain/web_hls_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// UI state for the Web player (ad-free HTML5 HLS for movies/series, embed for
/// YouTube trailers).
class WebPlayerState {
  /// The title's videos, the best first.
  final List<WebVideoSource> sources;

  /// The one that plays.
  final WebVideoSource? activeSource;
  final Uri? youtubeEmbedUrl;
  final String title;
  final bool isYouTube;
  final PlayerParams? resolvedParams;

  /// Where [activeSource] starts: after a change of source, where the last
  /// one was.
  final int startPositionSeconds;
  final String preferredAudioLang;
  final bool showSubtitles;
  final String preferredSubtitleLang;
  final NextEpisodeInfo? nextEpisode;
  final String? notice;
  final int positionSeconds;
  final int durationSeconds;

  const WebPlayerState({
    this.sources = const [],
    this.activeSource,
    this.youtubeEmbedUrl,
    required this.title,
    this.isYouTube = false,
    this.resolvedParams,
    this.startPositionSeconds = 0,
    this.preferredAudioLang = '',
    this.showSubtitles = true,
    this.preferredSubtitleLang = '',
    this.nextEpisode,
    this.notice,
    this.positionSeconds = 0,
    this.durationSeconds = 0,
  });

  Uri? get manifestUrl => activeSource?.manifestUrl;

  static const _unset = Object();

  WebPlayerState copyWith({
    WebVideoSource? activeSource,
    Object? youtubeEmbedUrl = _unset,
    String? title,
    bool? isYouTube,
    Object? resolvedParams = _unset,
    int? startPositionSeconds,
    String? preferredAudioLang,
    bool? showSubtitles,
    String? preferredSubtitleLang,
    Object? nextEpisode = _unset,
    Object? notice = _unset,
    int? positionSeconds,
    int? durationSeconds,
  }) {
    return WebPlayerState(
      sources: sources,
      activeSource: activeSource ?? this.activeSource,
      youtubeEmbedUrl: identical(youtubeEmbedUrl, _unset)
          ? this.youtubeEmbedUrl
          : youtubeEmbedUrl as Uri?,
      title: title ?? this.title,
      isYouTube: isYouTube ?? this.isYouTube,
      resolvedParams: identical(resolvedParams, _unset)
          ? this.resolvedParams
          : resolvedParams as PlayerParams?,
      startPositionSeconds: startPositionSeconds ?? this.startPositionSeconds,
      preferredAudioLang: preferredAudioLang ?? this.preferredAudioLang,
      showSubtitles: showSubtitles ?? this.showSubtitles,
      preferredSubtitleLang:
          preferredSubtitleLang ?? this.preferredSubtitleLang,
      nextEpisode: identical(nextEpisode, _unset)
          ? this.nextEpisode
          : nextEpisode as NextEpisodeInfo?,
      notice: identical(notice, _unset) ? this.notice : notice as String?,
      positionSeconds: positionSeconds ?? this.positionSeconds,
      durationSeconds: durationSeconds ?? this.durationSeconds,
    );
  }
}

final webPlayerControllerProvider = NotifierProvider.autoDispose
    .family<WebPlayerController, AsyncValue<WebPlayerState>, PlayerParams>(
      WebPlayerController.new,
    );

/// Coordinates the Web manifest resolution, metadata, next episode lookup, and
/// HTML5 `<video>`-driven Supabase watch tracking.
class WebPlayerController extends Notifier<AsyncValue<WebPlayerState>> {
  static const _logTag = 'WebPlayerController';

  WebPlayerController(this.params);

  final PlayerParams params;

  late PlayerParams _resolvedParams;
  PlayerHistoryManager? _historyManager;
  Object? _session;
  bool _retired = false;
  bool _isCompletionLogged = false;
  Future<void>? _lastSave;

  int _positionSeconds = 0;
  int _playerDurationSeconds = 0;
  int _fallbackDurationSeconds = 0;
  int _lastTick = -1;
  int _actualSecondsWatched = 0;
  int _lastSavedPosition = 0;
  final Set<WebVideoSource> _failedSources = {};

  /// A video is opening partway through: until it gets there the browser
  /// reports 0:00, which must not be saved.
  bool _isReturningToPosition = false;

  int get _effectiveDuration => _playerDurationSeconds > 0
      ? _playerDurationSeconds
      : _fallbackDurationSeconds;

  @override
  AsyncValue<WebPlayerState> build() {
    final session = _session = Object();
    _resolvedParams = params;
    _historyManager = null;
    _retired = false;
    _isCompletionLogged = false;
    _lastSave = null;
    _positionSeconds = 0;
    _playerDurationSeconds = 0;
    _fallbackDurationSeconds = 0;
    _lastTick = -1;
    _actualSecondsWatched = 0;
    _lastSavedPosition = 0;
    _failedSources.clear();
    _isReturningToPosition = false;

    ref.onDispose(_close);
    unawaited(Future.microtask(() => _initialize(session)));
    return const AsyncValue.loading();
  }

  void _close() {
    _session = null;
    if (!_retired) {
      unawaited(_saveProgress());
    }
  }

  void _emit(Object session, AsyncValue<WebPlayerState> value) {
    if (identical(_session, session)) state = value;
  }

  void _showNotice(String? notice) {
    final session = _session;
    final current = state.value;
    if (session == null || current == null) return;
    _emit(session, AsyncValue.data(current.copyWith(notice: notice)));
  }

  Future<void> _initialize(Object session) async {
    if (!identical(_session, session)) return;

    try {
      if (params.type == 'youtube') {
        final youtubeUrl = buildYouTubeEmbedUrl(params.queryId);
        if (youtubeUrl == null) {
          throw const StreamingFailure('YouTube embed URL unavailable');
        }
        final title =
            params.episodeTitle ??
            ref.read(localizationsProvider).youtubeDefaultTitle;
        _emit(
          session,
          AsyncValue.data(
            WebPlayerState(
              youtubeEmbedUrl: youtubeUrl,
              title: title,
              isYouTube: true,
            ),
          ),
        );
        return;
      }

      _resolvedParams = await PlayerHistoryManager.resolveInitialParams(
        ref: ref,
        params: params,
      );
      if (!identical(_session, session)) return;

      final tmdbFuture = _loadMediaDetails(_resolvedParams);
      final addresses = await ref.read(serverAddressesProvider.future);
      if (!identical(_session, session)) return;

      final baseUrl = addresses.baseUrl(ServerAddress.webManifestProxy);
      if (baseUrl == null || baseUrl.isEmpty) {
        throw const StreamingFailure('Web stream service unavailable');
      }

      final settings = ref.read(settingsProvider);
      final resolved = await ref
          .read(webManifestResolverProvider)
          .resolve(
            baseUrl: baseUrl,
            type: _resolvedParams.type,
            tmdbId: _resolvedParams.queryId,
            season: _resolvedParams.season,
            episode: _resolvedParams.episode,
            lang: settings.playerLanguage,
            animeLang: preferredAudioLanguage(settings, isAnime: true),
          );
      if (!identical(_session, session)) return;

      final item = await tmdbFuture;
      if (!identical(_session, session)) return;

      final startPosition = _resolvedParams.startPosition ?? 0;
      _positionSeconds = startPosition;
      _lastSavedPosition = startPosition;
      _isReturningToPosition = startPosition > 0;
      final runtimeMinutes = item?.runtimeMinutes;
      if (runtimeMinutes != null && runtimeMinutes > 0) {
        _fallbackDurationSeconds = runtimeMinutes * 60;
      }

      _historyManager = PlayerHistoryManager(
        ref: ref,
        params: _resolvedParams,
        mediaItem: item,
        series: _resolvedParams.type == 'tv' ? item : null,
        onNotice: _showNotice,
      );

      final title =
          item?.getLocalizedTitle(settings.appLanguage) ??
          _resolvedParams.episodeTitle ??
          _resolvedParams.queryId;

      _emit(
        session,
        AsyncValue.data(
          WebPlayerState(
            sources: resolved.sources,
            activeSource: resolved.sources.first,
            title: title,
            resolvedParams: _resolvedParams,
            startPositionSeconds: startPosition,
            preferredAudioLang: preferredAudioLanguage(
              settings,
              isAnime: resolved.isAnime,
            ),
            showSubtitles: prefersSubtitles(
              settings,
              isAnime: resolved.isAnime,
            ),
            preferredSubtitleLang: preferredSubtitleLanguage(
              settings,
              isAnime: resolved.isAnime,
            ),
            positionSeconds: _positionSeconds,
            durationSeconds: _effectiveDuration,
          ),
        ),
      );

      unawaited(_historyManager?.cacheMediaItem());
      unawaited(_loadNextEpisode(session));
    } catch (e, st) {
      _emit(session, AsyncValue.error(e, st));
    }
  }

  Future<MediaItem?> _loadMediaDetails(PlayerParams resolved) async {
    final tmdbType = resolved.type == 'movie' ? 'movie' : 'tv';
    try {
      return await ref
          .read(tmdbServiceProvider)
          .getMediaDetails(resolved.queryId, tmdbType);
    } catch (e, st) {
      AppLogger.warn(
        _logTag,
        'Could not load TMDB details for web player',
        error: e,
        stackTrace: st,
      );
      return null;
    }
  }

  Future<void> _loadNextEpisode(Object session) async {
    try {
      final nextEpisode = await _historyManager?.calculateNextEpisode();
      if (!identical(_session, session) || nextEpisode == null) return;
      final current = state.value;
      if (current == null) return;
      _emit(
        session,
        AsyncValue.data(current.copyWith(nextEpisode: nextEpisode)),
      );
    } catch (e, st) {
      AppLogger.warn(
        _logTag,
        'Could not calculate next episode for web player',
        error: e,
        stackTrace: st,
      );
    }
  }

  /// Processes a playback lifecycle or progress event from the HTML5 `<video>`
  /// player.
  void handlePlaybackEvent(WebPlaybackEvent event) {
    if (_retired || _historyManager == null) return;
    if (_isReturningToPosition) {
      if (event.positionSeconds == 0) return;
      _isReturningToPosition = false;
    }

    if (event.durationSeconds > 0) {
      _playerDurationSeconds = event.durationSeconds;
    }
    _recordPosition(event.positionSeconds);

    final effectiveDuration = _effectiveDuration;
    if (event.type == WebPlaybackEventType.ended && effectiveDuration > 0) {
      _positionSeconds = effectiveDuration;
    }

    final session = _session;
    final current = state.value;
    if (session != null && current != null) {
      _emit(
        session,
        AsyncValue.data(
          current.copyWith(
            positionSeconds: _positionSeconds,
            durationSeconds: effectiveDuration,
          ),
        ),
      );
    }

    final moved = _positionSeconds != _lastSavedPosition;
    switch (event.type) {
      case WebPlaybackEventType.timeupdate:
        if ((_positionSeconds - _lastSavedPosition).abs() > 15) {
          _lastSavedPosition = _positionSeconds;
          unawaited(_saveProgress());
        }
      case WebPlaybackEventType.pause:
      case WebPlaybackEventType.seeked:
        if (moved) {
          _lastSavedPosition = _positionSeconds;
          unawaited(_saveProgress());
        }
      case WebPlaybackEventType.ended:
        _lastSavedPosition = _positionSeconds;
        unawaited(_saveProgress());
      case WebPlaybackEventType.play:
        break;
    }
  }

  /// The user picked another of the title's videos: it goes on from the same
  /// minute.
  void selectSource(WebVideoSource source) {
    if (_retired || source == state.value?.activeSource) return;
    // A pick deserves a new try, also of a video that failed before.
    _failedSources.clear();
    _openSource(source);
  }

  void _openSource(WebVideoSource source, {String? notice}) {
    final session = _session;
    final current = state.value;
    if (session == null || current == null) return;
    _isReturningToPosition = _positionSeconds > 0;
    _emit(
      session,
      AsyncValue.data(
        current.copyWith(
          activeSource: source,
          startPositionSeconds: _positionSeconds,
          notice: notice,
        ),
      ),
    );
  }

  /// The video can't play: the next one is tried from the same minute, and
  /// with none left the player shows its error, where the user can retry.
  void reportPlaybackError(AppFailure failure) {
    final session = _session;
    if (session == null || _retired) return;
    AppLogger.error(_logTag, 'Web playback error', error: failure);
    final current = state.value;
    final failed = current?.activeSource;
    if (current != null && failed != null) {
      _failedSources.add(failed);
      final next = current.sources
          .where((s) => !_failedSources.contains(s))
          .firstOrNull;
      if (next != null) {
        // Cleared first, so a second failure shows the message again.
        _showNotice(null);
        _openSource(
          next,
          notice: ref.read(localizationsProvider).playerTryingNextSource,
        );
        return;
      }
    }
    if (_historyManager != null) {
      unawaited(_saveProgress());
    }
    _emit(session, AsyncValue.error(failure, StackTrace.current));
  }

  void _recordPosition(int positionSeconds) {
    if (_lastTick != -1) {
      final delta = positionSeconds - _lastTick;
      if (delta > 0 && delta <= 5) {
        _actualSecondsWatched += delta;
      }
    }
    _lastTick = positionSeconds;
    _positionSeconds = positionSeconds;
  }

  /// Persists the current playback position when the browser tab hides or
  /// closes.
  void flushProgress() {
    if (_retired || _historyManager == null) return;
    if (_positionSeconds == _lastSavedPosition && _positionSeconds == 0) return;
    _lastSavedPosition = _positionSeconds;
    unawaited(_saveProgress());
  }

  /// Retires this session and marks the current episode watched when past the
  /// skip threshold, before navigating to the next episode.
  Future<String?> completeAndRetireForNextEpisode() async {
    _retired = true;
    _session = null;
    await _lastSave;
    return _historyManager?.markCurrentEpisodeCompleted(
      position: _positionSeconds,
      duration: _effectiveDuration,
    );
  }

  Future<void> _saveProgress() {
    if (_retired || _historyManager == null) return Future.value();
    return _lastSave = _historyManager!.saveProgress(
      position: _positionSeconds,
      duration: _effectiveDuration,
      actualSecondsWatched: _actualSecondsWatched,
      initialPosition: _resolvedParams.startPosition ?? 0,
      isCompletionLogged: _isCompletionLogged,
      onCompletionLogged: (val) => _isCompletionLogged = val,
    );
  }
}
