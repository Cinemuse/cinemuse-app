import 'package:flutter/material.dart';

import 'package:media_kit_video/media_kit_video.dart' as mkv;
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/services/system/phone_orientation.dart';
import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/features/live_tv/domain/channel_model.dart';
import 'package:cinemuse_app/features/live_tv/presentation/widgets/live_unavailable_message.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/custom_video_controls.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/player_settings_panel.dart';

import 'package:cinemuse_app/features/video_player/presentation/widgets/web_live_player.dart';

import 'package:cinemuse_app/features/video_player/domain/cast_models.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cinemuse_app/shared/widgets/dpad_focusable.dart';
import 'package:cinemuse_app/features/navigation/application/nav_providers.dart';

/// The live video player section with custom controls overlay.
class LivePlayerSection extends ConsumerWidget {
  final Channel? channel;
  final AsyncValue<CinemaPlayerState>? playerState;
  final ValueChanged<Channel>? onChannelNumberFound;
  final VoidCallback? onExpand;
  final Future<void> Function(PlayerSettingsKind kind)? onSettingsPressed;
  final FocusNode? focusNode;

  /// True while [VideoPlayerScreen] is open over the mini-player so two video
  /// widgets never bind to the same [mkv.VideoController]; in a browser also
  /// on the other tabs, where the channel stops.
  final bool isSuspended;

  const LivePlayerSection({
    super.key,
    required this.channel,
    required this.playerState,
    this.onChannelNumberFound,
    this.onExpand,
    this.onSettingsPressed,
    this.focusNode,
    this.isSuspended = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final radius = BorderRadius.circular(12);

    final playerWidget = ClipRRect(
      borderRadius: radius,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.primary,
          borderRadius: radius,
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: isSuspended
            ? const ColoredBox(color: AppTheme.primary)
            : !PlatformInfo.supportsNativePlayer && channel != null
            ? WebLivePlayer(
                channel: channel!,
                onExpand: onExpand ?? () {},
                onChannelNumberFound: onChannelNumberFound ?? (_) {},
              )
            : playerState == null
            ? _buildPlaceholder(l10n)
            : playerState!.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => const LiveUnavailableMessage(),
                data: (state) {
                  // Error first: a failure with no stream must not spin
                  // forever (REV-139).
                  if (state.error != null) {
                    return const LiveUnavailableMessage();
                  }
                  if (state.isCasting) {
                    return _buildCastingState(l10n, state.cast!);
                  }
                  if (state.isResolving || state.currentStream == null) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  return mkv.Video(
                    controller: state.controller,
                    filterQuality: FilterQuality.none,
                    onExitFullscreen: PhoneOrientation.exitFullscreen,
                    controls: (videoState) => CustomVideoControls(
                      playerState: state,
                      channel: channel,
                      videoState: videoState,
                      params: const PlayerParams('livetv_session', 'livetv'),
                      isLive: true,
                      onChannelNumberFound: onChannelNumberFound,
                      onSettingsPressed: onSettingsPressed ?? (_) async {},
                      isMiniPlayer: true,
                      onExpand: onExpand,
                    ),
                  );
                },
              ),
      ),
    );

    return DpadFocusable(
      focusNode: focusNode,
      borderRadius: BorderRadius.circular(12),
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
          final focusNavbar = ref.read(topNavbarFocusActionProvider);
          if (focusNavbar != null) {
            focusNavbar();
            return KeyEventResult.handled;
          }
        }
        if (event.logicalKey == LogicalKeyboardKey.enter ||
            event.logicalKey == LogicalKeyboardKey.select) {
          onExpand?.call();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: playerWidget,
    );
  }

  Widget _buildCastingState(AppLocalizations l10n, CastPlayback cast) {
    final statusText = cast.isConnecting
        ? l10n.castConnecting(cast.device.name)
        : l10n.castCastingTo(cast.device.name);
    return Container(
      color: AppTheme.surface.withValues(alpha: 0.8),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cast_connected_rounded,
            color: AppTheme.accent,
            size: 36,
          ),
          const SizedBox(height: 10),
          Text(
            statusText,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppTheme.textWhite,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder(AppLocalizations l10n) {
    return Container(
      color: AppTheme.surface.withValues(alpha: 0.5),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.live_tv_rounded,
              color: AppTheme.textMuted.withValues(alpha: 0.5),
              size: 48,
            ),
            const SizedBox(height: 12),
            Text(
              l10n.liveTvSelectChannel,
              style: TextStyle(
                color: AppTheme.textMuted.withValues(alpha: 0.7),
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
