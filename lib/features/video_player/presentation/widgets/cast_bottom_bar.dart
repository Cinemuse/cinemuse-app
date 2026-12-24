import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/presentation/theme/breakpoints.dart';
import 'package:cinemuse_app/features/video_player/domain/cast_models.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/features/video_player/presentation/helpers/playback_control_actions.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/player_seekbar.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/video_playback_controls.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/dpad_focusable.dart';
import 'package:flutter/material.dart';

/// Bottom control bar for [CastRemoteView].
///
/// On desktop/wide windows it reuses [VideoPlaybackControls] verbatim so the
/// bar matches local playback identically. On compact/mobile windows it omits
/// the volume bar and stop button and places larger settings buttons centered
/// below the transport controls.
class CastBottomBar extends StatefulWidget {
  final CinemaPlayerState playerState;
  final CastPlayback cast;
  final bool isLive;
  final PlaybackControlActions desktopActions;
  final FocusNode? seekbarFocusNode;
  final FocusNode? seekbarUpFocusNode;
  final ValueChanged<Duration> onSeek;
  final VoidCallback onTogglePlayPause;
  final VoidCallback onSkipBackward;
  final VoidCallback onSkipForward;
  final VoidCallback onPreviousChannel;
  final VoidCallback onNextChannel;
  final VoidCallback onOpenChannelList;
  final VoidCallback onOpenSources;
  final VoidCallback onOpenTracks;

  const CastBottomBar({
    super.key,
    required this.playerState,
    required this.cast,
    required this.isLive,
    required this.desktopActions,
    this.seekbarFocusNode,
    this.seekbarUpFocusNode,
    required this.onSeek,
    required this.onTogglePlayPause,
    required this.onSkipBackward,
    required this.onSkipForward,
    required this.onPreviousChannel,
    required this.onNextChannel,
    required this.onOpenChannelList,
    required this.onOpenSources,
    required this.onOpenTracks,
  });

  @override
  State<CastBottomBar> createState() => _CastBottomBarState();
}

class _CastBottomBarState extends State<CastBottomBar> {
  double? _shownSeconds;
  bool _isDragging = false;

  @override
  void didUpdateWidget(CastBottomBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isDragging && widget.cast.position != oldWidget.cast.position) {
      _shownSeconds = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isCompact = Breakpoints.isCompact(context);
    final castableCount = widget.playerState.availableStreams
        .where((s) => s.isCastable)
        .length;
    final showTracks =
        !widget.isLive ||
        widget.cast.audioTracks.isNotEmpty ||
        widget.cast.textTracks.isNotEmpty;
    final rawDuration = widget.cast.duration < Duration.zero
        ? Duration.zero
        : widget.cast.duration;
    final displayedPosition = _shownSeconds != null
        ? Duration(seconds: _shownSeconds!.toInt())
        : widget.cast.position;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          stops: const [0.0, 0.55, 1.0],
          colors: [
            AppTheme.primary.withValues(alpha: 0.92),
            AppTheme.primary.withValues(alpha: 0.65),
            AppTheme.primary.withValues(alpha: 0),
          ],
        ),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 16 : 24,
        vertical: 12,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!widget.isLive)
            VodSeekbar(
              position: displayedPosition,
              duration: rawDuration,
              seekbarFocusNode: widget.seekbarFocusNode,
              playPauseFocusNode: widget.desktopActions.playPauseFocusNode,
              upFocusNode: widget.seekbarUpFocusNode,
              onChangeStart: (_) => _isDragging = true,
              onChanged: (v) => setState(() => _shownSeconds = v),
              onChangeEnd: (v) {
                _isDragging = false;
                widget.onSeek(Duration(seconds: v.toInt()));
              },
            )
          else if (!isCompact)
            const SizedBox(height: 8),
          if (isCompact)
            _buildMobileControls(
              l10n,
              castableCount: castableCount,
              showTracks: showTracks,
            )
          else
            VideoPlaybackControls(
              playerState: widget.playerState,
              actions: widget.desktopActions,
            ),
        ],
      ),
    );
  }

  Widget _buildMobileControls(
    AppLocalizations l10n, {
    required int castableCount,
    required bool showTracks,
  }) {
    final cast = widget.cast;
    final showPrimarySettings = widget.isLive || castableCount > 0;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _CastBarButton(
                icon: widget.isLive
                    ? Icons.skip_previous_rounded
                    : Icons.replay_10_rounded,
                tooltip: widget.isLive
                    ? l10n.playerPreviousChannel
                    : l10n.playerSkipBackward,
                iconSize: 28,
                buttonSize: 48,
                onTap: widget.isLive
                    ? widget.onPreviousChannel
                    : widget.onSkipBackward,
              ),
              const SizedBox(width: 24),
              _CastPlayPauseButton(
                isConnecting: cast.isConnecting,
                isPlaying: cast.isPlaying,
                tooltip: cast.isPlaying ? l10n.playerPause : l10n.playerPlay,
                onTap: cast.isConnecting ? null : widget.onTogglePlayPause,
              ),
              const SizedBox(width: 24),
              _CastBarButton(
                icon: widget.isLive
                    ? Icons.skip_next_rounded
                    : Icons.forward_10_rounded,
                tooltip: widget.isLive
                    ? l10n.playerNextChannel
                    : l10n.playerSkipForward,
                iconSize: 28,
                buttonSize: 48,
                onTap: widget.isLive
                    ? widget.onNextChannel
                    : widget.onSkipForward,
              ),
            ],
          ),
          if (showPrimarySettings || showTracks) ...[
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.isLive)
                  _CastBarButton(
                    icon: Icons.view_list_rounded,
                    tooltip: l10n.playerChannelList,
                    iconSize: 26,
                    buttonSize: 52,
                    isFrosted: true,
                    onTap: widget.onOpenChannelList,
                  )
                else if (castableCount > 0)
                  _CastBarButton(
                    icon: Icons.high_quality_rounded,
                    tooltip: l10n.playerQuality,
                    iconSize: 26,
                    buttonSize: 52,
                    isFrosted: true,
                    onTap: widget.onOpenSources,
                  ),
                if (showPrimarySettings && showTracks)
                  const SizedBox(width: 24),
                if (showTracks)
                  _CastBarButton(
                    icon: Icons.subtitles_rounded,
                    tooltip: l10n.playerTracks,
                    iconSize: 26,
                    buttonSize: 52,
                    isFrosted: true,
                    onTap: widget.onOpenTracks,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CastPlayPauseButton extends StatelessWidget {
  final bool isConnecting;
  final bool isPlaying;
  final String tooltip;
  final VoidCallback? onTap;

  const _CastPlayPauseButton({
    required this.isConnecting,
    required this.isPlaying,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return DpadFocusable(
      autofocus: true,
      onTap: onTap,
      scale: 1.1,
      borderRadius: BorderRadius.circular(28),
      builder: (context, isFocused, isHovered, _) {
        return Tooltip(
          message: tooltip,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: (isFocused || isHovered)
                  ? AppTheme.accentHover
                  : AppTheme.accent,
              boxShadow: AppTheme.shadowAccentGlow,
            ),
            alignment: Alignment.center,
            child: isConnecting
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppTheme.primary,
                    ),
                  )
                : Icon(
                    isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: AppTheme.primary,
                    size: 32,
                  ),
          ),
        );
      },
      child: const SizedBox.shrink(),
    );
  }
}

class _CastBarButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final double iconSize;
  final double buttonSize;
  final bool isFrosted;

  const _CastBarButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.iconSize = 24,
    this.buttonSize = 40,
    this.isFrosted = false,
  });

  @override
  Widget build(BuildContext context) {
    final baseColor = AppTheme.textWhite.withValues(alpha: 0.9);

    return DpadFocusable(
      onTap: onTap,
      scale: 1.1,
      borderRadius: BorderRadius.circular(buttonSize / 2),
      builder: (context, isFocused, isHovered, _) {
        final active = isFocused || isHovered;
        return Tooltip(
          message: tooltip,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: buttonSize,
            height: buttonSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active
                  ? AppTheme.accent.withValues(alpha: 0.22)
                  : (isFrosted ? AppTheme.glass.withValues(alpha: 0.65) : null),
              border: active
                  ? Border.all(color: AppTheme.borderSubtle, width: 1.5)
                  : (isFrosted
                        ? Border.all(color: AppTheme.borderSubtle, width: 1)
                        : null),
            ),
            alignment: Alignment.center,
            child: Icon(
              icon,
              color: active ? AppTheme.textWhite : baseColor,
              size: iconSize,
            ),
          ),
        );
      },
      child: const SizedBox.shrink(),
    );
  }
}
