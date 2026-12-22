import 'dart:async';

import 'package:cinemuse_app/core/application/l10n_provider.dart';
import 'package:cinemuse_app/core/error/error_mappers.dart';
import 'package:cinemuse_app/core/utils/app_logger.dart';
import 'package:cinemuse_app/features/live_tv/application/live_tv_providers.dart';
import 'package:cinemuse_app/features/live_tv/domain/channel_model.dart';
import 'package:cinemuse_app/features/live_tv/domain/stream_address.dart';
import 'package:cinemuse_app/features/live_tv/domain/stream_link.dart';
import 'package:cinemuse_app/features/settings/application/local_settings_service.dart';
import 'package:cinemuse_app/features/settings/application/settings_service.dart';
import 'package:cinemuse_app/features/settings/domain/user_settings.dart';
import 'package:cinemuse_app/features/streaming/models/resolved_stream.dart';
import 'package:cinemuse_app/features/streaming/models/stream_candidate.dart';
import 'package:cinemuse_app/features/streaming/models/stream_metadata.dart';
import 'package:cinemuse_app/features/streaming/subtitles/external_subtitle.dart';
import 'package:cinemuse_app/features/streaming/unified_stream_resolver.dart';
import 'package:cinemuse_app/features/video_player/application/cast_providers.dart';
import 'package:cinemuse_app/features/video_player/application/handlers/cast_handler.dart';
import 'package:cinemuse_app/features/video_player/application/handlers/livetv_playback_coordinator.dart';
import 'package:cinemuse_app/features/video_player/application/helpers/player_engine_configurator.dart';
import 'package:cinemuse_app/features/video_player/application/helpers/player_progress_tracker.dart';
import 'package:cinemuse_app/features/video_player/application/helpers/player_source_coordinator.dart';
import 'package:cinemuse_app/features/video_player/application/helpers/stream_fallback_manager.dart';
import 'package:cinemuse_app/features/video_player/application/track_choices.dart';
import 'package:cinemuse_app/features/video_player/data/cast/cast_session_bridge.dart';
import 'package:cinemuse_app/features/video_player/domain/cast_models.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart';

/// Coordinates starting, syncing, switching media, and stopping Cast playback
/// alongside the local player engine.
class PlayerCastCoordinator {
  static const String _logTag = 'PlayerCastCoordinator';

  final Ref ref;
  final CastHandler castHandler;
  final UnifiedStreamResolver resolver;
  final StreamFallbackManager fallbackManager;
  final Player? Function() getPlayer;
  final PlayerParams Function() getResolvedParams;
  final PlayerProgressTracker? Function() getProgressTracker;
  final LiveTvPlaybackCoordinator? Function() getLiveTvCoordinator;
  final PlayerSourceCoordinator? Function() getSourceCoordinator;
  final bool Function() isMounted;
  final CinemaPlayerState? Function() getCurrentState;
  final void Function(CinemaPlayerState) onStateChanged;
  final Future<void> Function() saveProgress;
  final CastSessionBridge _sessionBridge;

  bool _vodSourceChangedWhileCasting = false;

  PlayerCastCoordinator({
    required this.ref,
    required this.castHandler,
    required this.resolver,
    required this.fallbackManager,
    required this.getPlayer,
    required this.getResolvedParams,
    required this.getProgressTracker,
    required this.getLiveTvCoordinator,
    required this.getSourceCoordinator,
    required this.isMounted,
    required this.getCurrentState,
    required this.onStateChanged,
    required this.saveProgress,
    CastSessionBridge? sessionBridge,
  }) : _sessionBridge = sessionBridge ?? CastSessionBridge();

  /// Attaches Cast handler callbacks to update player state and progress.
  void attach() {
    _sessionBridge.onPlay = () => unawaited(castHandler.play());
    _sessionBridge.onPause = () => unawaited(castHandler.pause());
    _sessionBridge.onTogglePlayPause = () {
      final playing = castHandler.playback?.isPlaying ?? false;
      unawaited(playing ? castHandler.pause() : castHandler.play());
    };
    _sessionBridge.onSkipBackward = () =>
        _skipRemote(const Duration(seconds: -10));
    _sessionBridge.onSkipForward = () =>
        _skipRemote(const Duration(seconds: 10));
    _sessionBridge.onPreviousChannel = () => _zapChannelFromSession(-1);
    _sessionBridge.onNextChannel = () => _zapChannelFromSession(1);
    _sessionBridge.onStop = () => unawaited(stopCasting(resumeLocal: false));
    _sessionBridge.onSeek = (pos) => unawaited(castHandler.seek(pos));
    _sessionBridge.onVolumeChanged = (level) {
      final current = castHandler.playback;
      if (current != null && current.isMuted && level > 0) {
        unawaited(castHandler.setMuted(false));
      }
      unawaited(castHandler.setVolume(level));
    };

    castHandler.onStateChanged = (playback) {
      final current = getCurrentState();
      if (!isMounted() || current == null) return;
      onStateChanged(current.copyWith(cast: playback));
      if (!current.isLive && !playback.isConnecting) {
        getProgressTracker()?.recordRemoteProgress(
          playback.position.inSeconds,
          playback.duration.inSeconds,
        );
      }
      if (!playback.isConnecting) {
        final req = castHandler.lastRequest;
        final l10n = ref.read(localizationsProvider);
        unawaited(
          _sessionBridge.startOrUpdate(
            title: req?.title ?? current.title,
            subtitle: req?.subtitle,
            deviceName: playback.device.name,
            imageUrl:
                req?.imageUrl ??
                (current.isLive
                    ? current.live.channel?.logo
                    : current.posterUrl),
            isPlaying: playback.isPlaying,
            isBuffering: playback.isBuffering,
            isLive: current.isLive,
            position: playback.position,
            duration: playback.duration,
            volumeLevel: playback.volumeLevel,
            isMuted: playback.isMuted,
            castingStatus: l10n.castCastingTo(playback.device.name),
            playLabel: l10n.playerPlay,
            pauseLabel: l10n.playerPause,
            stopLabel: l10n.playerStop,
            prevLabel: current.isLive
                ? l10n.playerPreviousChannel
                : l10n.playerSkipBackward,
            nextLabel: current.isLive
                ? l10n.playerNextChannel
                : l10n.playerSkipForward,
          ),
        );
      }
    };
    castHandler.onExternalStop = () => unawaited(handleExternalStop());
    castHandler.onError = (err) {
      final current = getCurrentState();
      if (!isMounted() || current == null) return;
      final message = ref.read(errorMapperProvider).map(err).message;
      onStateChanged(current.copyWith(error: message));
    };
  }

  void dispose() {
    _sessionBridge.dispose();
  }

  void _skipRemote(Duration delta) {
    final playback = castHandler.playback;
    if (playback == null) return;
    var target = playback.position + delta;
    if (target < Duration.zero) target = Duration.zero;
    if (playback.duration > Duration.zero && target > playback.duration) {
      target = playback.duration;
    }
    unawaited(castHandler.seek(target));
  }

  void _zapChannelFromSession(int offset) {
    final channels =
        ref.read(filteredChannelsProvider).value ??
        ref.read(channelsProvider).value ??
        const <Channel>[];
    if (channels.isEmpty) return;
    final current =
        getCurrentState()?.live.channel ?? ref.read(selectedChannelProvider);
    final idx = channels.indexWhere((c) => c.uniqueId == current?.uniqueId);
    final nextIdx = idx == -1
        ? 0
        : (idx + offset + channels.length) % channels.length;
    ref.read(selectedChannelProvider.notifier).select(channels[nextIdx]);
  }

  Future<void> startCasting(CastDeviceInfo device) async {
    final current = getCurrentState();
    final stream = current?.currentStream;
    if (current == null || stream == null || !stream.isCastable) return;
    final player = getPlayer();
    final resolvedParams = getResolvedParams();

    try {
      if (current.cast == null) {
        _vodSourceChangedWhileCasting = false;
      }
      // Cancel any in-flight local open and pause so audio doesn't overlap.
      getSourceCoordinator()?.cancelOpening();
      if (current.isLive) {
        getLiveTvCoordinator()?.suspendForCast();
      }
      unawaited(player?.pause());

      final startPosition = current.isLive
          ? Duration.zero
          : (current.cast?.position ??
                fallbackManager.restartPosition(
                  player?.state.position ?? Duration.zero,
                ));

      final channel = current.live.channel;
      final programme = channel != null
          ? ref.read(currentProgramProvider(channel))
          : null;
      final settings = ref.read(settingsProvider);
      final subtitleStyle = ref.read(localSettingsProvider).subtitleStyle;

      await castHandler.startCasting(
        device,
        stream,
        current.isLive ? (channel?.name ?? current.title) : current.title,
        startPosition,
        isLive: current.isLive,
        posterUrl: current.posterUrl,
        channelLogoUrl: channel?.logo,
        subtitle: current.isLive
            ? programme?.name
            : resolvedParams.episodeTitle,
        season: resolvedParams.season,
        episode: resolvedParams.episode,
        seriesTitle: resolvedParams.type == 'tv' ? current.title : null,
        detectedMimeType: current.detectedMimeType,
        preferredAudioLanguage: _effectiveAudioLanguage(current, settings),
        activeSubtitleTrack: current.activeSubtitleTrack,
        subtitleStyle: subtitleStyle,
      );
    } catch (e, st) {
      AppLogger.warn(_logTag, 'Error starting cast', error: e, stackTrace: st);
      final latest = getCurrentState();
      if (isMounted() && latest != null) {
        onStateChanged(
          latest.copyWith(
            cast: null,
            error: ref.read(errorMapperProvider).map(e).message,
          ),
        );
      }
      final liveCoordinator = getLiveTvCoordinator();
      if (latest != null && latest.isLive && liveCoordinator != null) {
        unawaited(
          liveCoordinator.resumeCurrentChannel(
            fallbackChannel: latest.live.channel,
            fallbackLink: latest.live.link,
          ),
        );
      } else {
        unawaited(player?.play());
      }
    }
  }

  Future<void> stopCasting({bool resumeLocal = true}) async {
    final wasVod = !(getCurrentState()?.isLive ?? false);
    final vodSourceChanged = _vodSourceChangedWhileCasting;
    _vodSourceChangedWhileCasting = false;
    if (wasVod) await saveProgress();

    final lastPosition = await castHandler.stopCasting();
    unawaited(_sessionBridge.stop());
    final current = getCurrentState();
    if (isMounted() && current != null) {
      onStateChanged(current.copyWith(cast: null));
    }
    final player = getPlayer();
    if (!wasVod) {
      if (resumeLocal) {
        final liveCoordinator = getLiveTvCoordinator();
        if (liveCoordinator != null) {
          unawaited(
            liveCoordinator.resumeCurrentChannel(
              fallbackChannel: current?.live.channel,
              fallbackLink: current?.live.link,
            ),
          );
          return;
        }
        unawaited(player?.play());
      }
      return;
    }
    if (lastPosition > Duration.zero) {
      fallbackManager.resumeAt(lastPosition);
    }
    final needsReopen =
        resumeLocal &&
        player != null &&
        current?.currentStream != null &&
        (vodSourceChanged || player.state.duration <= Duration.zero);
    if (needsReopen) {
      unawaited(
        PlayerEngineConfigurator.openStream(
          player,
          current!.currentStream!,
          play: true,
          start: lastPosition > Duration.zero ? lastPosition : null,
        ),
      );
      return;
    }
    if (lastPosition > Duration.zero) {
      await _seekLocalSafely(lastPosition);
    }
    if (resumeLocal) {
      unawaited(player?.play());
    }
  }

  Future<void> handleExternalStop() async {
    final deviceName = getCurrentState()?.cast?.device.name;
    final wasVod = !(getCurrentState()?.isLive ?? false);
    final vodSourceChanged = _vodSourceChangedWhileCasting;
    _vodSourceChangedWhileCasting = false;
    if (wasVod) await saveProgress();

    final lastPosition = await castHandler.stopCasting(stopReceiverApp: false);
    unawaited(_sessionBridge.stop());
    final current = getCurrentState();
    if (!isMounted() || current == null) return;
    final notice = deviceName != null
        ? ref.read(localizationsProvider).castConnectionLost(deviceName)
        : null;
    onStateChanged(current.copyWith(cast: null, notification: notice));
    final player = getPlayer();
    if (wasVod &&
        vodSourceChanged &&
        player != null &&
        current.currentStream != null) {
      unawaited(
        PlayerEngineConfigurator.openStream(
          player,
          current.currentStream!,
          play: false,
          start: lastPosition > Duration.zero ? lastPosition : null,
        ),
      );
      return;
    }
    if (wasVod && lastPosition > Duration.zero) {
      await _seekLocalSafely(lastPosition);
    }
  }

  Future<void> changeVodSource(
    StreamCandidate candidate, {
    required bool isManual,
  }) async {
    final current = getCurrentState();
    if (current == null || current.cast == null) return;
    final resolvedParams = getResolvedParams();

    try {
      final resolved = await resolver.resolveStream(
        candidate,
        season: resolvedParams.season,
        episode: resolvedParams.episode,
      );
      if (!isMounted()) return;
      if (resolved == null) {
        final message = ref
            .read(localizationsProvider)
            .streamingErrorResolutionFailed;
        onStateChanged(current.copyWith(error: message));
        return;
      }
      if (!resolved.isCastable) {
        await stopCasting(resumeLocal: false);
        final latest = getCurrentState();
        if (isMounted() && latest != null) {
          onStateChanged(
            latest.copyWith(
              notification: ref
                  .read(localizationsProvider)
                  .castUnsupportedSource,
            ),
          );
        }
        await getSourceCoordinator()?.changeSource(
          candidate,
          isManual: isManual,
        );
        return;
      }

      final position = current.cast!.position;
      _vodSourceChangedWhileCasting = true;
      onStateChanged(
        current.copyWith(
          currentStream: resolved,
          isResolving: false,
          error: null,
        ),
      );
      final settings = ref.read(settingsProvider);
      await castHandler.loadStream(
        resolved,
        current.title,
        position,
        isLive: false,
        posterUrl: current.posterUrl,
        season: resolvedParams.season,
        episode: resolvedParams.episode,
        seriesTitle: resolvedParams.type == 'tv' ? current.title : null,
        subtitle: resolvedParams.episodeTitle,
        preferredAudioLanguage: _effectiveAudioLanguage(current, settings),
        activeSubtitleTrack: current.activeSubtitleTrack,
        subtitleStyle: ref.read(localSettingsProvider).subtitleStyle,
      );
    } catch (e, st) {
      AppLogger.warn(
        _logTag,
        'Error switching cast VOD source',
        error: e,
        stackTrace: st,
      );
      final latest = getCurrentState();
      if (isMounted() && latest != null) {
        onStateChanged(
          latest.copyWith(error: ref.read(errorMapperProvider).map(e).message),
        );
      }
    }
  }

  Future<void> changeChannel(Channel channel, StreamLink? link) async {
    final current = getCurrentState();
    if (current == null || current.cast == null) return;
    try {
      final rawUrl = link?.url ?? channel.url;
      final ask = link?.ask ?? channel.link?.ask;
      final url = await ref.read(liveLinkResolverProvider).resolve(rawUrl, ask);
      if (!isMounted()) return;

      if (StreamAddress(url).isRawTs) {
        await stopCasting(resumeLocal: false);
        final latest = getCurrentState();
        if (isMounted() && latest != null) {
          onStateChanged(
            latest.copyWith(
              notification: ref
                  .read(localizationsProvider)
                  .castUnsupportedSource,
            ),
          );
        }
        await getLiveTvCoordinator()?.changeChannel(channel);
        return;
      }

      final providerLabel =
          link?.displayProvider ?? channel.provider ?? 'Live TV';
      final candidate = StreamCandidate(
        kind: StreamSourceKind.live,
        title: channel.name,
        url: url,
        provider: providerLabel,
        metadata: StreamMetadata.empty(),
        isCastable: true,
      );
      final resolved = ResolvedStream(
        url: url,
        provider: providerLabel,
        candidate: candidate,
        isCastable: true,
      );
      getLiveTvCoordinator()?.syncCurrentChannel(channel, link);
      onStateChanged(
        current.copyWith(
          title: channel.name,
          currentStream: resolved,
          live: LivePlayback(channel: channel, link: link),
          isResolving: false,
          error: null,
        ),
      );
      final programme = ref.read(currentProgramProvider(channel));
      await castHandler.loadStream(
        resolved,
        channel.name,
        Duration.zero,
        isLive: true,
        channelLogoUrl: channel.logo,
        subtitle: programme?.name,
      );
    } catch (e, st) {
      AppLogger.warn(
        _logTag,
        'Error switching cast channel',
        error: e,
        stackTrace: st,
      );
      final latest = getCurrentState();
      if (isMounted() && latest != null) {
        onStateChanged(
          latest.copyWith(error: ref.read(errorMapperProvider).map(e).message),
        );
      }
    }
  }

  Future<void> applyExternalSubtitle(ExternalSubtitle subtitle) async {
    final style = ref.read(localSettingsProvider).subtitleStyle;
    await castHandler.applyExternalSubtitle(subtitle, style);
  }

  Future<void> _seekLocalSafely(Duration position) async {
    try {
      await getPlayer()?.seek(position);
    } catch (e, st) {
      AppLogger.warn(
        _logTag,
        'Could not seek local player to cast position',
        error: e,
        stackTrace: st,
      );
    }
  }

  String? _effectiveAudioLanguage(
    CinemaPlayerState current,
    UserSettings settings,
  ) {
    final activeLang = current.activeAudioTrack?.language?.trim();
    if (activeLang != null &&
        activeLang.isNotEmpty &&
        activeLang.toLowerCase() != 'und') {
      return activeLang.split('-').first.toLowerCase();
    }
    final pref = preferredAudioLanguage(settings, isAnime: current.isAnime);
    return pref.isNotEmpty ? pref.toLowerCase() : null;
  }
}
