import 'dart:async';
import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/presentation/theme/breakpoints.dart';
import 'package:cinemuse_app/core/services/system/app_full_screen.dart';
import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:cinemuse_app/features/live_tv/application/live_tv_providers.dart';
import 'package:cinemuse_app/features/live_tv/presentation/widgets/number_input_osd.dart';
import 'package:cinemuse_app/features/video_player/application/episode_name_provider.dart';
import 'package:cinemuse_app/features/video_player/application/player_provider.dart';
import 'package:cinemuse_app/features/video_player/domain/cast_models.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/features/video_player/presentation/helpers/playback_control_actions.dart';
import 'package:cinemuse_app/features/video_player/presentation/helpers/player_channel_input_coordinator.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/cast_bottom_bar.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/overlays/live_tv_channel_drawer.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/overlays/volume_brightness_hud.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/player_control_button.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/player_settings_panel.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/dpad_focusable.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Full-screen remote control shown while casting VOD or Live TV to a Cast
/// receiver, featuring a cinematic blurred backdrop, hero artwork + metadata,
/// and a video-player-style bottom control bar.
class CastRemoteView extends ConsumerStatefulWidget {
  final CinemaPlayerState playerState;
  final PlayerParams params;
  final VoidCallback onBackPressed;
  final VoidCallback? onNextEpisode;

  const CastRemoteView({
    super.key,
    required this.playerState,
    required this.params,
    required this.onBackPressed,
    this.onNextEpisode,
  });

  @override
  ConsumerState<CastRemoteView> createState() => _CastRemoteViewState();
}

class _CastRemoteViewState extends ConsumerState<CastRemoteView>
    with WidgetsBindingObserver {
  final FocusNode _rootFocusNode = FocusNode(debugLabel: 'CastRemoteViewRoot');
  final FocusNode _playPauseFocusNode = FocusNode(
    debugLabel: 'PlayPauseTvButton',
  );
  final FocusNode _seekbarFocusNode = FocusNode(
    debugLabel: 'CastSeekbarFocusNode',
  );
  final FocusNode _castFocusNode = FocusNode(debugLabel: 'CastTopBarButton');
  final FocusNode _backFocusNode = FocusNode(debugLabel: 'CastBackButton');
  final _channelCoordinator = PlayerChannelInputCoordinator();
  PlayerSettingsTab _tracksTab = PlayerSettingsTab.audio;

  double? _volumeHudValue;
  double? _optimisticVolume;
  DateTime? _lastSliderChange;
  Timer? _volumeHudTimer;
  Timer? _volumeDebounceTimer;

  CastPlayback get _cast => widget.playerState.cast!;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didUpdateWidget(CastRemoteView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldCast = oldWidget.playerState.cast;
    final newCast = widget.playerState.cast;
    final recentlyChangedBySlider =
        _lastSliderChange != null &&
        DateTime.now().difference(_lastSliderChange!) <
            const Duration(seconds: 1);
    if (oldCast != null &&
        newCast != null &&
        !recentlyChangedBySlider &&
        _volumeDebounceTimer == null &&
        _optimisticVolume == null &&
        (oldCast.volumeLevel != newCast.volumeLevel ||
            oldCast.isMuted != newCast.isMuted)) {
      _showVolumeHud(newCast.isMuted ? 0.0 : newCast.volumeLevel);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final notifier = ref.read(playerControllerProvider(widget.params).notifier);
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        notifier.setCastAppInBackground(true);
      case AppLifecycleState.resumed:
        notifier.setCastAppInBackground(false);
        unawaited(notifier.reconnectCastIfNeeded());
      case AppLifecycleState.inactive:
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _volumeHudTimer?.cancel();
    _volumeDebounceTimer?.cancel();
    _rootFocusNode.dispose();
    _playPauseFocusNode.dispose();
    _seekbarFocusNode.dispose();
    _castFocusNode.dispose();
    _backFocusNode.dispose();
    super.dispose();
  }

  void _setCastVolume(double level) {
    final next = (level.clamp(0.0, 1.0) * 100).round() / 100.0;
    _lastSliderChange = DateTime.now();
    setState(() => _optimisticVolume = next);
    _volumeDebounceTimer?.cancel();
    _volumeDebounceTimer = Timer(const Duration(milliseconds: 50), () {
      _volumeDebounceTimer = null;
      if (!mounted) return;
      unawaited(
        ref
            .read(playerControllerProvider(widget.params).notifier)
            .setCastVolume(next),
      );
    });
  }

  void _showVolumeHud(double value) {
    setState(() => _volumeHudValue = value.clamp(0.0, 1.0));
    _volumeHudTimer?.cancel();
    _volumeHudTimer = Timer(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      setState(() {
        _volumeHudValue = null;
        _optimisticVolume = null;
      });
    });
  }

  void _stepVolume(double delta) {
    final base = _optimisticVolume ?? (_cast.isMuted ? 0.0 : _cast.volumeLevel);
    final next = ((base + delta).clamp(0.0, 1.0) * 100).round() / 100.0;
    _optimisticVolume = next;
    _showVolumeHud(next);
    _volumeDebounceTimer?.cancel();
    _volumeDebounceTimer = Timer(const Duration(milliseconds: 50), () {
      _volumeDebounceTimer = null;
      if (!mounted) return;
      unawaited(
        ref
            .read(playerControllerProvider(widget.params).notifier)
            .setCastVolume(next),
      );
    });
  }

  void _toggleMuteWithHud() {
    final notifier = ref.read(playerControllerProvider(widget.params).notifier);
    final target = _cast.isMuted ? _cast.volumeLevel : 0.0;
    unawaited(notifier.toggleCastMute());
    _showVolumeHud(target);
  }

  void _closeChannelDrawer() {
    ref.read(liveTvChannelOverlayProvider.notifier).set(false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _rootFocusNode.requestFocus();
    });
  }

  KeyEventResult _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (ref.read(liveTvChannelOverlayProvider)) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;
    final isLive = widget.playerState.isLive;
    final channel = widget.playerState.live.channel;
    final notifier = ref.read(playerControllerProvider(widget.params).notifier);

    if (isLive) {
      final digit = channelDigitFor(key);
      if (digit != null) {
        if (event is KeyDownEvent) {
          _rootFocusNode.requestFocus();
          ref
              .read(channelNumberEntryProvider.notifier)
              .type(
                digit,
                onFound: ref.read(selectedChannelProvider.notifier).select,
              );
        }
        return KeyEventResult.handled;
      }
      if ((key == LogicalKeyboardKey.enter ||
              key == LogicalKeyboardKey.numpadEnter) &&
          ref.read(channelNumberEntryProvider).isNotEmpty) {
        if (event is KeyDownEvent) {
          ref.read(channelNumberEntryProvider.notifier).confirm();
        }
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.escape &&
          ref.read(channelNumberEntryProvider).isNotEmpty) {
        if (event is KeyDownEvent) {
          ref.read(channelNumberEntryProvider.notifier).clear();
        }
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowUp ||
          key == LogicalKeyboardKey.channelUp ||
          key == LogicalKeyboardKey.pageUp) {
        if (event is KeyDownEvent) {
          _channelCoordinator.zapPreviousChannel(
            ref: ref,
            currentChannel: channel,
          );
        }
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowDown ||
          key == LogicalKeyboardKey.channelDown ||
          key == LogicalKeyboardKey.pageDown) {
        if (event is KeyDownEvent) {
          _channelCoordinator.zapNextChannel(ref: ref, currentChannel: channel);
        }
        return KeyEventResult.handled;
      }
    }

    if (key == LogicalKeyboardKey.mediaPlayPause ||
        key == LogicalKeyboardKey.mediaPlay ||
        key == LogicalKeyboardKey.mediaPause ||
        key == LogicalKeyboardKey.space) {
      if (event is KeyDownEvent && !_cast.isConnecting) {
        _cast.isPlaying ? notifier.pause() : notifier.play();
      }
      return KeyEventResult.handled;
    }

    if (!isLive && key == LogicalKeyboardKey.mediaFastForward) {
      notifier.seek(
        _clampToRemote(_cast.position + const Duration(seconds: 10)),
      );
      return KeyEventResult.handled;
    }
    if (!isLive && key == LogicalKeyboardKey.mediaRewind) {
      notifier.seek(
        _clampToRemote(_cast.position - const Duration(seconds: 10)),
      );
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.add ||
        key == LogicalKeyboardKey.equal ||
        key == LogicalKeyboardKey.numpadAdd) {
      _stepVolume(0.05);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.minus ||
        key == LogicalKeyboardKey.numpadSubtract) {
      _stepVolume(-0.05);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.keyM) {
      if (event is KeyDownEvent) {
        _toggleMuteWithHud();
      }
      return KeyEventResult.handled;
    }

    if (PlatformInfo.hasWindowControls &&
        (key == LogicalKeyboardKey.keyF || key == LogicalKeyboardKey.f11)) {
      if (event is KeyDownEvent) {
        ref.read(appFullScreenProvider.notifier).toggle();
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.keyQ) {
      if (event is KeyDownEvent) {
        widget.onBackPressed();
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.gameButtonB ||
        key == LogicalKeyboardKey.goBack) {
      if (event is KeyDownEvent) {
        if (PlatformInfo.hasWindowControls && ref.read(appFullScreenProvider)) {
          ref.read(appFullScreenProvider.notifier).toggle();
        } else {
          widget.onBackPressed();
        }
      }
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  Duration _clampToRemote(Duration target) {
    if (target < Duration.zero) return Duration.zero;
    final end = _cast.duration;
    return end > Duration.zero && target > end ? end : target;
  }

  void _openSettings(PlayerSettingsKind kind) {
    unawaited(
      PlayerSettingsPanel.show(
        context,
        widget.playerState,
        widget.params,
        kind: kind,
        initialTab: _tracksTab,
        onTabChanged: (tab) => _tracksTab = tab,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final notifier = ref.read(playerControllerProvider(widget.params).notifier);
    final l10n = AppLocalizations.of(context)!;
    final isCompact = Breakpoints.isCompact(context);
    final isFullscreen = ref.watch(appFullScreenProvider);
    final cast = _cast;
    final isLive = widget.playerState.isLive;
    final channel = widget.playerState.live.channel;
    final currentProgram = isLive && channel != null
        ? ref.watch(currentProgramProvider(channel))
        : null;
    final tmdbId =
        !isLive &&
            widget.params.type == 'tv' &&
            widget.params.season != null &&
            widget.params.episode != null
        ? int.tryParse(widget.params.queryId)
        : null;
    final episodeItem = tmdbId != null
        ? ref
              .watch(
                episodeItemProvider((
                  tmdbId: tmdbId,
                  season: widget.params.season!,
                  episode: widget.params.episode!,
                )),
              )
              .value
        : null;
    final paramEpisodeTitle = widget.params.episodeTitle?.trim();
    final episodeName =
        (paramEpisodeTitle != null && paramEpisodeTitle.isNotEmpty)
        ? paramEpisodeTitle
        : episodeItem?.name?.trim();
    final rawSynopsis = isLive
        ? currentProgram?.description?.trim()
        : ((episodeItem?.overview?.trim().isNotEmpty ?? false)
              ? episodeItem!.overview!.trim()
              : widget.playerState.overview?.trim());
    final synopsis = (rawSynopsis == null || rawSynopsis.isEmpty)
        ? null
        : rawSynopsis;
    final programTimeRange = isLive ? currentProgram?.timeRange : null;
    final statusText = cast.isConnecting
        ? l10n.castConnecting(cast.device.name)
        : l10n.castCastingTo(cast.device.name);
    final backdropUrl = isLive
        ? channel?.logo
        : (widget.playerState.backdropUrl ?? widget.playerState.posterUrl);
    final artworkUrl = isLive ? channel?.logo : widget.playerState.posterUrl;
    final providerBadge = isLive
        ? null
        : widget.playerState.currentStream?.provider;

    final statusPill = _CastStatusPill(
      statusText: statusText,
      isConnecting: cast.isConnecting,
      onTap: () => _openSettings(PlayerSettingsKind.cast),
    );

    final desktopActions = PlaybackControlActions(
      onTogglePlayPause: () =>
          cast.isPlaying ? notifier.pause() : notifier.play(),
      onSkip: (forward) => notifier.seek(
        _clampToRemote(
          cast.position +
              (forward
                  ? const Duration(seconds: 10)
                  : const Duration(seconds: -10)),
        ),
      ),
      onToggleMute: notifier.toggleCastMute,
      volume: _optimisticVolume ?? cast.volumeLevel,
      isMuted: _optimisticVolume != null
          ? _optimisticVolume! <= 0
          : cast.isMuted,
      onVolumeChanged: _setCastVolume,
      isFullscreen: isFullscreen,
      onToggleFullscreen: PlatformInfo.hasWindowControls
          ? () => ref.read(appFullScreenProvider.notifier).toggle()
          : null,
      onNextEpisode: widget.onNextEpisode,
      onSettingsPressed: _openSettings,
      playPauseFocusNode: _playPauseFocusNode,
      seekbarFocusNode: isLive ? null : _seekbarFocusNode,
      upFallbackFocusNode: _backFocusNode,
      isLive: isLive,
      onPreviousChannel: () => _channelCoordinator.zapPreviousChannel(
        ref: ref,
        currentChannel: channel,
      ),
      onNextChannel: () =>
          _channelCoordinator.zapNextChannel(ref: ref, currentChannel: channel),
      onOpenChannelGuide: isLive
          ? () => ref.read(liveTvChannelOverlayProvider.notifier).set(true)
          : null,
    );

    final isOverlayOpen = ref.watch(liveTvChannelOverlayProvider);

    return Focus(
      focusNode: _rootFocusNode,
      autofocus: true,
      canRequestFocus: !isOverlayOpen,
      onKeyEvent: (node, event) => _handleKeyEvent(event),
      child: Scaffold(
        backgroundColor: AppTheme.primary,
        body: Listener(
          onPointerSignal: (signal) {
            if (!isOverlayOpen &&
                signal is PointerScrollEvent &&
                signal.scrollDelta.dy != 0) {
              _stepVolume(signal.scrollDelta.dy < 0 ? 0.05 : -0.05);
            }
          },
          child: Stack(
            children: [
              Positioned.fill(
                child: _CastBackdrop(imageUrl: backdropUrl, isLive: isLive),
              ),
              ExcludeFocus(
                excluding: isOverlayOpen,
                child: SafeArea(
                  child: Column(
                    children: [
                      _CastTopBar(
                        isCompact: isCompact,
                        onBackPressed: widget.onBackPressed,
                        backFocusNode: _backFocusNode,
                        backTooltip: l10n.commonGoBack,
                        center: isCompact ? null : statusPill,
                        onCastPressed: isCompact
                            ? null
                            : () => _openSettings(PlayerSettingsKind.cast),
                        castFocusNode: _castFocusNode,
                        onMoveDown: () {
                          if (_seekbarFocusNode.context != null) {
                            _seekbarFocusNode.requestFocus();
                          } else if (_playPauseFocusNode.context != null) {
                            _playPauseFocusNode.requestFocus();
                          }
                        },
                        castTooltip: l10n.castConnectDevice,
                      ),
                      Expanded(
                        child: Center(
                          child: isCompact
                              ? SingleChildScrollView(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 16,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _CastHeroArtwork(
                                        isLive: isLive,
                                        isCompact: true,
                                        imageUrl: artworkUrl,
                                      ),
                                      const SizedBox(height: 20),
                                      _CastHeroMetadata(
                                        title: widget.playerState.title,
                                        isLive: isLive,
                                        isCompact: true,
                                        programName: currentProgram?.name,
                                        programTimeRange: programTimeRange,
                                        episodeName: episodeName,
                                        synopsis: synopsis,
                                        providerBadge: providerBadge,
                                        params: widget.params,
                                      ),
                                      const SizedBox(height: 20),
                                      statusPill,
                                    ],
                                  ),
                                )
                              : SingleChildScrollView(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 40,
                                    vertical: 16,
                                  ),
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 880,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        _CastHeroArtwork(
                                          isLive: isLive,
                                          isCompact: false,
                                          imageUrl: artworkUrl,
                                        ),
                                        const SizedBox(width: 40),
                                        Flexible(
                                          child: _CastHeroMetadata(
                                            title: widget.playerState.title,
                                            isLive: isLive,
                                            isCompact: false,
                                            programName: currentProgram?.name,
                                            programTimeRange: programTimeRange,
                                            episodeName: episodeName,
                                            synopsis: synopsis,
                                            providerBadge: providerBadge,
                                            params: widget.params,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                        ),
                      ),
                      CastBottomBar(
                        playerState: widget.playerState,
                        cast: cast,
                        isLive: isLive,
                        desktopActions: desktopActions,
                        seekbarFocusNode: isLive ? null : _seekbarFocusNode,
                        seekbarUpFocusNode: isCompact ? null : _backFocusNode,
                        onSeek: notifier.seek,
                        onTogglePlayPause: () =>
                            cast.isPlaying ? notifier.pause() : notifier.play(),
                        onSkipBackward: () => notifier.seek(
                          _clampToRemote(
                            cast.position - const Duration(seconds: 10),
                          ),
                        ),
                        onSkipForward: () => notifier.seek(
                          _clampToRemote(
                            cast.position + const Duration(seconds: 10),
                          ),
                        ),
                        onPreviousChannel: () =>
                            _channelCoordinator.zapPreviousChannel(
                              ref: ref,
                              currentChannel: channel,
                            ),
                        onNextChannel: () => _channelCoordinator.zapNextChannel(
                          ref: ref,
                          currentChannel: channel,
                        ),
                        onOpenChannelList: () => ref
                            .read(liveTvChannelOverlayProvider.notifier)
                            .set(true),
                        onOpenSources: () =>
                            _openSettings(PlayerSettingsKind.source),
                        onOpenTracks: () =>
                            _openSettings(PlayerSettingsKind.tracks),
                      ),
                    ],
                  ),
                ),
              ),
              if (isLive)
                Consumer(
                  builder: (context, ref, _) {
                    final buffer = ref.watch(channelNumberEntryProvider);
                    return buffer.isEmpty
                        ? const SizedBox.shrink()
                        : NumberInputOsd(buffer: buffer);
                  },
                ),
              if (_volumeHudValue case final volume?)
                Positioned(
                  top: isCompact ? 0 : 44,
                  left: 0,
                  right: 0,
                  child: VolumeBrightnessHud(volume: volume),
                ),
              if (isLive) LiveTvChannelDrawer(onClose: _closeChannelDrawer),
            ],
          ),
        ),
      ),
    );
  }
}

class _CastBackdrop extends StatelessWidget {
  final String? imageUrl;
  final bool isLive;

  const _CastBackdrop({required this.imageUrl, required this.isLive});

  @override
  Widget build(BuildContext context) {
    final hasImage = imageUrl != null && imageUrl!.isNotEmpty;

    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppTheme.primary),
        if (hasImage)
          Opacity(
            opacity: isLive ? 0.22 : 0.42,
            child: ClipRect(
              child: Transform.scale(
                scale: 1.12,
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                  child: CachedNetworkImage(
                    imageUrl: imageUrl!,
                    fit: BoxFit.cover,
                    errorWidget: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(-0.2, -0.15),
              radius: 0.95,
              colors: [
                (isLive ? AppTheme.badgeAudio : AppTheme.accent).withValues(
                  alpha: isLive ? 0.24 : 0.16,
                ),
                Colors.transparent,
              ],
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [0.0, 0.5, 1.0],
              colors: [
                AppTheme.primary.withValues(alpha: 0.65),
                AppTheme.primary.withValues(alpha: 0.55),
                AppTheme.primary.withValues(alpha: 0.94),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CastTopBar extends StatelessWidget {
  final bool isCompact;
  final VoidCallback onBackPressed;
  final FocusNode? backFocusNode;
  final String? backTooltip;
  final Widget? center;
  final VoidCallback? onCastPressed;
  final FocusNode? castFocusNode;
  final VoidCallback? onMoveDown;
  final String? castTooltip;

  const _CastTopBar({
    required this.isCompact,
    required this.onBackPressed,
    this.backFocusNode,
    this.backTooltip,
    this.center,
    this.onCastPressed,
    this.castFocusNode,
    this.onMoveDown,
    this.castTooltip,
  });

  @override
  Widget build(BuildContext context) {
    final onCast = onCastPressed;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 16 : 24,
        vertical: 12,
      ),
      child: Row(
        children: [
          PlayerControlButton(
            icon: Icons.arrow_back_rounded,
            tooltip: backTooltip ?? '',
            focusNode: backFocusNode,
            onKeyEvent: (node, event) {
              if (event is! KeyDownEvent) return KeyEventResult.ignored;
              if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
                onMoveDown?.call();
                return KeyEventResult.handled;
              }
              if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
                if (onCast != null) castFocusNode?.requestFocus();
                return KeyEventResult.handled;
              }
              if (event.logicalKey == LogicalKeyboardKey.arrowUp ||
                  event.logicalKey == LogicalKeyboardKey.arrowLeft) {
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            },
            onTap: onBackPressed,
          ),
          if (center != null) ...[
            const SizedBox(width: 12),
            Expanded(child: Center(child: center)),
            if (onCast != null)
              PlayerControlButton(
                icon: Icons.cast_connected_rounded,
                iconColor: AppTheme.accent,
                tooltip: castTooltip ?? '',
                focusNode: castFocusNode,
                onKeyEvent: (node, event) {
                  if (event is! KeyDownEvent) return KeyEventResult.ignored;
                  if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
                    onMoveDown?.call();
                    return KeyEventResult.handled;
                  }
                  if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
                    backFocusNode?.requestFocus();
                    return KeyEventResult.handled;
                  }
                  if (event.logicalKey == LogicalKeyboardKey.arrowUp ||
                      event.logicalKey == LogicalKeyboardKey.arrowRight) {
                    return KeyEventResult.handled;
                  }
                  return KeyEventResult.ignored;
                },
                onTap: onCast,
              )
            else
              const SizedBox(width: 40),
          ],
        ],
      ),
    );
  }
}

class _CastStatusPill extends StatelessWidget {
  final String statusText;
  final bool isConnecting;
  final VoidCallback onTap;

  const _CastStatusPill({
    required this.statusText,
    required this.isConnecting,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return DpadFocusable(
      onTap: onTap,
      scale: 1.04,
      borderRadius: AppTheme.radiusFull,
      builder: (context, isFocused, isHovered, _) {
        final active = isFocused || isHovered;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: active
                ? AppTheme.accent.withValues(alpha: 0.18)
                : AppTheme.glass.withValues(alpha: 0.72),
            borderRadius: AppTheme.radiusFull,
            border: Border.all(
              color: active
                  ? AppTheme.accentSelectedBorder
                  : AppTheme.border.withValues(alpha: 0.14),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isConnecting ? AppTheme.textMuted : AppTheme.accent,
                  boxShadow: isConnecting
                      ? null
                      : [
                          BoxShadow(
                            color: AppTheme.accent.withValues(alpha: 0.7),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                        ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.cast_connected_rounded,
                size: 15,
                color: AppTheme.accent,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  statusText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: AppTheme.textMuted,
              ),
            ],
          ),
        );
      },
      child: const SizedBox.shrink(),
    );
  }
}

class _CastHeroArtwork extends StatelessWidget {
  final bool isLive;
  final bool isCompact;
  final String? imageUrl;

  const _CastHeroArtwork({
    required this.isLive,
    required this.isCompact,
    this.imageUrl,
  });

  @override
  Widget build(BuildContext context) {
    final width = isLive
        ? (isCompact ? 200.0 : 240.0)
        : (isCompact ? 168.0 : 200.0);
    final height = isLive
        ? (isCompact ? 128.0 : 156.0)
        : (isCompact ? 252.0 : 300.0);

    final fallback = Icon(
      isLive ? Icons.live_tv_rounded : Icons.movie_rounded,
      size: isLive ? 56 : 64,
      color: AppTheme.borderSubtle,
    );

    return Container(
      width: width,
      height: height,
      padding: isLive ? const EdgeInsets.all(24) : EdgeInsets.zero,
      decoration: BoxDecoration(
        color: isLive
            ? AppTheme.glass.withValues(alpha: 0.65)
            : AppTheme.surfaceOverlay,
        borderRadius: AppTheme.radiusMd,
        border: Border.all(color: AppTheme.border.withValues(alpha: 0.15)),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.scrim.withValues(alpha: 0.5),
            blurRadius: 32,
            offset: const Offset(0, 16),
          ),
          BoxShadow(
            color: AppTheme.accentGlow.withValues(alpha: 0.22),
            blurRadius: 48,
            spreadRadius: 1,
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: (imageUrl != null && imageUrl!.isNotEmpty)
          ? CachedNetworkImage(
              imageUrl: imageUrl!,
              fit: isLive ? BoxFit.contain : BoxFit.cover,
              errorWidget: (_, _, _) => fallback,
            )
          : fallback,
    );
  }
}

class _CastHeroMetadata extends StatelessWidget {
  final String title;
  final bool isLive;
  final bool isCompact;
  final String? programName;
  final String? programTimeRange;
  final String? episodeName;
  final String? synopsis;
  final String? providerBadge;
  final PlayerParams params;

  const _CastHeroMetadata({
    required this.title,
    required this.isLive,
    required this.isCompact,
    this.programName,
    this.programTimeRange,
    this.episodeName,
    this.synopsis,
    this.providerBadge,
    required this.params,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final align = isCompact
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start;
    final textAlign = isCompact ? TextAlign.center : TextAlign.start;
    final hasSeasonEpisode =
        !isLive &&
        params.type == 'tv' &&
        params.season != null &&
        params.episode != null;
    final episodeSubtitle =
        hasSeasonEpisode &&
            episodeName != null &&
            episodeName!.isNotEmpty &&
            episodeName != title
        ? episodeName
        : null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: align,
      children: [
        if (isLive) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.favorites.withValues(alpha: 0.2),
              borderRadius: AppTheme.radiusFull,
              border: Border.all(
                color: AppTheme.favorites.withValues(alpha: 0.8),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.favorites,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  l10n.liveTvLive.toUpperCase(),
                  style: const TextStyle(
                    color: AppTheme.favorites,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ] else if (hasSeasonEpisode) ...[
          Text(
            l10n
                .castSeasonEpisode(params.season!, params.episode!)
                .toUpperCase(),
            textAlign: textAlign,
            style: const TextStyle(
              color: AppTheme.accent,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
        ],
        Text(
          title,
          textAlign: textAlign,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: isCompact
              ? DesktopTypography.heroTitleCompact
              : DesktopTypography.heroTitleCompact.copyWith(fontSize: 32),
        ),
        if (isLive && programName != null && programName!.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            programName!,
            textAlign: textAlign,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (programTimeRange != null && programTimeRange!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.schedule_rounded,
                  size: 13,
                  color: AppTheme.textMuted,
                ),
                const SizedBox(width: 5),
                Text(
                  programTimeRange!,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ] else if (episodeSubtitle != null) ...[
          const SizedBox(height: 8),
          Text(
            episodeSubtitle,
            textAlign: textAlign,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
        if (synopsis != null && synopsis!.isNotEmpty) ...[
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: isCompact ? 340 : 520),
            child: Text(
              synopsis!,
              textAlign: textAlign,
              maxLines: isCompact ? 3 : 4,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppTheme.textMuted,
                fontSize: isCompact ? 13 : 14,
                height: 1.45,
              ),
            ),
          ),
        ],
        if (providerBadge != null && providerBadge!.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.glass.withValues(alpha: 0.65),
              borderRadius: AppTheme.radiusSm,
              border: Border.all(color: AppTheme.borderSubtle),
            ),
            child: Text(
              providerBadge!,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
