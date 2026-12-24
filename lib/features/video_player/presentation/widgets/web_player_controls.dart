import 'dart:async';

import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/features/media/domain/series_domain_service.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/features/video_player/domain/web_hls_models.dart';
import 'package:cinemuse_app/features/video_player/presentation/helpers/controls_gesture_coordinator.dart';
import 'package:cinemuse_app/features/video_player/presentation/helpers/controls_key_handler.dart';
import 'package:cinemuse_app/features/video_player/presentation/helpers/playback_control_actions.dart';
import 'package:cinemuse_app/features/video_player/presentation/helpers/player_layout_mode.dart';
import 'package:cinemuse_app/features/video_player/presentation/helpers/player_seek_coordinator.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/next_episode_overlay.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/overlays/seek_feedback_hud.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/overlays/volume_brightness_hud.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/play_pause_overlay.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/player_seekbar.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/player_settings_panel.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/video_playback_controls.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/video_top_bar.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/web_tracks_sheet.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Thin Web player overlay that connects [WebPlaybackSnapshot] and
/// [WebHlsController] to Cinemuse's shared player controls and theme.
class WebPlayerControls extends StatefulWidget {
  final PlayerParams params;
  final String title;
  final ValueListenable<WebPlaybackSnapshot> snapshotListenable;
  final WebHlsController? controller;
  final NextEpisodeInfo? nextEpisode;
  final VoidCallback onBack;
  final VoidCallback? onNextEpisode;

  const WebPlayerControls({
    super.key,
    required this.params,
    required this.title,
    required this.snapshotListenable,
    required this.controller,
    this.nextEpisode,
    required this.onBack,
    this.onNextEpisode,
  });

  @override
  State<WebPlayerControls> createState() => _WebPlayerControlsState();
}

class _WebPlayerControlsState extends State<WebPlayerControls> {
  final FocusNode _rootFocusNode = FocusNode(debugLabel: 'WebPlayerRoot');
  final FocusNode _playPauseFocusNode = FocusNode(
    debugLabel: 'WebPlayPauseButton',
  );
  final FocusNode _seekbarFocusNode = FocusNode(debugLabel: 'WebSeekbar');
  final FocusNode _backFocusNode = FocusNode(debugLabel: 'WebBackButton');

  final ControlsKeyHandler _keyHandler = ControlsKeyHandler();
  final ControlsGestureCoordinator _gestureCoordinator =
      ControlsGestureCoordinator();
  final PlayerSeekCoordinator _seekCoordinator = PlayerSeekCoordinator();

  bool _visible = true;
  bool _sheetOpen = false;
  PlayerSettingsTab _tracksTab = PlayerSettingsTab.audio;
  Timer? _hideTimer;
  Timer? _volumeHudTimer;
  double? _volumeHudValue;

  WebPlaybackSnapshot get _snapshot => widget.snapshotListenable.value;
  bool get _supportsDesktopVolume => !PlayerLayoutMode.isTouchPlatform;

  @override
  void initState() {
    super.initState();
    _startHideTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusPreferredNode();
    });
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _volumeHudTimer?.cancel();
    _seekCoordinator.dispose();
    _rootFocusNode.dispose();
    _playPauseFocusNode.dispose();
    _seekbarFocusNode.dispose();
    _backFocusNode.dispose();
    super.dispose();
  }

  void _focusPreferredNode() {
    final target = (_visible && _playPauseFocusNode.context != null)
        ? _playPauseFocusNode
        : _rootFocusNode;
    target.requestFocus();
  }

  void _startHideTimer() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 4), () {
      if (mounted &&
          !_sheetOpen &&
          !_seekCoordinator.dragging &&
          _snapshot.isPlaying) {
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
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_sheetOpen) _focusPreferredNode();
      });
    }
  }

  void _hideControls() {
    if (!_visible) return;
    setState(() => _visible = false);
    _hideTimer?.cancel();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_sheetOpen) _rootFocusNode.requestFocus();
    });
  }

  void _togglePlayPause() {
    widget.controller?.togglePlayPause();
    _showControls();
  }

  void _showVolumeHud(double normalized) {
    setState(() => _volumeHudValue = normalized.clamp(0.0, 1.0));
    _volumeHudTimer?.cancel();
    _volumeHudTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _volumeHudValue = null);
    });
  }

  void _stepVolume(double delta) {
    final controller = widget.controller;
    if (controller == null) return;
    final current = _snapshot.isMuted ? 0.0 : _snapshot.volume;
    final next = ((current + delta).clamp(0.0, 1.0) * 100).round() / 100.0;
    controller.setVolume(next);
    _showVolumeHud(next);
  }

  void _toggleMute({bool showHud = false}) {
    final controller = widget.controller;
    if (controller == null) return;
    final target = _snapshot.isMuted
        ? (_snapshot.volume > 0 ? _snapshot.volume : 1.0)
        : 0.0;
    controller.toggleMute();
    if (showHud) {
      _showVolumeHud(target);
    } else {
      _showControls();
    }
  }

  void _toggleFullscreen() {
    widget.controller?.toggleFullscreen();
    _showControls();
  }

  void _handleBack() {
    if (_snapshot.isFullscreen) {
      widget.controller?.toggleFullscreen();
      return;
    }
    widget.onBack();
  }

  void _performSkip(bool forward, {bool showControls = true}) {
    final controller = widget.controller;
    if (controller == null) return;
    _seekCoordinator.performSkip(
      currentPosition: _snapshot.position,
      duration: _snapshot.duration,
      onSeek: controller.seekTo,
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

  void _onSeekChanged(double value) => _seekCoordinator.onSeekChanged(
    value: value,
    onUpdate: () => mounted ? setState(() {}) : null,
  );

  void _onSeekEnd(double value) {
    final controller = widget.controller;
    if (controller == null) return;
    _seekCoordinator.onSeekEnd(
      value: value,
      onSeek: controller.seekTo,
      onStartHideTimer: _startHideTimer,
      onUpdate: () => mounted ? setState(() {}) : null,
    );
  }

  Future<void> _openTracksSheet() async {
    final controller = widget.controller;
    if (controller == null || _sheetOpen) return;
    _sheetOpen = true;
    _hideTimer?.cancel();
    setState(() => _visible = false);
    await WebTracksSheet.show(
      context,
      snapshotListenable: widget.snapshotListenable,
      controller: controller,
      initialTab: _tracksTab,
      onTabChanged: (tab) => _tracksTab = tab,
    );
    if (!mounted) return;
    _sheetOpen = false;
    _showControls();
  }

  KeyEventResult _handleKeyEvent(KeyEvent event) {
    return _keyHandler.handleKeyEvent(
      event: event,
      isLive: false,
      isOverlayOpen: _sheetOpen,
      isVisible: _visible,
      isFullscreen: _snapshot.isFullscreen,
      numberBuffer: '',
      onTogglePlayPause: _togglePlayPause,
      onSkip: _performSkip,
      onToggleMute: () => _toggleMute(showHud: _supportsDesktopVolume),
      onStepVolume: _supportsDesktopVolume && widget.controller != null
          ? _stepVolume
          : null,
      onToggleFullscreen: _toggleFullscreen,
      onToggleAppFullScreen: _toggleFullscreen,
      onBack: _handleBack,
      onShowControls: _showControls,
      onHideControls: _hideControls,
      onFocusPlayPause: _focusPreferredNode,
      onHover: _showControls,
      onNumberInput: (_) {},
      onConfirmNumber: () {},
      onZapNextChannel: () {},
      onZapPreviousChannel: () {},
    );
  }

  @override
  Widget build(BuildContext context) {
    final isCompact = PlayerLayoutMode.isCompactControls(context);

    return ValueListenableBuilder<WebPlaybackSnapshot>(
      valueListenable: widget.snapshotListenable,
      builder: (context, snapshot, _) {
        final actions = PlaybackControlActions(
          onTogglePlayPause: _togglePlayPause,
          onSkip: _performSkip,
          onToggleMute: _toggleMute,
          volume: snapshot.volume,
          isMuted: snapshot.isMuted,
          controlsVisible: _visible,
          onVolumeChanged: widget.controller?.setVolume,
          isFullscreen: snapshot.isFullscreen,
          onToggleFullscreen: widget.controller != null
              ? _toggleFullscreen
              : null,
          onNextEpisode: widget.onNextEpisode,
          onTracksPressed: widget.controller != null
              ? () => unawaited(_openTracksSheet())
              : null,
          playPauseFocusNode: _playPauseFocusNode,
          seekbarFocusNode: _seekbarFocusNode,
          upFallbackFocusNode: _backFocusNode,
          onResetHideTimer: _startHideTimer,
        );

        final displayedPosition =
            _seekCoordinator.virtualPosition ?? snapshot.position;

        return Focus(
          focusNode: _rootFocusNode,
          autofocus: true,
          canRequestFocus: !_sheetOpen,
          onKeyEvent: (_, event) => _handleKeyEvent(event),
          child: Listener(
            onPointerSignal: (signal) {
              if (_supportsDesktopVolume &&
                  !_sheetOpen &&
                  widget.controller != null &&
                  signal is PointerScrollEvent &&
                  signal.scrollDelta.dy != 0) {
                _stepVolume(signal.scrollDelta.dy < 0 ? 0.05 : -0.05);
              }
            },
            child: MouseRegion(
              // A finger leaving the screen also arrives as a hover: it would
              // show the controls just before the tap, which then hides them.
              onHover: (event) {
                if (event.kind == PointerDeviceKind.mouse) _showControls();
              },
              cursor: (_visible || !snapshot.isFullscreen)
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
                        if (_sheetOpen) return;
                        if (isCompact) {
                          _visible ? _hideControls() : _showControls();
                          return;
                        }
                        _visible ? _togglePlayPause() : _showControls();
                      },
                      onDoubleTapDown: isCompact
                          ? _gestureCoordinator.onDoubleTapDown
                          : null,
                      onDoubleTap: isCompact
                          ? () => _gestureCoordinator.onDoubleTap(
                              screenWidth: MediaQuery.sizeOf(context).width,
                              onSkip: _performSkip,
                            )
                          : (widget.controller != null
                                ? _toggleFullscreen
                                : null),
                    ),
                  ),
                  if (snapshot.isPlaying && snapshot.isBuffering)
                    const IgnorePointer(
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppTheme.accent,
                        ),
                      ),
                    ),
                  ExcludeFocus(
                    excluding: _sheetOpen,
                    child: IgnorePointer(
                      ignoring: !_visible,
                      child: AnimatedOpacity(
                        opacity: _visible ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 200),
                        child: Stack(
                          children: [
                            Positioned(
                              top: 0,
                              left: 0,
                              right: 0,
                              child: ExcludeFocus(
                                excluding: !_visible,
                                child: VideoTopBar(
                                  title: widget.title,
                                  params: widget.params,
                                  onBackPressed: _handleBack,
                                  backFocusNode: _backFocusNode,
                                  onMoveDown: () =>
                                      (_seekbarFocusNode.context != null
                                              ? _seekbarFocusNode
                                              : _playPauseFocusNode)
                                          .requestFocus(),
                                  onCastInteraction: _startHideTimer,
                                ),
                              ),
                            ),
                            PlayPauseOverlay(
                              isPlaying: snapshot.isPlaying,
                              visible: _visible,
                              onTogglePlayPause: _togglePlayPause,
                              onSkip: _performSkip,
                              seekAmount: _seekCoordinator.seekAmount,
                              showSeekIndicator:
                                  _seekCoordinator.showSeekIndicator,
                            ),
                            Positioned(
                              bottom: 0,
                              left: 0,
                              right: 0,
                              child: ExcludeFocus(
                                excluding: !_visible,
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: _startHideTimer,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.bottomCenter,
                                        end: Alignment.topCenter,
                                        colors: [
                                          AppTheme.primary.withValues(
                                            alpha: 0.87,
                                          ),
                                          AppTheme.primary.withValues(alpha: 0),
                                        ],
                                      ),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                      vertical: 12,
                                    ),
                                    child: SafeArea(
                                      top: false,
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          VodSeekbar(
                                            position: displayedPosition,
                                            duration: snapshot.duration,
                                            seekbarFocusNode: _seekbarFocusNode,
                                            playPauseFocusNode:
                                                _playPauseFocusNode,
                                            upFocusNode: _backFocusNode,
                                            onChangeStart: _onSeekStart,
                                            onChanged: _onSeekChanged,
                                            onChangeEnd: _onSeekEnd,
                                            onInteraction: _startHideTimer,
                                          ),
                                          VideoPlaybackControls(
                                            isPlaying: snapshot.isPlaying,
                                            actions: actions,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (_seekCoordinator.showSeekIndicator &&
                      !(_visible && isCompact))
                    SeekFeedbackHud(seekAmount: _seekCoordinator.seekAmount),
                  if (_volumeHudValue case final volume?)
                    VolumeBrightnessHud(volume: volume),
                  if (widget.onNextEpisode case final onNextEpisode?)
                    NextEpisodeOverlay(
                      nextEpisode: widget.nextEpisode,
                      positionSeconds: snapshot.position.inSeconds,
                      durationSeconds: snapshot.duration.inSeconds,
                      onNextEpisode: onNextEpisode,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
