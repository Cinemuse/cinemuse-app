import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cinemuse_app/core/application/l10n_provider.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/features/video_player/presentation/helpers/playback_control_actions.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/player_settings_panel.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/dpad_focusable.dart';

/// Bottom-row playback controls for the VOD video player.
class VideoPlaybackControls extends ConsumerStatefulWidget {
  final CinemaPlayerState? playerState;
  final bool? isPlaying;
  final PlaybackControlActions actions;
  final bool compact;

  const VideoPlaybackControls({
    super.key,
    this.playerState,
    this.isPlaying,
    required this.actions,
    this.compact = false,
  }) : assert(playerState != null || isPlaying != null);

  @override
  ConsumerState<VideoPlaybackControls> createState() =>
      _VideoPlaybackControlsState();
}

class _VideoPlaybackControlsState extends ConsumerState<VideoPlaybackControls> {
  late final FocusNode _stopFocusNode;
  late final FocusNode _rewindFocusNode;
  late final FocusNode _forwardFocusNode;
  late final FocusNode _settingsFocusNode;
  late final FocusNode _tracksFocusNode;
  late final FocusNode _nextEpisodeFocusNode;
  late final FocusNode _fullscreenFocusNode;
  late final FocusNode _castFocusNode;
  late final FocusNode _prevChannelFocusNode;
  late final FocusNode _nextChannelFocusNode;
  FocusNode? _internalChannelGuideFocusNode;
  FocusNode? _internalPlayPauseFocusNode;

  FocusNode get _channelGuideFocusNode =>
      widget.actions.channelListFocusNode ??
      (_internalChannelGuideFocusNode ??= FocusNode(
        debugLabel: 'ChannelGuideTvButton',
      ));

  FocusNode get _effectivePlayPauseFocusNode =>
      widget.actions.playPauseFocusNode ??
      (_internalPlayPauseFocusNode ??= FocusNode(
        debugLabel: 'PlayPauseTvButton',
      ));

  @override
  void initState() {
    super.initState();
    _stopFocusNode = FocusNode(debugLabel: 'StopTvButton');
    _rewindFocusNode = FocusNode(debugLabel: 'RewindTvButton');
    _forwardFocusNode = FocusNode(debugLabel: 'ForwardTvButton');
    _settingsFocusNode = FocusNode(debugLabel: 'SourceTvButton');
    _tracksFocusNode = FocusNode(debugLabel: 'TracksTvButton');
    _nextEpisodeFocusNode = FocusNode(debugLabel: 'NextEpisodeTvButton');
    _fullscreenFocusNode = FocusNode(debugLabel: 'FullscreenTvButton');
    _castFocusNode = FocusNode(debugLabel: 'CastTvButton');
    _prevChannelFocusNode = FocusNode(debugLabel: 'PrevChannelTvButton');
    _nextChannelFocusNode = FocusNode(debugLabel: 'NextChannelTvButton');
  }

  @override
  void dispose() {
    _stopFocusNode.dispose();
    _rewindFocusNode.dispose();
    _forwardFocusNode.dispose();
    _settingsFocusNode.dispose();
    _tracksFocusNode.dispose();
    _nextEpisodeFocusNode.dispose();
    _fullscreenFocusNode.dispose();
    _castFocusNode.dispose();
    _prevChannelFocusNode.dispose();
    _nextChannelFocusNode.dispose();
    _internalChannelGuideFocusNode?.dispose();
    _internalPlayPauseFocusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(localizationsProvider);
    final isCasting = widget.playerState?.isCasting ?? false;

    final onSettings = widget.actions.onSettingsPressed;
    final onTracks =
        widget.actions.onTracksPressed ??
        (onSettings != null
            ? () => onSettings(PlayerSettingsKind.tracks)
            : null);
    final hasSettings = onSettings != null;
    final hasTracks = onTracks != null;
    final hasNext = widget.actions.onNextEpisode != null;
    final hasGuide = widget.actions.onOpenChannelGuide != null;
    final onCast = widget.actions.onCastPressed;
    final hasCast = onCast != null;
    final castNode = hasCast ? _castFocusNode : null;
    final onFullscreen = widget.actions.onToggleFullscreen;
    final fullscreenNode = onFullscreen != null ? _fullscreenFocusNode : null;

    if (widget.actions.isLive && widget.compact) {
      final nextChannelNextNode = hasSettings
          ? _settingsFocusNode
          : (castNode ?? fullscreenNode);
      final settingsNextNode = castNode ?? fullscreenNode;
      final castPrevNode = hasSettings
          ? _settingsFocusNode
          : _nextChannelFocusNode;
      final fullscreenPrevNode = hasCast
          ? _castFocusNode
          : (hasSettings ? _settingsFocusNode : _nextChannelFocusNode);

      return Row(
        children: [
          _buildControlButton(
            icon: Icons.skip_previous_rounded,
            tooltip: l10n.playerPreviousChannel,
            focusNode: _prevChannelFocusNode,
            iconSize: 22,
            buttonSize: 36,
            onKeyEvent: (node, event) =>
                _handleKey(event, prev: null, next: _nextChannelFocusNode),
            onTap: widget.actions.onPreviousChannel ?? () {},
          ),
          const SizedBox(width: 2),
          _buildControlButton(
            icon: Icons.skip_next_rounded,
            tooltip: l10n.playerNextChannel,
            focusNode: _nextChannelFocusNode,
            iconSize: 22,
            buttonSize: 36,
            onKeyEvent: (node, event) => _handleKey(
              event,
              prev: _prevChannelFocusNode,
              next: nextChannelNextNode,
            ),
            onTap: widget.actions.onNextChannel ?? () {},
          ),
          const Spacer(),
          if (hasSettings) ...[
            _buildControlButton(
              icon: Icons.high_quality_rounded,
              tooltip: l10n.playerQuality,
              focusNode: _settingsFocusNode,
              iconSize: 22,
              buttonSize: 36,
              onKeyEvent: (node, event) => _handleKey(
                event,
                prev: _nextChannelFocusNode,
                next: settingsNextNode,
              ),
              onTap: () => onSettings(PlayerSettingsKind.source),
            ),
            const SizedBox(width: 2),
          ],
          if (hasCast) ...[
            _buildControlButton(
              icon: isCasting
                  ? Icons.cast_connected_rounded
                  : Icons.cast_rounded,
              iconColor: isCasting ? AppTheme.accent : null,
              tooltip: l10n.castConnectDevice,
              focusNode: _castFocusNode,
              iconSize: 22,
              buttonSize: 36,
              onKeyEvent: (node, event) =>
                  _handleKey(event, prev: castPrevNode, next: fullscreenNode),
              onTap: onCast,
            ),
            const SizedBox(width: 2),
          ],
          if (onFullscreen != null)
            _buildFullscreenButton(
              l10n,
              onFullscreen,
              fullscreenPrevNode,
              iconSize: 24,
              buttonSize: 36,
            ),
        ],
      );
    }

    if (widget.actions.isLive) {
      final rightStartNode = hasGuide
          ? _channelGuideFocusNode
          : (hasSettings ? _settingsFocusNode : (castNode ?? fullscreenNode));
      final guideNextNode = hasSettings
          ? _settingsFocusNode
          : (castNode ?? fullscreenNode);
      final settingsPrevNode = hasGuide
          ? _channelGuideFocusNode
          : _nextChannelFocusNode;
      final settingsNextNode = castNode ?? fullscreenNode;
      final castPrevNode = hasSettings
          ? _settingsFocusNode
          : (hasGuide ? _channelGuideFocusNode : _nextChannelFocusNode);
      final fullscreenPrevNode = hasCast
          ? _castFocusNode
          : (hasSettings
                ? _settingsFocusNode
                : (hasGuide ? _channelGuideFocusNode : _nextChannelFocusNode));

      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          children: [
            _buildControlButton(
              icon: Icons.skip_previous_rounded,
              tooltip: l10n.playerPreviousChannel,
              focusNode: _prevChannelFocusNode,
              onKeyEvent: (node, event) => _handleKey(
                event,
                prev: null,
                next: _effectivePlayPauseFocusNode,
              ),
              onTap: widget.actions.onPreviousChannel ?? () {},
            ),
            const SizedBox(width: 4),
            _buildPlayPauseButton(l10n),
            const SizedBox(width: 4),
            _buildControlButton(
              icon: Icons.stop_rounded,
              tooltip: l10n.playerStop,
              focusNode: _stopFocusNode,
              onKeyEvent: (node, event) => _handleKey(
                event,
                prev: _effectivePlayPauseFocusNode,
                next: _nextChannelFocusNode,
              ),
              onTap: widget.actions.onStopPressed,
            ),
            const SizedBox(width: 4),
            _buildControlButton(
              icon: Icons.skip_next_rounded,
              tooltip: l10n.playerNextChannel,
              focusNode: _nextChannelFocusNode,
              onKeyEvent: (node, event) =>
                  _handleKey(event, prev: _stopFocusNode, next: rightStartNode),
              onTap: widget.actions.onNextChannel ?? () {},
            ),
            const Spacer(),
            if (hasGuide) ...[
              _buildControlButton(
                icon: Icons.view_list_rounded,
                tooltip: l10n.playerChannelList,
                focusNode: _channelGuideFocusNode,
                onKeyEvent: (node, event) => _handleKey(
                  event,
                  prev: _nextChannelFocusNode,
                  next: guideNextNode,
                ),
                onTap: widget.actions.onOpenChannelGuide!,
              ),
              const SizedBox(width: 4),
            ],
            if (hasSettings) ...[
              _buildControlButton(
                icon: Icons.high_quality_rounded,
                tooltip: l10n.playerQuality,
                focusNode: _settingsFocusNode,
                onKeyEvent: (node, event) => _handleKey(
                  event,
                  prev: settingsPrevNode,
                  next: settingsNextNode,
                ),
                onTap: () => onSettings(PlayerSettingsKind.source),
              ),
              const SizedBox(width: 4),
            ],
            if (hasCast) ...[
              _buildControlButton(
                icon: isCasting
                    ? Icons.cast_connected_rounded
                    : Icons.cast_rounded,
                iconColor: isCasting ? AppTheme.accent : null,
                tooltip: l10n.castConnectDevice,
                focusNode: _castFocusNode,
                onKeyEvent: (node, event) =>
                    _handleKey(event, prev: castPrevNode, next: fullscreenNode),
                onTap: onCast,
              ),
              const SizedBox(width: 4),
            ],
            if (onFullscreen != null)
              _buildFullscreenButton(l10n, onFullscreen, fullscreenPrevNode),
          ],
        ),
      );
    }

    final forwardNextNode = hasSettings
        ? _settingsFocusNode
        : (hasTracks
              ? _tracksFocusNode
              : (hasNext
                    ? _nextEpisodeFocusNode
                    : (castNode ?? fullscreenNode)));
    final tracksPrevNode = hasSettings ? _settingsFocusNode : _forwardFocusNode;
    final tracksNextNode = hasNext
        ? _nextEpisodeFocusNode
        : (castNode ?? fullscreenNode);
    final nextPrevNode = hasTracks
        ? _tracksFocusNode
        : (hasSettings ? _settingsFocusNode : _forwardFocusNode);
    final nextNextNode = castNode ?? fullscreenNode;
    final castPrevNode = hasNext
        ? _nextEpisodeFocusNode
        : (hasTracks
              ? _tracksFocusNode
              : (hasSettings ? _settingsFocusNode : _forwardFocusNode));
    final fullscreenPrevNode = hasCast
        ? _castFocusNode
        : (hasNext
              ? _nextEpisodeFocusNode
              : (hasTracks
                    ? _tracksFocusNode
                    : (hasSettings ? _settingsFocusNode : _forwardFocusNode)));

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          _buildControlButton(
            icon: Icons.replay_10_rounded,
            tooltip: l10n.playerSkipBackward,
            focusNode: _rewindFocusNode,
            onKeyEvent: (node, event) => _handleKey(
              event,
              prev: null,
              next: _effectivePlayPauseFocusNode,
            ),
            onTap: () => widget.actions.onSkip(false),
          ),
          const SizedBox(width: 4),
          _buildPlayPauseButton(l10n),
          const SizedBox(width: 4),
          _buildControlButton(
            icon: Icons.stop_rounded,
            tooltip: l10n.playerStop,
            focusNode: _stopFocusNode,
            onKeyEvent: (node, event) => _handleKey(
              event,
              prev: _effectivePlayPauseFocusNode,
              next: _forwardFocusNode,
            ),
            onTap: widget.actions.onStopPressed,
          ),
          const SizedBox(width: 4),
          _buildControlButton(
            icon: Icons.forward_10_rounded,
            tooltip: l10n.playerSkipForward,
            focusNode: _forwardFocusNode,
            onKeyEvent: (node, event) =>
                _handleKey(event, prev: _stopFocusNode, next: forwardNextNode),
            onTap: () => widget.actions.onSkip(true),
          ),
          const Spacer(),
          if (hasSettings) ...[
            _buildControlButton(
              icon: Icons.high_quality_rounded,
              tooltip: l10n.playerQuality,
              focusNode: _settingsFocusNode,
              onKeyEvent: (node, event) => _handleKey(
                event,
                prev: _forwardFocusNode,
                next: hasTracks ? _tracksFocusNode : tracksNextNode,
              ),
              onTap: () => onSettings(PlayerSettingsKind.source),
            ),
            const SizedBox(width: 4),
          ],
          if (hasTracks) ...[
            _buildControlButton(
              icon: Icons.subtitles_rounded,
              tooltip: l10n.playerTracks,
              focusNode: _tracksFocusNode,
              onKeyEvent: (node, event) =>
                  _handleKey(event, prev: tracksPrevNode, next: tracksNextNode),
              onTap: onTracks,
            ),
            const SizedBox(width: 4),
          ],
          if (hasNext) ...[
            _buildControlButton(
              icon: Icons.skip_next_rounded,
              tooltip: l10n.playerNextEpisode,
              focusNode: _nextEpisodeFocusNode,
              onKeyEvent: (node, event) =>
                  _handleKey(event, prev: nextPrevNode, next: nextNextNode),
              onTap: widget.actions.onNextEpisode!,
            ),
            const SizedBox(width: 4),
          ],
          if (hasCast) ...[
            _buildControlButton(
              icon: isCasting
                  ? Icons.cast_connected_rounded
                  : Icons.cast_rounded,
              iconColor: isCasting ? AppTheme.accent : null,
              tooltip: l10n.castConnectDevice,
              focusNode: _castFocusNode,
              onKeyEvent: (node, event) =>
                  _handleKey(event, prev: castPrevNode, next: fullscreenNode),
              onTap: onCast,
            ),
            const SizedBox(width: 4),
          ],
          if (onFullscreen != null)
            _buildFullscreenButton(l10n, onFullscreen, fullscreenPrevNode),
        ],
      ),
    );
  }

  KeyEventResult _handleKey(
    KeyEvent event, {
    FocusNode? prev,
    FocusNode? next,
  }) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    if (event is KeyDownEvent) {
      widget.actions.onResetHideTimer?.call();
    }

    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      if (event is KeyDownEvent && prev != null) {
        prev.requestFocus();
      }
      return KeyEventResult.handled;
    }

    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      if (event is KeyDownEvent && next != null) {
        next.requestFocus();
      }
      return KeyEventResult.handled;
    }

    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      if (event is KeyDownEvent && widget.actions.seekbarFocusNode != null) {
        widget.actions.seekbarFocusNode!.requestFocus();
      }
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  Widget _buildPlayPauseButton(AppLocalizations l10n) {
    final prevNode = widget.actions.isLive
        ? _prevChannelFocusNode
        : _rewindFocusNode;
    final nextNode = _stopFocusNode;
    final fixedIsPlaying = widget.isPlaying;
    if (fixedIsPlaying != null) {
      return _buildControlButton(
        icon: fixedIsPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
        tooltip: fixedIsPlaying ? l10n.playerPause : l10n.playerPlay,
        focusNode: _effectivePlayPauseFocusNode,
        autofocus: true,
        iconSize: 28,
        buttonSize: 42,
        onKeyEvent: (node, event) =>
            _handleKey(event, prev: prevNode, next: nextNode),
        onTap: widget.actions.onTogglePlayPause,
      );
    }
    final cast = widget.playerState!.cast;
    if (cast != null) {
      if (cast.isConnecting) {
        return DpadFocusable(
          focusNode: _effectivePlayPauseFocusNode,
          autofocus: true,
          onKeyEvent: (node, event) =>
              _handleKey(event, prev: prevNode, next: nextNode),
          onTap: null,
          scale: 1.1,
          borderRadius: BorderRadius.circular(21),
          builder: (context, isFocused, isHovered, _) => Tooltip(
            message: l10n.playerPause,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isFocused || isHovered
                    ? AppTheme.accent.withValues(alpha: 0.22)
                    : null,
                border: isFocused || isHovered
                    ? Border.all(color: AppTheme.borderSubtle, width: 1.5)
                    : null,
              ),
              alignment: Alignment.center,
              child: const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppTheme.textWhite,
                ),
              ),
            ),
          ),
          child: const SizedBox.shrink(),
        );
      }
      return _buildControlButton(
        icon: cast.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
        tooltip: cast.isPlaying ? l10n.playerPause : l10n.playerPlay,
        focusNode: _effectivePlayPauseFocusNode,
        autofocus: true,
        iconSize: 28,
        buttonSize: 42,
        onKeyEvent: (node, event) =>
            _handleKey(event, prev: prevNode, next: nextNode),
        onTap: widget.actions.onTogglePlayPause,
      );
    }
    final player = widget.playerState!.controller.player;
    return StreamBuilder<bool>(
      stream: player.stream.playing,
      initialData: player.state.playing,
      builder: (context, snapshot) {
        final isPlaying = snapshot.data ?? player.state.playing;
        return _buildControlButton(
          icon: isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
          tooltip: isPlaying ? l10n.playerPause : l10n.playerPlay,
          focusNode: _effectivePlayPauseFocusNode,
          autofocus: true,
          iconSize: 28,
          buttonSize: 42,
          onKeyEvent: (node, event) =>
              _handleKey(event, prev: prevNode, next: nextNode),
          onTap: widget.actions.onTogglePlayPause,
        );
      },
    );
  }

  Widget _buildFullscreenButton(
    AppLocalizations l10n,
    VoidCallback onTap,
    FocusNode? prevNode, {
    FocusNode? nextNode,
    double iconSize = 26,
    double buttonSize = 40,
  }) {
    return _buildControlButton(
      icon: widget.actions.isFullscreen
          ? Icons.fullscreen_exit_rounded
          : Icons.fullscreen_rounded,
      tooltip: widget.actions.isFullscreen
          ? l10n.playerExitFullscreen
          : l10n.playerFullscreen,
      focusNode: _fullscreenFocusNode,
      iconSize: iconSize,
      buttonSize: buttonSize,
      onKeyEvent: (node, event) =>
          _handleKey(event, prev: prevNode, next: nextNode),
      onTap: onTap,
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    FocusNode? focusNode,
    FocusOnKeyEventCallback? onKeyEvent,
    bool autofocus = false,
    double iconSize = 24,
    double buttonSize = 40,
    Color? iconColor,
  }) {
    return DpadFocusable(
      focusNode: focusNode,
      onKeyEvent: onKeyEvent,
      autofocus: autofocus,
      onTap: onTap,
      scale: 1.1,
      borderRadius: BorderRadius.circular(buttonSize / 2),
      builder: (context, isFocused, isHovered, child) {
        final color =
            iconColor ??
            (isFocused || isHovered
                ? AppTheme.textWhite
                : AppTheme.textWhite.withValues(alpha: 0.9));
        return Tooltip(
          message: tooltip,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: buttonSize,
            height: buttonSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isFocused || isHovered
                  ? AppTheme.accent.withValues(alpha: 0.22)
                  : null,
              border: isFocused || isHovered
                  ? Border.all(color: AppTheme.borderSubtle, width: 1.5)
                  : null,
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: color, size: iconSize),
          ),
        );
      },
      child: const SizedBox.shrink(),
    );
  }
}
