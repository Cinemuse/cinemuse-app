import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/features/video_player/presentation/helpers/player_layout_mode.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';

/// Centered play icon shown when the player is paused and controls are visible.
/// On touch screens and narrow windows, this shows the main playback controls
/// (Play/Pause, and ±10s seek or previous/next channel).
class PlayPauseOverlay extends StatelessWidget {
  /// Touch phones and tablets. Not by width: a phone in landscape is as wide
  /// as a TV, and Android TV has no touch screen.
  static bool get isTouchLayout => PlayerLayoutMode.isTouchPlatform;

  final Player? player;
  final bool? isPlaying;
  final bool visible;
  final VoidCallback onTogglePlayPause;
  final ValueChanged<bool> onSkip;
  final VoidCallback? onPreviousChannel;
  final VoidCallback? onNextChannel;
  final int seekAmount;
  final bool showSeekIndicator;
  final bool isLive;
  final bool compact;

  /// False when there is nothing to play: only the side buttons show.
  final bool showsPlayPause;

  const PlayPauseOverlay({
    super.key,
    this.player,
    this.isPlaying,
    required this.visible,
    required this.onTogglePlayPause,
    required this.onSkip,
    this.onPreviousChannel,
    this.onNextChannel,
    this.seekAmount = 0,
    this.showSeekIndicator = false,
    this.isLive = false,
    this.compact = false,
    this.showsPlayPause = true,
  }) : assert(player != null || isPlaying != null);

  @override
  Widget build(BuildContext context) {
    final player = this.player;
    if (player == null) {
      return Center(child: _buildContent(context, isPlaying!));
    }
    return Center(
      child: StreamBuilder<bool>(
        stream: player.stream.playing,
        initialData: player.state.playing,
        builder: (context, snapshot) =>
            _buildContent(context, snapshot.data ?? player.state.playing),
      ),
    );
  }

  Widget _buildContent(BuildContext context, bool isPlaying) {
    final isCompactUi = PlayerLayoutMode.isCompactControls(context);
    if (compact || isCompactUi) {
      final l10n = AppLocalizations.of(context)!;
      final showSideButtons = !compact && isCompactUi;
      return IgnorePointer(
        ignoring: !visible,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (showSideButtons) ...[
              if (isLive)
                _CenterActionButton(
                  icon: Icons.skip_previous_rounded,
                  tooltip: l10n.playerPreviousChannel,
                  onTap: onPreviousChannel ?? () {},
                )
              else
                _SeekButton(
                  isForward: false,
                  isActive: showSeekIndicator && seekAmount < 0,
                  seekAmount: seekAmount,
                  onSkip: () => onSkip(false),
                ),
              const SizedBox(width: 24),
            ],
            if (showsPlayPause)
              Container(
                padding: EdgeInsets.all(compact ? 8 : 12),
                decoration: const BoxDecoration(
                  color: AppTheme.surfaceOverlay,
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  tooltip: isPlaying ? l10n.playerPause : l10n.playerPlay,
                  constraints: compact
                      ? const BoxConstraints(minWidth: 44, minHeight: 44)
                      : null,
                  padding: compact ? EdgeInsets.zero : null,
                  icon: Icon(
                    isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: AppTheme.textWhite,
                  ),
                  iconSize: compact ? 30 : 48,
                  onPressed: onTogglePlayPause,
                ),
              ),
            if (showSideButtons) ...[
              const SizedBox(width: 24),
              if (isLive)
                _CenterActionButton(
                  icon: Icons.skip_next_rounded,
                  tooltip: l10n.playerNextChannel,
                  onTap: onNextChannel ?? () {},
                )
              else
                _SeekButton(
                  isForward: true,
                  isActive: showSeekIndicator && seekAmount > 0,
                  seekAmount: seekAmount,
                  onSkip: () => onSkip(true),
                ),
            ],
          ],
        ),
      );
    }

    // Desktop / TV behavior
    if (!isPlaying && visible && showsPlayPause) {
      final scrim = Theme.of(context).colorScheme.scrim;
      return IgnorePointer(
        ignoring: true,
        child: Icon(
          Icons.play_arrow_rounded,
          color: AppTheme.textWhite.withValues(alpha: 0.95),
          size: 64,
          shadows: [
            BoxShadow(color: scrim.withValues(alpha: 0.54), blurRadius: 18),
          ],
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

class _CenterActionButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _CenterActionButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          mouseCursor: AppTheme.clickCursor,
          borderRadius: AppTheme.radiusFull,
          onTap: onTap,
          child: Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            child: Icon(icon, color: AppTheme.textWhite, size: 44),
          ),
        ),
      ),
    );
  }
}

class _SeekButton extends StatelessWidget {
  final bool isForward;
  final bool isActive;
  final int seekAmount;
  final VoidCallback onSkip;

  const _SeekButton({
    required this.isForward,
    required this.isActive,
    required this.seekAmount,
    required this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        mouseCursor: AppTheme.clickCursor,
        borderRadius: AppTheme.radiusFull,
        onTap: onSkip,
        child: Container(
          width: 80,
          height: 80,
          alignment: Alignment.center,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 150),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.8, end: 1.0).animate(animation),
                child: child,
              ),
            ),
            child: isActive
                ? Column(
                    key: const ValueKey('active'),
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        isForward
                            ? Icons.fast_forward_rounded
                            : Icons.fast_rewind_rounded,
                        color: AppTheme.textWhite,
                        size: 36,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isForward ? '+${seekAmount}s' : '${seekAmount}s',
                        style: const TextStyle(
                          color: AppTheme.textWhite,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  )
                : Icon(
                    isForward
                        ? Icons.forward_10_rounded
                        : Icons.replay_10_rounded,
                    key: const ValueKey('inactive'),
                    color: AppTheme.textWhite,
                    size: 48,
                  ),
          ),
        ),
      ),
    );
  }
}
