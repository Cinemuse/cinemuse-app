import 'package:cinemuse_app/core/application/l10n_provider.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/features/video_player/presentation/helpers/playback_control_actions.dart';
import 'package:cinemuse_app/features/video_player/presentation/helpers/player_layout_mode.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/player_control_button.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/player_settings_panel.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/player_volume_control.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/dpad_focusable.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bottom-row playback controls for VOD, Live TV, and Cast.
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
  late final FocusNode _rewindFocusNode;
  late final FocusNode _forwardFocusNode;
  late final FocusNode _muteFocusNode;
  late final FocusNode _settingsFocusNode;
  late final FocusNode _tracksFocusNode;
  late final FocusNode _nextEpisodeFocusNode;
  late final FocusNode _fullscreenFocusNode;
  late final FocusNode _prevChannelFocusNode;
  late final FocusNode _nextChannelFocusNode;
  FocusNode? _internalChannelGuideFocusNode;
  FocusNode? _internalPlayPauseFocusNode;

  FocusNode get _channelGuideFocusNode =>
      widget.actions.channelListFocusNode ??
      (_internalChannelGuideFocusNode ??= FocusNode(
        debugLabel: 'ChannelGuideTvButton',
      ));

  FocusNode get _playPauseFocusNode =>
      widget.actions.playPauseFocusNode ??
      (_internalPlayPauseFocusNode ??= FocusNode(
        debugLabel: 'PlayPauseTvButton',
      ));

  @override
  void initState() {
    super.initState();
    _rewindFocusNode = FocusNode(debugLabel: 'RewindTvButton');
    _forwardFocusNode = FocusNode(debugLabel: 'ForwardTvButton');
    _muteFocusNode = FocusNode(debugLabel: 'MuteTvButton');
    _settingsFocusNode = FocusNode(debugLabel: 'SourceTvButton');
    _tracksFocusNode = FocusNode(debugLabel: 'TracksTvButton');
    _nextEpisodeFocusNode = FocusNode(debugLabel: 'NextEpisodeTvButton');
    _fullscreenFocusNode = FocusNode(debugLabel: 'FullscreenTvButton');
    _prevChannelFocusNode = FocusNode(debugLabel: 'PrevChannelTvButton');
    _nextChannelFocusNode = FocusNode(debugLabel: 'NextChannelTvButton');
  }

  @override
  void dispose() {
    _rewindFocusNode.dispose();
    _forwardFocusNode.dispose();
    _muteFocusNode.dispose();
    _settingsFocusNode.dispose();
    _tracksFocusNode.dispose();
    _nextEpisodeFocusNode.dispose();
    _fullscreenFocusNode.dispose();
    _prevChannelFocusNode.dispose();
    _nextChannelFocusNode.dispose();
    _internalChannelGuideFocusNode?.dispose();
    _internalPlayPauseFocusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(localizationsProvider);
    final actions = widget.actions;
    final onSettings = actions.onSettingsPressed;
    final onTracks =
        actions.onTracksPressed ??
        (onSettings != null
            ? () => onSettings(PlayerSettingsKind.tracks)
            : null);
    final hasSettings = onSettings != null;
    final hasTracks = onTracks != null;
    final hasNext = actions.onNextEpisode != null;
    final hasGuide = actions.onOpenChannelGuide != null;
    final onFullscreen = actions.onToggleFullscreen;
    final isMiniLive = actions.isLive && widget.compact;
    final isCompact =
        !isMiniLive && PlayerLayoutMode.isCompactControls(context);
    final showVolume =
        !isMiniLive &&
        !isCompact &&
        PlayerLayoutMode.showsVolumeControl(context) &&
        actions.onVolumeChanged != null;

    final order = <FocusNode>[
      if (isMiniLive) ...[
        _prevChannelFocusNode,
        _nextChannelFocusNode,
      ] else if (isCompact) ...[
        if (!actions.isLive && hasNext) _nextEpisodeFocusNode,
        if (actions.isLive && hasGuide) _channelGuideFocusNode,
        if (hasSettings) _settingsFocusNode,
        if (!actions.isLive && hasTracks) _tracksFocusNode,
        if (onFullscreen != null) _fullscreenFocusNode,
      ] else ...[
        if (actions.isLive) _prevChannelFocusNode else _rewindFocusNode,
        _playPauseFocusNode,
        if (actions.isLive) _nextChannelFocusNode else _forwardFocusNode,
        if (showVolume) _muteFocusNode,
        if (actions.isLive && hasGuide) _channelGuideFocusNode,
        if (hasSettings) _settingsFocusNode,
        if (!actions.isLive && hasTracks) _tracksFocusNode,
        if (!actions.isLive && hasNext) _nextEpisodeFocusNode,
        if (onFullscreen != null) _fullscreenFocusNode,
      ],
    ];

    FocusNode? prevOf(FocusNode node) {
      final index = order.indexOf(node);
      return index > 0 ? order[index - 1] : null;
    }

    FocusNode? nextOf(FocusNode node) {
      final index = order.indexOf(node);
      return index >= 0 && index < order.length - 1 ? order[index + 1] : null;
    }

    final gap = SizedBox(width: isMiniLive ? 2 : 4);
    final buttonSize = isMiniLive ? 36.0 : 40.0;
    final iconSize = isMiniLive ? 22.0 : 24.0;

    Widget button({
      required IconData icon,
      required String tooltip,
      required FocusNode focusNode,
      required VoidCallback onTap,
      double? size,
      double? glyphSize,
    }) {
      return PlayerControlButton(
        icon: icon,
        tooltip: tooltip,
        focusNode: focusNode,
        iconSize: glyphSize ?? iconSize,
        buttonSize: size ?? buttonSize,
        onKeyEvent: (node, event) =>
            _handleKey(event, prev: prevOf(focusNode), next: nextOf(focusNode)),
        onTap: onTap,
      );
    }

    List<Widget> spaced(List<Widget> items) {
      if (items.isEmpty) return const [];
      return [
        for (var i = 0; i < items.length; i++) ...[if (i > 0) gap, items[i]],
      ];
    }

    final left = <Widget>[
      if (isMiniLive) ...[
        button(
          icon: Icons.skip_previous_rounded,
          tooltip: l10n.playerPreviousChannel,
          focusNode: _prevChannelFocusNode,
          onTap: actions.onPreviousChannel ?? () {},
        ),
        button(
          icon: Icons.skip_next_rounded,
          tooltip: l10n.playerNextChannel,
          focusNode: _nextChannelFocusNode,
          onTap: actions.onNextChannel ?? () {},
        ),
      ] else if (isCompact) ...[
        if (!actions.isLive && hasNext)
          button(
            icon: Icons.skip_next_rounded,
            tooltip: l10n.playerNextEpisode,
            focusNode: _nextEpisodeFocusNode,
            onTap: actions.onNextEpisode!,
          ),
      ] else ...[
        if (actions.isLive)
          button(
            icon: Icons.skip_previous_rounded,
            tooltip: l10n.playerPreviousChannel,
            focusNode: _prevChannelFocusNode,
            onTap: actions.onPreviousChannel ?? () {},
          )
        else
          button(
            icon: Icons.replay_10_rounded,
            tooltip: l10n.playerSkipBackward,
            focusNode: _rewindFocusNode,
            onTap: () => actions.onSkip(false),
          ),
        _buildPlayPauseButton(
          l10n,
          prev: prevOf(_playPauseFocusNode),
          next: nextOf(_playPauseFocusNode),
        ),
        if (actions.isLive)
          button(
            icon: Icons.skip_next_rounded,
            tooltip: l10n.playerNextChannel,
            focusNode: _nextChannelFocusNode,
            onTap: actions.onNextChannel ?? () {},
          )
        else
          button(
            icon: Icons.forward_10_rounded,
            tooltip: l10n.playerSkipForward,
            focusNode: _forwardFocusNode,
            onTap: () => actions.onSkip(true),
          ),
        if (showVolume)
          _buildVolumeControl(
            prev: prevOf(_muteFocusNode),
            next: nextOf(_muteFocusNode),
          ),
      ],
    ];

    final right = <Widget>[
      if (actions.isLive && !isMiniLive && hasGuide)
        button(
          icon: Icons.view_list_rounded,
          tooltip: l10n.playerChannelList,
          focusNode: _channelGuideFocusNode,
          onTap: actions.onOpenChannelGuide!,
        ),
      if (hasSettings)
        button(
          icon: Icons.high_quality_rounded,
          tooltip: l10n.playerQuality,
          focusNode: _settingsFocusNode,
          onTap: () => onSettings(PlayerSettingsKind.source),
        ),
      if (!actions.isLive && hasTracks)
        button(
          icon: Icons.subtitles_rounded,
          tooltip: l10n.playerTracks,
          focusNode: _tracksFocusNode,
          onTap: onTracks,
        ),
      if (!isCompact && !actions.isLive && hasNext)
        button(
          icon: Icons.skip_next_rounded,
          tooltip: l10n.playerNextEpisode,
          focusNode: _nextEpisodeFocusNode,
          onTap: actions.onNextEpisode!,
        ),
      if (onFullscreen != null)
        button(
          icon: actions.isFullscreen
              ? Icons.fullscreen_exit_rounded
              : Icons.fullscreen_rounded,
          tooltip: actions.isFullscreen
              ? l10n.playerExitFullscreen
              : l10n.playerFullscreen,
          focusNode: _fullscreenFocusNode,
          glyphSize: isMiniLive ? 24 : 26,
          onTap: onFullscreen,
        ),
    ];

    final row = Row(
      children: [...spaced(left), const Spacer(), ...spaced(right)],
    );
    if (isMiniLive) return row;
    return Padding(padding: const EdgeInsets.only(top: 4), child: row);
  }

  Widget _buildVolumeControl({FocusNode? prev, FocusNode? next}) {
    final actions = widget.actions;
    final state = widget.playerState;
    Widget control(double volume, bool isMuted) => PlayerVolumeControl(
      volume: volume,
      isMuted: isMuted,
      controlsVisible: actions.controlsVisible,
      onToggleMute: actions.onToggleMute,
      onVolumeChanged: actions.onVolumeChanged!,
      onVolumeChangeEnd: actions.onVolumeChangeEnd,
      focusNode: _muteFocusNode,
      prevFocusNode: prev,
      nextFocusNode: next,
      onInteraction: actions.onResetHideTimer,
    );

    if (state != null && state.cast == null) {
      final player = state.controller.player;
      return StreamBuilder<double>(
        stream: player.stream.volume,
        initialData: player.state.volume,
        builder: (context, snapshot) {
          final raw = snapshot.data ?? player.state.volume;
          return control((raw / 100.0).clamp(0.0, 1.0), false);
        },
      );
    }

    if (state?.cast case final cast?) {
      return control(
        actions.volume ?? cast.volumeLevel,
        actions.volume != null ? actions.isMuted : cast.isMuted,
      );
    }

    return control(actions.volume ?? 1.0, actions.isMuted);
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
      if (event is KeyDownEvent) {
        final seekbar = widget.actions.seekbarFocusNode;
        final fallback = widget.actions.upFallbackFocusNode;
        if (seekbar?.context != null) {
          seekbar!.requestFocus();
        } else if (fallback?.context != null) {
          fallback!.requestFocus();
        }
      }
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  Widget _buildPlayPauseButton(
    AppLocalizations l10n, {
    FocusNode? prev,
    FocusNode? next,
  }) {
    Widget iconButton(bool isPlaying) => PlayerControlButton(
      icon: isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
      tooltip: isPlaying ? l10n.playerPause : l10n.playerPlay,
      focusNode: _playPauseFocusNode,
      autofocus: true,
      iconSize: 28,
      buttonSize: 42,
      onKeyEvent: (node, event) => _handleKey(event, prev: prev, next: next),
      onTap: widget.actions.onTogglePlayPause,
    );

    final fixedIsPlaying = widget.isPlaying;
    if (fixedIsPlaying != null) return iconButton(fixedIsPlaying);

    final cast = widget.playerState!.cast;
    if (cast != null) {
      if (cast.isConnecting) {
        return DpadFocusable(
          focusNode: _playPauseFocusNode,
          autofocus: true,
          onKeyEvent: (node, event) =>
              _handleKey(event, prev: prev, next: next),
          onTap: null,
          scale: 1.1,
          borderRadius: AppTheme.radiusFull,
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
      return iconButton(cast.isPlaying);
    }

    final player = widget.playerState!.controller.player;
    return StreamBuilder<bool>(
      stream: player.stream.playing,
      initialData: player.state.playing,
      builder: (context, snapshot) =>
          iconButton(snapshot.data ?? player.state.playing),
    );
  }
}
