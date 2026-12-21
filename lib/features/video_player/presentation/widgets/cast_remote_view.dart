import 'package:cached_network_image/cached_network_image.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/features/live_tv/application/live_tv_providers.dart';
import 'package:cinemuse_app/features/video_player/application/player_provider.dart';
import 'package:cinemuse_app/features/video_player/domain/cast_models.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/features/video_player/presentation/helpers/player_channel_input_coordinator.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/cast_sheets.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/overlays/live_tv_channel_drawer.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/player_seekbar.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/app_back_button.dart';
import 'package:cinemuse_app/shared/widgets/dpad_focusable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Full-screen remote control shown while casting VOD or Live TV to a Cast
/// receiver.
class CastRemoteView extends ConsumerStatefulWidget {
  final CinemaPlayerState playerState;
  final PlayerParams params;
  final VoidCallback onBackPressed;

  const CastRemoteView({
    super.key,
    required this.playerState,
    required this.params,
    required this.onBackPressed,
  });

  @override
  ConsumerState<CastRemoteView> createState() => _CastRemoteViewState();
}

class _CastRemoteViewState extends ConsumerState<CastRemoteView> {
  final _channelCoordinator = PlayerChannelInputCoordinator();

  CastPlayback get _cast => widget.playerState.cast!;

  Duration _clampToRemote(Duration target) {
    if (target < Duration.zero) return Duration.zero;
    final end = _cast.duration;
    return end > Duration.zero && target > end ? end : target;
  }

  @override
  Widget build(BuildContext context) {
    final notifier = ref.read(playerControllerProvider(widget.params).notifier);
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final cast = _cast;
    final isLive = widget.playerState.isLive;
    final channel = widget.playerState.live.channel;
    final currentProgram = isLive && channel != null
        ? ref.watch(currentProgramProvider(channel))
        : null;
    final castableCount = widget.playerState.availableStreams
        .where((s) => s.isCastable)
        .length;
    final statusText = cast.isConnecting
        ? l10n.castConnecting(cast.device.name)
        : l10n.castCastingTo(cast.device.name);

    return Scaffold(
      backgroundColor: AppTheme.primary,
      body: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppTheme.accent.withValues(alpha: 0.2),
                    AppTheme.primary,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      AppBackButton(onTap: widget.onBackPressed),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          statusText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ),
                      if (isLive)
                        _CastIconAction(
                          icon: Icons.view_list_rounded,
                          tooltip: l10n.playerChannelList,
                          onTap: () => ref
                              .read(liveTvChannelOverlayProvider.notifier)
                              .set(true),
                        )
                      else if (castableCount > 1)
                        _CastIconAction(
                          icon: Icons.high_quality_rounded,
                          tooltip: l10n.castSources,
                          onTap: () => showCastSourcesSheet(
                            context: context,
                            ref: ref,
                            playerState: widget.playerState,
                            params: widget.params,
                          ),
                        ),
                    ],
                  ),
                ),
                const Spacer(),
                Flexible(
                  child: _CastArtwork(
                    isLive: isLive,
                    imageUrl: isLive
                        ? channel?.logo
                        : widget.playerState.posterUrl,
                  ),
                ),
                const SizedBox(height: 24),
                _CastTitleBlock(
                  title: widget.playerState.title,
                  isLive: isLive,
                  programName: currentProgram?.name,
                  params: widget.params,
                ),
                const SizedBox(height: 16),
                if (!isLive)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: _CastTimeline(
                      position: cast.position,
                      duration: cast.duration,
                      onSeek: notifier.seek,
                    ),
                  ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 12,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _CastIconAction(
                        icon: isLive
                            ? Icons.skip_previous_rounded
                            : Icons.replay_10,
                        tooltip: isLive
                            ? l10n.playerPreviousChannel
                            : l10n.playerSkipBackward,
                        iconSize: 38,
                        buttonSize: 56,
                        onTap: isLive
                            ? () => _channelCoordinator.zapPreviousChannel(
                                ref: ref,
                                currentChannel: channel,
                              )
                            : () => notifier.seek(
                                _clampToRemote(
                                  cast.position - const Duration(seconds: 10),
                                ),
                              ),
                      ),
                      _CastPlayButton(
                        isConnecting: cast.isConnecting,
                        isPlaying: cast.isPlaying,
                        onTap: cast.isConnecting
                            ? null
                            : () => cast.isPlaying
                                  ? notifier.pause()
                                  : notifier.play(),
                      ),
                      _CastIconAction(
                        icon: isLive
                            ? Icons.skip_next_rounded
                            : Icons.forward_10,
                        tooltip: isLive
                            ? l10n.playerNextChannel
                            : l10n.playerSkipForward,
                        iconSize: 38,
                        buttonSize: 56,
                        onTap: isLive
                            ? () => _channelCoordinator.zapNextChannel(
                                ref: ref,
                                currentChannel: channel,
                              )
                            : () => notifier.seek(
                                _clampToRemote(
                                  cast.position + const Duration(seconds: 10),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Row(
                    children: [
                      _CastIconAction(
                        icon: cast.isMuted || cast.volumeLevel == 0
                            ? Icons.volume_off_rounded
                            : Icons.volume_up_rounded,
                        tooltip: l10n.castVolume,
                        color: AppTheme.textSecondary,
                        onTap: notifier.toggleCastMute,
                      ),
                      Expanded(
                        child: _CastVolumeSlider(
                          volumeLevel: cast.isMuted ? 0.0 : cast.volumeLevel,
                          onChanged: notifier.setCastVolume,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 4,
                  ),
                  child: Wrap(
                    spacing: 12,
                    alignment: WrapAlignment.center,
                    children: [
                      if (cast.audioTracks.isNotEmpty)
                        _CastChipAction(
                          icon: Icons.audiotrack_rounded,
                          label: l10n.castAudioTracks,
                          onTap: () => showCastAudioSheet(
                            context: context,
                            ref: ref,
                            cast: cast,
                            params: widget.params,
                          ),
                        ),
                      if (!isLive || cast.textTracks.isNotEmpty)
                        _CastChipAction(
                          icon: Icons.subtitles_rounded,
                          label: l10n.castSubtitles,
                          onTap: () => showCastSubtitlesSheet(
                            context: context,
                            ref: ref,
                            cast: cast,
                            isLive: isLive,
                            params: widget.params,
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 24, top: 4),
                  child: _CastChipAction(
                    icon: Icons.stop,
                    label: l10n.commonStopCasting,
                    color: theme.colorScheme.error,
                    onTap: notifier.stopCasting,
                  ),
                ),
              ],
            ),
          ),
          if (isLive)
            LiveTvChannelDrawer(
              onClose: () =>
                  ref.read(liveTvChannelOverlayProvider.notifier).set(false),
            ),
        ],
      ),
    );
  }
}

class _CastArtwork extends StatelessWidget {
  final bool isLive;
  final String? imageUrl;

  const _CastArtwork({required this.isLive, this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      isLive ? Icons.live_tv_rounded : Icons.movie_rounded,
      size: isLive ? 64 : 72,
      color: AppTheme.borderSubtle,
    );
    return Container(
      width: isLive ? 220 : 190,
      height: isLive ? 160 : 285,
      padding: isLive ? const EdgeInsets.all(24) : EdgeInsets.zero,
      decoration: BoxDecoration(
        color: AppTheme.surfaceOverlay,
        borderRadius: AppTheme.radiusMd,
        boxShadow: [
          BoxShadow(
            color: AppTheme.accentGlow,
            blurRadius: 40,
            spreadRadius: 2,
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

class _CastTitleBlock extends StatelessWidget {
  final String title;
  final bool isLive;
  final String? programName;
  final PlayerParams params;

  const _CastTitleBlock({
    required this.title,
    required this.isLive,
    this.programName,
    required this.params,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        children: [
          if (isLive) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.favorites.withValues(alpha: 0.2),
                borderRadius: AppTheme.radiusSm,
                border: Border.all(color: AppTheme.favorites),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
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
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium?.copyWith(
              color: AppTheme.textWhite,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (isLive && programName != null && programName!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              programName!,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                color: AppTheme.textMuted,
              ),
            ),
          ] else if (!isLive &&
              params.type == 'tv' &&
              params.season != null &&
              params.episode != null) ...[
            const SizedBox(height: 4),
            Text(
              l10n.castSeasonEpisode(params.season!, params.episode!),
              style: theme.textTheme.titleMedium?.copyWith(
                color: AppTheme.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CastIconAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final double iconSize;
  final double buttonSize;
  final Color color;

  const _CastIconAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.iconSize = 24,
    this.buttonSize = 44,
    this.color = AppTheme.textWhite,
  });

  @override
  Widget build(BuildContext context) {
    return DpadFocusable(
      tooltip: tooltip,
      onTap: onTap,
      borderRadius: BorderRadius.circular(buttonSize / 2),
      scale: 1.08,
      child: SizedBox(
        width: buttonSize,
        height: buttonSize,
        child: Icon(icon, size: iconSize, color: color),
      ),
    );
  }
}

class _CastPlayButton extends StatelessWidget {
  final bool isConnecting;
  final bool isPlaying;
  final VoidCallback? onTap;

  const _CastPlayButton({
    required this.isConnecting,
    required this.isPlaying,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return DpadFocusable(
      autofocus: true,
      tooltip: isPlaying ? l10n.playerPause : l10n.playerPlay,
      onTap: onTap,
      borderRadius: AppTheme.radiusFull,
      scale: 1.08,
      child: Container(
        width: 80,
        height: 80,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppTheme.accent,
        ),
        alignment: Alignment.center,
        child: isConnecting
            ? const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: AppTheme.primary,
                ),
              )
            : Icon(
                isPlaying ? Icons.pause : Icons.play_arrow,
                size: 48,
                color: AppTheme.primary,
              ),
      ),
    );
  }
}

class _CastChipAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  const _CastChipAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = AppTheme.textWhite,
  });

  @override
  Widget build(BuildContext context) {
    return DpadFocusable(
      onTap: onTap,
      borderRadius: AppTheme.radiusMd,
      scale: 1.04,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(color: color, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}

class _CastTimeline extends StatefulWidget {
  final Duration position;
  final Duration duration;
  final ValueChanged<Duration> onSeek;

  const _CastTimeline({
    required this.position,
    required this.duration,
    required this.onSeek,
  });

  @override
  State<_CastTimeline> createState() => _CastTimelineState();
}

class _CastTimelineState extends State<_CastTimeline> {
  double? _shownSeconds;
  bool _isDragging = false;

  @override
  void didUpdateWidget(_CastTimeline oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isDragging && widget.position != oldWidget.position) {
      _shownSeconds = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final max = widget.duration.inSeconds.toDouble().clamp(
      1.0,
      double.infinity,
    );
    final value = _shownSeconds ?? widget.position.inSeconds.toDouble();
    return Column(
      children: [
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 4,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            activeTrackColor: AppTheme.accent,
            inactiveTrackColor: AppTheme.borderSubtle,
            thumbColor: AppTheme.accent,
          ),
          child: Slider(
            value: value.clamp(0.0, max),
            max: max,
            onChangeStart: (_) => _isDragging = true,
            onChanged: (v) => setState(() => _shownSeconds = v),
            onChangeEnd: (v) {
              _isDragging = false;
              widget.onSeek(Duration(seconds: v.toInt()));
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                formatPlaybackTime(widget.position),
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                ),
              ),
              Text(
                formatPlaybackTime(widget.duration),
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CastVolumeSlider extends StatefulWidget {
  final double volumeLevel;
  final ValueChanged<double> onChanged;

  const _CastVolumeSlider({required this.volumeLevel, required this.onChanged});

  @override
  State<_CastVolumeSlider> createState() => _CastVolumeSliderState();
}

class _CastVolumeSliderState extends State<_CastVolumeSlider> {
  double? _dragValue;

  @override
  void didUpdateWidget(_CastVolumeSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_dragValue == null && widget.volumeLevel != oldWidget.volumeLevel) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: 3,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
        activeTrackColor: AppTheme.textWhite,
        inactiveTrackColor: AppTheme.borderSubtle,
        thumbColor: AppTheme.textWhite,
      ),
      child: Slider(
        value: (_dragValue ?? widget.volumeLevel).clamp(0.0, 1.0),
        onChanged: (v) => setState(() => _dragValue = v),
        onChangeEnd: (v) {
          setState(() => _dragValue = null);
          widget.onChanged(v);
        },
      ),
    );
  }
}
