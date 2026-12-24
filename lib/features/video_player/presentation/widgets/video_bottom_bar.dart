import 'package:flutter/material.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/features/video_player/presentation/helpers/playback_control_actions.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/video_playback_controls.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/player_seekbar.dart';

/// Bottom bar overlay containing the timeline seekbar (Live TV or VOD)
/// and playback controls.
class VideoBottomBar extends StatelessWidget {
  final CinemaPlayerState playerState;
  final Duration? virtualPosition;
  final bool dragging;
  final ValueChanged<double> onChangeStart;
  final ValueChanged<double> onChangeEnd;
  final ValueChanged<double> onChanged;
  final PlaybackControlActions actions;
  final FocusNode? seekbarUpFocusNode;
  final bool compact;

  const VideoBottomBar({
    super.key,
    required this.playerState,
    this.virtualPosition,
    required this.dragging,
    required this.onChangeStart,
    required this.onChangeEnd,
    required this.onChanged,
    required this.actions,
    this.seekbarUpFocusNode,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final player = playerState.controller.player;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: actions.onResetHideTimer ?? () {},
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              AppTheme.primary.withValues(alpha: 0.87),
              AppTheme.primary.withValues(alpha: 0),
            ],
          ),
        ),
        padding: compact
            ? const EdgeInsets.symmetric(horizontal: 10, vertical: 6)
            : const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: SafeArea(
          top: false,
          left: !compact,
          right: !compact,
          bottom: !compact,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!compact)
                // Seekbar (VOD or Live TV)
                RepaintBoundary(
                  child: StreamBuilder<Duration>(
                    stream: player.stream.position,
                    builder: (context, snapshot) {
                      final rawDuration = player.state.duration;
                      final position =
                          virtualPosition ?? snapshot.data ?? Duration.zero;

                      if (actions.isLive) {
                        return LiveTvSeekbar(
                          rawDuration: rawDuration,
                          position: position,
                          dragging: dragging,
                          seekbarFocusNode: actions.seekbarFocusNode,
                          playPauseFocusNode: actions.playPauseFocusNode,
                          upFocusNode: seekbarUpFocusNode,
                          onChangeStart: onChangeStart,
                          onChanged: onChanged,
                          onChangeEnd: onChangeEnd,
                          onInteraction: actions.onResetHideTimer,
                        );
                      }

                      return VodSeekbar(
                        position: position,
                        duration: rawDuration,
                        seekbarFocusNode: actions.seekbarFocusNode,
                        playPauseFocusNode: actions.playPauseFocusNode,
                        upFocusNode: seekbarUpFocusNode,
                        onChangeStart: onChangeStart,
                        onChanged: onChanged,
                        onChangeEnd: onChangeEnd,
                        onInteraction: actions.onResetHideTimer,
                      );
                    },
                  ),
                ),

              // Bottom Controls Row
              VideoPlaybackControls(
                playerState: playerState,
                actions: actions,
                compact: compact,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
