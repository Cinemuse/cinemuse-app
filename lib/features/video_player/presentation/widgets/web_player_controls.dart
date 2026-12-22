import 'dart:async';

import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/features/media/domain/series_domain_service.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/features/video_player/domain/web_hls_models.dart';
import 'package:cinemuse_app/features/video_player/presentation/helpers/controls_gesture_coordinator.dart';
import 'package:cinemuse_app/features/video_player/presentation/helpers/controls_key_handler.dart';
import 'package:cinemuse_app/features/video_player/presentation/helpers/playback_control_actions.dart';
import 'package:cinemuse_app/features/video_player/presentation/helpers/player_seek_coordinator.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/next_episode_overlay.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/overlays/seek_feedback_hud.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/play_pause_overlay.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/player_seekbar.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/player_settings_panel.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/video_playback_controls.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/video_top_bar.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/web_tracks_sheet.dart';
import 'package:flutter/foundation.dart';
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

  final ControlsKeyHandler _keyHandler = ControlsKeyHandler();
  final ControlsGestureCoordinator _gestureCoordinator =
      ControlsGestureCoordinator();
  final PlayerSeekCoordinator _seekCoordinator = PlayerSeekCoordinator();

  bool _visible = true;
  bool _sheetOpen = false;
  PlayerSettingsTab _tracksTab = PlayerSettingsTab.audio;
  Timer? _hideTimer;

  WebPlaybackSnapshot get _snapshot => widget.snapshotListenable.value;

  @override
  void initState() {
    super.initState();
    _startHideTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _playPauseFocusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _seekCoordinator.dispose();
    _gestureCoordinator.dispose();
    _rootFocusNode.dispose();
    _playPauseFocusNode.dispose();
    _seekbarFocusNode.dispose();
    super.dispose();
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
        if (mounted && !_sheetOpen) _playPauseFocusNode.requestFocus();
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

  void _toggleMute() {
    widget.controller?.toggleMute();
    _showControls();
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
      onToggleMute: _toggleMute,
      onToggleFullscreen: _toggleFullscreen,
      onToggleAppFullScreen: _toggleFullscreen,
      onBack: _handleBack,
      onShowControls: _showControls,
      onHideControls: _hideControls,
      onFocusPlayPause: _playPauseFocusNode.requestFocus,
      onHover: _showControls,
      onNumberInput: (_) {},
      onConfirmNumber: () {},
      onZapNextChannel: () {},
      onZapPreviousChannel: () {},
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<WebPlaybackSnapshot>(
      valueListenable: widget.snapshotListenable,
      builder: (context, snapshot, _) {
        final actions = PlaybackControlActions(
          onTogglePlayPause: _togglePlayPause,
          onSkip: _performSkip,
          onToggleMute: _toggleMute,
          onStopPressed: _handleBack,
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
          onResetHideTimer: _startHideTimer,
        );

        final displayedPosition =
            _seekCoordinator.virtualPosition ?? snapshot.position;

        return Focus(
          focusNode: _rootFocusNode,
          autofocus: true,
          canRequestFocus: !_sheetOpen,
          onKeyEvent: (_, event) => _handleKeyEvent(event),
          child: MouseRegion(
            onHover: (_) => _showControls(),
            cursor: (_visible || !snapshot.isFullscreen)
                ? SystemMouseCursors.basic
                : SystemMouseCursors.none,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (_sheetOpen) return;
                _visible ? _togglePlayPause() : _showControls();
              },
              onDoubleTapDown: _gestureCoordinator.onDoubleTapDown,
              onDoubleTap: () => _gestureCoordinator.onDoubleTap(
                screenWidth: MediaQuery.sizeOf(context).width,
                onSkip: _performSkip,
              ),
              child: Stack(
                children: [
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
                                child: SafeArea(
                                  bottom: false,
                                  child: VideoTopBar(
                                    title: widget.title,
                                    params: widget.params,
                                    onBackPressed: _handleBack,
                                  ),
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
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (_seekCoordinator.showSeekIndicator &&
                      !(_visible && PlayPauseOverlay.isTouchLayout))
                    SeekFeedbackHud(seekAmount: _seekCoordinator.seekAmount),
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
