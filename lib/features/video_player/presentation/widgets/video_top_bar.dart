import 'package:cinemuse_app/core/application/l10n_provider.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/features/live_tv/application/live_tv_providers.dart';
import 'package:cinemuse_app/features/live_tv/domain/channel_model.dart';
import 'package:cinemuse_app/features/video_player/application/episode_name_provider.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/player_control_button.dart';
import 'package:cinemuse_app/shared/widgets/window_drag_area.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Title / channel info shown at the top of the player, with an optional
/// top-left Back button and optional top-right Cast button.
class VideoTopBar extends ConsumerWidget {
  final CinemaPlayerState? playerState;
  final String? title;
  final PlayerParams params;
  final Channel? channel;
  final bool isLive;
  final VoidCallback? onBackPressed;
  final FocusNode? backFocusNode;
  final VoidCallback? onCastPressed;
  final bool isCasting;
  final FocusNode? castFocusNode;
  final VoidCallback? onMoveDown;
  final VoidCallback? onCastInteraction;
  final bool isDraggable;
  final bool compact;

  const VideoTopBar({
    super.key,
    this.playerState,
    this.title,
    required this.params,
    this.channel,
    this.isLive = false,
    this.onBackPressed,
    this.backFocusNode,
    this.onCastPressed,
    this.isCasting = false,
    this.castFocusNode,
    this.onMoveDown,
    this.onCastInteraction,
    this.isDraggable = false,
    this.compact = false,
  }) : assert(playerState != null || title != null);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = ref.watch(localizationsProvider);
    final currentProgram = (isLive && channel != null)
        ? ref.watch(currentProgramProvider(channel!))
        : null;
    final playingHeight = playerState?.live.pictureSizes.playing;
    final decoration = BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppTheme.surfaceOverlay,
          AppTheme.surfaceOverlay.withValues(alpha: 0),
        ],
      ),
    );
    final bar = Stack(
      children: [
        Positioned.fill(
          child: isDraggable
              ? WindowDragArea(child: DecoratedBox(decoration: decoration))
              : DecoratedBox(decoration: decoration),
        ),
        SafeArea(
          top: !compact,
          left: !compact,
          right: !compact,
          bottom: false,
          child: Padding(
            padding: compact
                ? const EdgeInsets.symmetric(horizontal: 10, vertical: 8)
                : const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                if (onBackPressed != null) ...[
                  PlayerControlButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: l10n.commonGoBack,
                    focusNode: backFocusNode,
                    iconSize: compact ? 22 : 24,
                    buttonSize: compact ? 36 : 40,
                    onKeyEvent: (node, event) {
                      if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
                        return KeyEventResult.ignored;
                      }
                      if (event is KeyDownEvent) {
                        onCastInteraction?.call();
                      }
                      final key = event.logicalKey;
                      if (key == LogicalKeyboardKey.arrowDown) {
                        if (event is KeyDownEvent) onMoveDown?.call();
                        return KeyEventResult.handled;
                      }
                      if (key == LogicalKeyboardKey.arrowRight) {
                        if (event is KeyDownEvent && onCastPressed != null) {
                          castFocusNode?.requestFocus();
                        }
                        return KeyEventResult.handled;
                      }
                      if (key == LogicalKeyboardKey.arrowUp ||
                          key == LogicalKeyboardKey.arrowLeft) {
                        return KeyEventResult.handled;
                      }
                      return KeyEventResult.ignored;
                    },
                    onTap: () {
                      onCastInteraction?.call();
                      onBackPressed!();
                    },
                  ),
                  SizedBox(width: compact ? 8 : 12),
                ],
                if (isLive) ...[
                  if (channel != null) ...[
                    ClipRRect(
                      borderRadius: AppTheme.radiusMd,
                      child: Container(
                        color: AppTheme.borderSubtle,
                        padding: EdgeInsets.all(compact ? 2 : 3),
                        width: compact ? 26 : 34,
                        height: compact ? 26 : 34,
                        child: Image.network(
                          channel!.logo,
                          fit: BoxFit.contain,
                          cacheWidth: compact ? 52 : 68,
                          cacheHeight: compact ? 52 : 68,
                          errorBuilder: (_, _, _) => Icon(
                            Icons.tv_rounded,
                            color: AppTheme.textWhite,
                            size: compact ? 16 : 20,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: compact ? 8 : 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                channel?.name ?? title ?? playerState!.title,
                                style: TextStyle(
                                  color: AppTheme.textWhite,
                                  fontSize: compact ? 14 : 18,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'Outfit',
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            SizedBox(width: compact ? 6 : 8),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: compact ? 5 : 6,
                                vertical: compact ? 1 : 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.favorites.withValues(
                                  alpha: 0.2,
                                ),
                                borderRadius: AppTheme.radiusSm,
                                border: Border.all(
                                  color: AppTheme.favorites.withValues(
                                    alpha: 0.6,
                                  ),
                                  width: 0.8,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: compact ? 5 : 6,
                                    height: compact ? 5 : 6,
                                    decoration: const BoxDecoration(
                                      color: AppTheme.favorites,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    l10n.liveTvLive.toUpperCase(),
                                    style: TextStyle(
                                      color: AppTheme.favorites,
                                      fontSize: compact ? 9 : 10,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (playingHeight != null) ...[
                              const SizedBox(width: 6),
                              _PictureSizeBadge(
                                height: playingHeight,
                                compact: compact,
                              ),
                            ],
                          ],
                        ),
                        if (currentProgram != null) ...[
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  currentProgram.name,
                                  style: TextStyle(
                                    color: AppTheme.textWhite,
                                    fontSize: compact ? 11 : 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (!compact) ...[
                                const SizedBox(width: 8),
                                Text(
                                  currentProgram.timeRange,
                                  style: TextStyle(
                                    color: AppTheme.textWhite.withValues(
                                      alpha: 0.65,
                                    ),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ] else if (channel?.group != null &&
                            channel!.group!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            channel!.group!,
                            style: TextStyle(
                              color: AppTheme.textWhite.withValues(alpha: 0.65),
                              fontSize: compact ? 11 : 12,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                ] else ...[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title ?? playerState!.title,
                          style: const TextStyle(
                            color: AppTheme.textWhite,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (params.type == 'tv' &&
                            params.season != null &&
                            params.episode != null) ...[
                          const SizedBox(height: 2),
                          _EpisodeLine(params: params),
                        ],
                      ],
                    ),
                  ),
                ],
                if (onCastPressed != null) ...[
                  SizedBox(width: compact ? 8 : 12),
                  PlayerControlButton(
                    icon: isCasting
                        ? Icons.cast_connected_rounded
                        : Icons.cast_rounded,
                    iconColor: isCasting ? AppTheme.accent : null,
                    tooltip: l10n.castConnectDevice,
                    focusNode: castFocusNode,
                    iconSize: compact ? 22 : 24,
                    buttonSize: compact ? 36 : 40,
                    onKeyEvent: (node, event) {
                      if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
                        return KeyEventResult.ignored;
                      }
                      if (event is KeyDownEvent) {
                        onCastInteraction?.call();
                      }
                      final key = event.logicalKey;
                      if (key == LogicalKeyboardKey.arrowDown) {
                        if (event is KeyDownEvent) onMoveDown?.call();
                        return KeyEventResult.handled;
                      }
                      if (key == LogicalKeyboardKey.arrowLeft) {
                        if (event is KeyDownEvent && onBackPressed != null) {
                          backFocusNode?.requestFocus();
                        }
                        return KeyEventResult.handled;
                      }
                      if (key == LogicalKeyboardKey.arrowUp ||
                          key == LogicalKeyboardKey.arrowRight) {
                        return KeyEventResult.handled;
                      }
                      return KeyEventResult.ignored;
                    },
                    onTap: () {
                      onCastInteraction?.call();
                      onCastPressed!();
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
    if (isDraggable) return bar;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onCastInteraction ?? () {},
      child: bar,
    );
  }
}

/// "Season 2, Episode 4 - Name". A name the caller didn't pass is looked up
/// on TMDB (REV-291).
class _EpisodeLine extends ConsumerWidget {
  final PlayerParams params;

  const _EpisodeLine({required this.params});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = ref.watch(localizationsProvider);
    final tmdbId = int.tryParse(params.queryId);
    final name =
        params.episodeTitle ??
        (tmdbId == null
            ? null
            : ref
                  .watch(
                    episodeNameProvider((
                      tmdbId: tmdbId,
                      season: params.season!,
                      episode: params.episode!,
                    )),
                  )
                  .value);
    return Text(
      '${l10n.detailsSeasonNumber(params.season!)}, ${l10n.detailsEpisodeNumber(params.episode!)}${name != null ? ' - $name' : ''}',
      style: TextStyle(
        color: AppTheme.textWhite.withValues(alpha: 0.7),
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// The live picture size on screen now, next to LIVE: "720p" after Auto
/// lowered it.
class _PictureSizeBadge extends StatelessWidget {
  final int height;
  final bool compact;

  const _PictureSizeBadge({required this.height, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 5 : 6,
        vertical: compact ? 1 : 2,
      ),
      decoration: BoxDecoration(
        color: AppTheme.textWhite.withValues(alpha: 0.1),
        borderRadius: AppTheme.radiusSm,
        border: Border.all(
          color: AppTheme.textWhite.withValues(alpha: 0.4),
          width: 0.8,
        ),
      ),
      child: Text(
        LivePictureSizes.label(height),
        style: TextStyle(
          color: AppTheme.textWhite,
          fontSize: compact ? 9 : 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}
