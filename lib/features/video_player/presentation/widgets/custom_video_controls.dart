import 'dart:async';

import 'package:cinemuse_app/core/services/system/app_full_screen.dart';
import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:cinemuse_app/features/live_tv/application/live_tv_providers.dart';
import 'package:cinemuse_app/features/live_tv/domain/channel_model.dart';
import 'package:cinemuse_app/features/live_tv/presentation/widgets/number_input_osd.dart';
import 'package:cinemuse_app/features/video_player/application/player_provider.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/features/video_player/presentation/helpers/controls_gesture_coordinator.dart';
import 'package:cinemuse_app/features/video_player/presentation/helpers/controls_key_handler.dart';
import 'package:cinemuse_app/features/video_player/presentation/helpers/playback_control_actions.dart';
import 'package:cinemuse_app/features/video_player/presentation/helpers/player_channel_input_coordinator.dart';
import 'package:cinemuse_app/features/video_player/presentation/helpers/player_layout_mode.dart';
import 'package:cinemuse_app/features/video_player/presentation/helpers/player_seek_coordinator.dart';
import 'package:cinemuse_app/features/video_player/presentation/helpers/player_window_coordinator.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/buffering_indicator.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/next_episode_overlay.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/overlays/live_tv_channel_drawer.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/overlays/seek_feedback_hud.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/overlays/volume_brightness_hud.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/play_pause_overlay.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/player_settings_panel.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/video_bottom_bar.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/video_top_bar.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit_video/media_kit_video.dart';

class CustomVideoControls extends ConsumerStatefulWidget {
  final VideoState videoState;
  final CinemaPlayerState playerState;
  final PlayerParams params;

  /// Opens a settings panel; done once it is closed.
  final Future<void> Function(PlayerSettingsKind kind) onSettingsPressed;
  final VoidCallback? onBackPressed;

  /// Plays the next episode; told whether the player is in full screen.
  final ValueChanged<bool>? onNextEpisode;

  /// Asked once the video shows: true when it goes back in full screen
  /// (the episode before was playing in full screen).
  final bool Function()? takeFullscreenResume;
  final Channel? channel;
  final bool isLive;

  /// What a typed channel number does: by default the player switches to the
  /// channel; the Live TV mini-player passes the channel list's own.
  final ValueChanged<Channel>? onChannelNumberFound;

  /// Renders the compact Live TV mini-player overlay: tapping toggles
  /// visibility, no seekbar/Stop/touch seek buttons, and focus stays out of
  /// the channel list.
  final bool isMiniPlayer;

  /// Opens the full-screen player route from the mini-player's fullscreen
  /// button or fullscreen shortcut instead of media_kit's internal route.
  final VoidCallback? onExpand;

  const CustomVideoControls({
    super.key,
    required this.videoState,
    required this.playerState,
    required this.params,
    required this.onSettingsPressed,
    this.onBackPressed,
    this.onNextEpisode,
    this.takeFullscreenResume,
    this.channel,
    this.isLive = false,
    this.onChannelNumberFound,
    this.isMiniPlayer = false,
    this.onExpand,
  });

  @override
  ConsumerState<CustomVideoControls> createState() =>
      _CustomVideoControlsState();
}

class _CustomVideoControlsState extends ConsumerState<CustomVideoControls> {
  final FocusNode _rootFocusNode = FocusNode(
    debugLabel: 'CustomVideoControlsRoot',
  );
  final FocusNode _playPauseFocusNode = FocusNode(
    debugLabel: 'PlayPauseTvButton',
  );
  final FocusNode _seekbarFocusNode = FocusNode(debugLabel: 'SeekbarFocusNode');
  final FocusNode _channelListFocusNode = FocusNode(
    debugLabel: 'ChannelListTvButton',
  );
  final FocusNode _backFocusNode = FocusNode(debugLabel: 'BackTvButton');
  final FocusNode _castFocusNode = FocusNode(debugLabel: 'CastTvButton');

  bool _visible = true;
  Timer? _hideTimer;
  Timer? _volumeHudTimer;
  double? _volumeHudValue;
  double _lastVolume = 100.0;
  bool _isFullScreen = false;

  final ControlsKeyHandler _keyHandler = ControlsKeyHandler();
  final PlayerChannelInputCoordinator _channelCoordinator =
      PlayerChannelInputCoordinator();
  final ControlsGestureCoordinator _gestureCoordinator =
      ControlsGestureCoordinator();
  final PlayerSeekCoordinator _seekCoordinator = PlayerSeekCoordinator();

  bool get _canShowCast =>
      PlatformInfo.supportsCast &&
      (widget.playerState.currentStream?.isCastable ?? false);

  bool get _supportsDesktopVolume =>
      !widget.isMiniPlayer &&
      !PlayerLayoutMode.isTouchPlatform &&
      !PlatformInfo.isTV;

  @override
  void initState() {
    super.initState();
    _startHideTimer();
    _isFullScreen = PlayerWindowCoordinator.isFullscreenSafe(widget.videoState);
    FocusManager.instance.addListener(_onGlobalFocusChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncFocusForVisibility();
      // The full screen page's own controls are already in full screen.
      if (!_isFullScreen && (widget.takeFullscreenResume?.call() ?? false)) {
        unawaited(_resumeFullscreen());
      }
    });
  }

  Future<void> _resumeFullscreen() async {
    await PlayerWindowCoordinator.resumeFullscreen(widget.videoState);
    if (mounted) setState(() => _isFullScreen = true);
  }

  /// The next episode, told whether this player is in full screen now.
  VoidCallback? get _onNextEpisode {
    final onNext = widget.onNextEpisode;
    if (onNext == null) return null;
    return () =>
        onNext(PlayerWindowCoordinator.isFullscreenSafe(widget.videoState));
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_onGlobalFocusChanged);
    _hideTimer?.cancel();
    _volumeHudTimer?.cancel();
    _seekCoordinator.dispose();
    _rootFocusNode.dispose();
    _playPauseFocusNode.dispose();
    _seekbarFocusNode.dispose();
    _channelListFocusNode.dispose();
    _backFocusNode.dispose();
    _castFocusNode.dispose();
    super.dispose();
  }

  void _onGlobalFocusChanged() {
    if (!mounted || !_visible) return;
    final primary = FocusManager.instance.primaryFocus;
    if (primary != null &&
        (primary == _rootFocusNode ||
            primary.ancestors.contains(_rootFocusNode))) {
      _startHideTimer();
    }
  }

  FocusNode get _preferredFocusNode =>
      (_visible && _playPauseFocusNode.context != null)
      ? _playPauseFocusNode
      : _rootFocusNode;

  void _syncFocusForVisibility() {
    if (widget.isMiniPlayer) return;
    final targetNode = _preferredFocusNode;
    targetNode.requestFocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _preferredFocusNode.requestFocus();
    });
  }

  void _startHideTimer() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 4), () {
      if (mounted &&
          !_seekCoordinator.dragging &&
          !ref.read(liveTvChannelOverlayProvider) &&
          widget.playerState.controller.player.state.playing) {
        _hideControls();
      }
    });
  }

  void _showControls() {
    final wasHidden = !_visible;
    if (wasHidden) {
      setState(() => _visible = true);
    }
    _startHideTimer();
    if (wasHidden) {
      _syncFocusForVisibility();
    }
  }

  void _hideControls() {
    if (_visible) {
      setState(() => _visible = false);
      _hideTimer?.cancel();
      _syncFocusForVisibility();
    }
  }

  void _togglePlayPause() {
    final notifier = ref.read(playerControllerProvider(widget.params).notifier);
    final player = widget.playerState.controller.player;

    if (player.state.playing) {
      notifier.pause();
    } else {
      notifier.play();
    }
    _showControls();
  }

  void _showVolumeHud(double normalized) {
    setState(() => _volumeHudValue = normalized.clamp(0.0, 1.0));
    _volumeHudTimer?.cancel();
    _volumeHudTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _volumeHudValue = null);
    });
  }

  void _setVolume(double normalized) {
    final clamped = normalized.clamp(0.0, 1.0);
    final raw = clamped * 100.0;
    if (raw > 0) _lastVolume = raw;
    widget.playerState.controller.player.setVolume(raw);
  }

  void _stepVolume(double delta) {
    final current = widget.playerState.controller.player.state.volume / 100.0;
    final next = ((current + delta).clamp(0.0, 1.0) * 100).round() / 100.0;
    _setVolume(next);
    _showVolumeHud(next);
  }

  void _toggleMute({bool showHud = false}) {
    final player = widget.playerState.controller.player;
    final currentVolume = player.state.volume;
    final double target;

    if (currentVolume > 0) {
      _lastVolume = currentVolume;
      target = 0;
    } else {
      target = _lastVolume > 0 ? _lastVolume : 100;
    }
    player.setVolume(target);
    if (showHud) {
      _showVolumeHud(target / 100.0);
    } else {
      _showControls();
    }
  }

  /// The player's own full screen does nothing where the app already fills
  /// the screen: on a TV, and in the app's full screen on a computer.
  bool _hasOwnFullscreen(bool appFullScreen) =>
      !PlatformInfo.isTV && !appFullScreen;

  Future<void> _toggleFullscreen() async {
    if (widget.onExpand != null) {
      widget.onExpand!();
      return;
    }
    // Leaving always works, even if the app went full screen meanwhile.
    if (!_isFullScreen && !_hasOwnFullscreen(ref.read(appFullScreenProvider))) {
      return;
    }
    final isNowFullscreen = await PlayerWindowCoordinator.toggleFullscreen(
      widget.videoState,
    );
    if (mounted) setState(() => _isFullScreen = isNowFullscreen);
  }

  /// F11: leaves the player's own full screen if it is on, otherwise the
  /// whole app goes in or out of full screen.
  void _toggleAppFullScreen() {
    if (_isFullScreen || !PlatformInfo.isDesktop) {
      _toggleFullscreen();
    } else {
      ref.read(appFullScreenProvider.notifier).toggle();
    }
  }

  Future<void> _handleBack() async {
    await PlayerWindowCoordinator.handleBack(
      videoState: widget.videoState,
      onBackPressed: widget.onBackPressed,
    );
    if (mounted) setState(() => _isFullScreen = false);
  }

  void _zapNextChannel() => _channelCoordinator.zapNextChannel(
    ref: ref,
    currentChannel: widget.channel,
  );

  void _zapPreviousChannel() => _channelCoordinator.zapPreviousChannel(
    ref: ref,
    currentChannel: widget.channel,
  );

  void _typeChannelDigit(String digit) => ref
      .read(channelNumberEntryProvider.notifier)
      .type(
        digit,
        onFound:
            widget.onChannelNumberFound ??
            ref.read(selectedChannelProvider.notifier).select,
      );

  void _confirmChannelNumber() =>
      ref.read(channelNumberEntryProvider.notifier).confirm();

  KeyEventResult _handleKeyEvent(KeyEvent event) {
    final isLive = widget.isLive || widget.params.type == 'livetv';
    return _keyHandler.handleKeyEvent(
      event: event,
      isLive: isLive,
      isOverlayOpen: ref.read(liveTvChannelOverlayProvider),
      isVisible: _visible,
      isFullscreen: PlayerWindowCoordinator.isFullscreenSafe(widget.videoState),
      numberBuffer: ref.read(channelNumberEntryProvider),
      onTogglePlayPause: _togglePlayPause,
      onSkip: _performRealSkip,
      onToggleMute: () => _toggleMute(showHud: _supportsDesktopVolume),
      onStepVolume: _supportsDesktopVolume ? _stepVolume : null,
      onToggleFullscreen: _toggleFullscreen,
      onToggleAppFullScreen: _toggleAppFullScreen,
      onBack: _handleBack,
      onShowControls: _showControls,
      onHideControls: _hideControls,
      onFocusPlayPause: () => _preferredFocusNode.requestFocus(),
      onHover: _showControls,
      onNumberInput: _typeChannelDigit,
      onConfirmNumber: _confirmChannelNumber,
      onZapNextChannel: _zapNextChannel,
      onZapPreviousChannel: _zapPreviousChannel,
    );
  }

  void _openChannelOverlay() =>
      ref.read(liveTvChannelOverlayProvider.notifier).set(true);

  void _performRealSkip(bool forward, {bool showControls = true}) {
    _seekCoordinator.performRealSkip(
      player: widget.playerState.controller.player,
      onSeek: (target) => ref
          .read(playerControllerProvider(widget.params).notifier)
          .seek(target),
      forward: forward,
      onUpdate: () {
        if (mounted) setState(() {});
      },
      onHover: _showControls,
      showControls: showControls,
    );
  }

  void _onSeekStart(double value) => _seekCoordinator.onSeekStart(
    value: value,
    onCancelHideTimer: () => _hideTimer?.cancel(),
    onUpdate: () => mounted ? setState(() {}) : null,
  );

  void _onSeekEnd(double value) => _seekCoordinator.onSeekEnd(
    value: value,
    onSeek: (target) =>
        ref.read(playerControllerProvider(widget.params).notifier).seek(target),
    onStartHideTimer: _startHideTimer,
    onUpdate: () => mounted ? setState(() {}) : null,
  );

  void _onSeekChanged(double value) => _seekCoordinator.onSeekChanged(
    value: value,
    onUpdate: () => mounted ? setState(() {}) : null,
  );

  void _focusBelowTopBar() {
    if (_seekbarFocusNode.context != null) {
      _seekbarFocusNode.requestFocus();
    } else {
      _preferredFocusNode.requestFocus();
    }
  }

  Widget _buildTopBar(bool isLive) {
    final isDesktopNonFullscreen =
        !_isFullScreen &&
        !ref.watch(appFullScreenProvider) &&
        PlatformInfo.hasWindowControls;
    final canGoBack = widget.onBackPressed != null || _isFullScreen;
    final canShowCast = _canShowCast;

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: ExcludeFocus(
        excluding: !_visible,
        child: VideoTopBar(
          playerState: widget.playerState,
          params: widget.params,
          channel: isLive ? widget.channel : null,
          isLive: isLive,
          onBackPressed: canGoBack ? _handleBack : null,
          backFocusNode: _backFocusNode,
          onCastPressed: canShowCast
              ? () => unawaited(_openSettings(PlayerSettingsKind.cast))
              : null,
          isCasting: widget.playerState.isCasting,
          castFocusNode: _castFocusNode,
          onMoveDown: widget.isMiniPlayer ? null : _focusBelowTopBar,
          onCastInteraction: _startHideTimer,
          isDraggable: isDesktopNonFullscreen,
          compact: widget.isMiniPlayer,
        ),
      ),
    );
  }

  Future<void> _openSettings(PlayerSettingsKind kind) async {
    // The panel covers the bar: the controls step aside until it
    // closes, then the keys come back to the player.
    _hideTimer?.cancel();
    setState(() => _visible = false);
    await widget.onSettingsPressed(kind);
    if (mounted) _syncFocusForVisibility();
  }

  Widget _buildBottomBar(bool isLive) {
    final actions = PlaybackControlActions(
      onTogglePlayPause: _togglePlayPause,
      onSkip: _performRealSkip,
      onToggleMute: _toggleMute,
      onVolumeChanged: _setVolume,
      controlsVisible: _visible,
      isFullscreen: _isFullScreen,
      onToggleFullscreen:
          widget.onExpand ??
          (_isFullScreen || _hasOwnFullscreen(ref.watch(appFullScreenProvider))
              ? _toggleFullscreen
              : null),
      onNextEpisode: _onNextEpisode,
      onSettingsPressed: (kind) => unawaited(_openSettings(kind)),
      playPauseFocusNode: _playPauseFocusNode,
      seekbarFocusNode: _seekbarFocusNode,
      upFallbackFocusNode: _backFocusNode,
      isLive: isLive,
      onPreviousChannel: _zapPreviousChannel,
      onNextChannel: _zapNextChannel,
      onOpenChannelGuide: isLive && !widget.isMiniPlayer
          ? _openChannelOverlay
          : null,
      channelListFocusNode: _channelListFocusNode,
      onResetHideTimer: _startHideTimer,
    );

    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: ExcludeFocus(
        excluding: !_visible,
        child: VideoBottomBar(
          playerState: widget.playerState,
          virtualPosition: _seekCoordinator.virtualPosition,
          dragging: _seekCoordinator.dragging,
          onChangeStart: _onSeekStart,
          onChangeEnd: _onSeekEnd,
          onChanged: _onSeekChanged,
          actions: actions,
          seekbarUpFocusNode: _backFocusNode,
          compact: widget.isMiniPlayer,
        ),
      ),
    );
  }

  void _closeChannelOverlay() {
    ref.read(liveTvChannelOverlayProvider.notifier).set(false);
    _showControls();
    // The buttons can't take the focus while the open list shuts them out:
    // only after the next frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _channelListFocusNode.requestFocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final player = widget.playerState.controller.player;
    final isOverlayOpen = ref.watch(liveTvChannelOverlayProvider);
    final isLive = widget.isLive || widget.params.type == 'livetv';
    final isCompact = PlayerLayoutMode.isCompactControls(context);

    return Focus(
      focusNode: _rootFocusNode,
      autofocus: !widget.isMiniPlayer,
      canRequestFocus: !isOverlayOpen,
      onKeyEvent: (node, event) => _handleKeyEvent(event),
      child: Listener(
        onPointerSignal: (signal) {
          if (_supportsDesktopVolume &&
              !isOverlayOpen &&
              signal is PointerScrollEvent &&
              signal.scrollDelta.dy != 0) {
            _stepVolume(signal.scrollDelta.dy < 0 ? 0.05 : -0.05);
          }
        },
        child: MouseRegion(
          onHover: (_) => _showControls(),
          cursor: (_visible || !_isFullScreen)
              ? SystemMouseCursors.basic
              : SystemMouseCursors.none,
          child: Stack(
            children: [
              // Kept behind the controls so button clicks never leak into
              // background tap or double-tap gestures.
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (isOverlayOpen) return;
                    if (widget.isMiniPlayer || isCompact) {
                      _visible ? _hideControls() : _showControls();
                      return;
                    }
                    _visible ? _togglePlayPause() : _showControls();
                  },
                  onDoubleTapDown: widget.isMiniPlayer || !isCompact
                      ? null
                      : _gestureCoordinator.onDoubleTapDown,
                  onDoubleTap: widget.isMiniPlayer
                      ? null
                      : (isCompact
                            ? () => _gestureCoordinator.onDoubleTap(
                                screenWidth: MediaQuery.sizeOf(context).width,
                                onSkip: _performRealSkip,
                              )
                            : () => unawaited(_toggleFullscreen())),
                ),
              ),
              ExcludeFocus(
                excluding: isOverlayOpen,
                // Opacity 0 still takes taps.
                child: IgnorePointer(
                  ignoring: !_visible,
                  child: AnimatedOpacity(
                    opacity: _visible ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    child: Stack(
                      children: [
                        _buildTopBar(isLive),
                        BufferingIndicator(player: player),
                        PlayPauseOverlay(
                          player: player,
                          visible: _visible,
                          onTogglePlayPause: _togglePlayPause,
                          onSkip: _performRealSkip,
                          onPreviousChannel: _zapPreviousChannel,
                          onNextChannel: _zapNextChannel,
                          seekAmount: _seekCoordinator.seekAmount,
                          showSeekIndicator: _seekCoordinator.showSeekIndicator,
                          isLive: isLive,
                          compact: widget.isMiniPlayer,
                        ),
                        _buildBottomBar(isLive),
                      ],
                    ),
                  ),
                ),
              ),
              Consumer(
                builder: (context, ref, _) {
                  final buffer = ref.watch(channelNumberEntryProvider);
                  return buffer.isEmpty
                      ? const SizedBox.shrink()
                      : NumberInputOsd(buffer: buffer);
                },
              ),
              if (isLive) LiveTvChannelDrawer(onClose: _closeChannelOverlay),
              // The visible compact overlay shows the count in its seek button.
              if (_seekCoordinator.showSeekIndicator &&
                  !(_visible && isCompact && !isLive && !widget.isMiniPlayer))
                SeekFeedbackHud(seekAmount: _seekCoordinator.seekAmount),
              if (_volumeHudValue case final volume?)
                VolumeBrightnessHud(volume: volume),
              if (_onNextEpisode case final onNextEpisode?)
                NextEpisodeOverlay(
                  playerState: widget.playerState,
                  onNextEpisode: onNextEpisode,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
