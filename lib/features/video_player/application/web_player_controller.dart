import 'dart:async';

import 'package:cinemuse_app/core/application/l10n_provider.dart';
import 'package:cinemuse_app/core/data/server_addresses_model.dart';
import 'package:cinemuse_app/core/data/server_addresses_repository.dart';
import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/utils/app_logger.dart';
import 'package:cinemuse_app/features/media/data/tmdb_service.dart';
import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/media/domain/series_domain_service.dart';
import 'package:cinemuse_app/features/settings/application/settings_service.dart';
import 'package:cinemuse_app/features/video_player/application/helpers/player_history_manager.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/features/video_player/domain/web_embed_models.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// UI state for the Web embedded video player.
class WebPlayerState {
  final Uri embedUrl;
  final String title;
  final String? subtitle;
  final bool isYouTube;
  final NextEpisodeInfo? nextEpisode;
  final String? notice;
  final int positionSeconds;
  final int durationSeconds;

  const WebPlayerState({
    required this.embedUrl,
    required this.title,
    this.subtitle,
    this.isYouTube = false,
    this.nextEpisode,
    this.notice,
    this.positionSeconds = 0,
    this.durationSeconds = 0,
  });

  static const _unset = Object();

  WebPlayerState copyWith({
    Uri? embedUrl,
    String? title,
    Object? subtitle = _unset,
    bool? isYouTube,
    Object? nextEpisode = _unset,
    Object? notice = _unset,
    int? positionSeconds,
    int? durationSeconds,
  }) {
    return WebPlayerState(
      embedUrl: embedUrl ?? this.embedUrl,
      title: title ?? this.title,
      subtitle: identical(subtitle, _unset)
          ? this.subtitle
          : subtitle as String?,
      isYouTube: isYouTube ?? this.isYouTube,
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

/// Coordinates the Web iframe embed URL, metadata, next episode lookup, and
/// `postMessage`-driven Supabase watch tracking.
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
  int _embedDurationSeconds = 0;
  int _fallbackDurationSeconds = 0;
  int _lastTick = -1;
  int _actualSecondsWatched = 0;
  int _lastSavedPosition = 0;

  int get _effectiveDuration => _embedDurationSeconds > 0
      ? _embedDurationSeconds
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
    _embedDurationSeconds = 0;
    _fallbackDurationSeconds = 0;
    _lastTick = -1;
    _actualSecondsWatched = 0;
    _lastSavedPosition = 0;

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
        final embedUrl = buildWebEmbedUrl(
          baseUrl: null,
          type: 'youtube',
          queryId: params.queryId,
        );
        if (embedUrl == null) {
          throw const StreamingFailure('YouTube embed URL unavailable');
        }
        final title =
            params.episodeTitle ??
            ref.read(localizationsProvider).youtubeDefaultTitle;
        _emit(
          session,
          AsyncValue.data(
            WebPlayerState(embedUrl: embedUrl, title: title, isYouTube: true),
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

      final item = await tmdbFuture;
      if (!identical(_session, session)) return;

      final baseUrl = addresses.baseUrl(ServerAddress.movieSite);
      if (baseUrl == null || baseUrl.isEmpty) {
        throw const StreamingFailure('Embed address unavailable');
      }

      final settings = ref.read(settingsProvider);
      final startPosition = _resolvedParams.startPosition ?? 0;
      final embedUrl = buildWebEmbedUrl(
        baseUrl: baseUrl,
        type: _resolvedParams.type,
        queryId: _resolvedParams.queryId,
        season: _resolvedParams.season,
        episode: _resolvedParams.episode,
        lang: settings.playerLanguage,
        startAtSeconds: startPosition,
        primaryColorHex: _colorToHex6(AppTheme.accent),
        secondaryColorHex: _colorToHex6(AppTheme.primary),
      );
      if (embedUrl == null) {
        throw const StreamingFailure('Embed URL could not be built');
      }

      _positionSeconds = startPosition;
      _lastSavedPosition = startPosition;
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
            embedUrl: embedUrl,
            title: title,
            subtitle: _buildEpisodeSubtitle(_resolvedParams),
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

  /// Processes a parsed `postMessage` playback event from the embed iframe.
  void handleEmbedEvent(WebEmbedEvent event) {
    if (_retired || _historyManager == null) return;

    final incomingDuration = event.duration?.round() ?? 0;
    if (incomingDuration > 0) {
      _embedDurationSeconds = incomingDuration;
    }

    final incomingPosition = event.currentTime?.round();
    if (incomingPosition != null) {
      _recordPosition(incomingPosition);
    }

    final effectiveDuration = _effectiveDuration;
    if (event.type == WebEmbedEventType.ended && effectiveDuration > 0) {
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
      case WebEmbedEventType.timeupdate:
        if ((_positionSeconds - _lastSavedPosition).abs() > 15) {
          _lastSavedPosition = _positionSeconds;
          unawaited(_saveProgress());
        }
      case WebEmbedEventType.pause:
      case WebEmbedEventType.seeked:
        if (moved) {
          _lastSavedPosition = _positionSeconds;
          unawaited(_saveProgress());
        }
      case WebEmbedEventType.ended:
        _lastSavedPosition = _positionSeconds;
        unawaited(_saveProgress());
      case WebEmbedEventType.play:
        break;
    }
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

  static String? _buildEpisodeSubtitle(PlayerParams resolved) {
    if (resolved.type != 'tv' ||
        resolved.season == null ||
        resolved.episode == null) {
      return null;
    }
    final code = 'S${resolved.season} E${resolved.episode}';
    final epTitle = resolved.episodeTitle?.trim();
    if (epTitle == null || epTitle.isEmpty) return code;
    return '$code • $epTitle';
  }

  static String _colorToHex6(Color color) {
    final rgb = color.toARGB32() & 0xFFFFFF;
    return rgb.toRadixString(16).padLeft(6, '0');
  }
}
