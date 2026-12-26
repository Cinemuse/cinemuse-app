import 'dart:async';

import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/core/services/system/app_full_screen.dart';
import 'package:cinemuse_app/core/services/system/phone_orientation.dart';
import 'package:cinemuse_app/core/error/error_mappers.dart';
import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:cinemuse_app/features/navigation/domain/web_route.dart';
import 'package:cinemuse_app/features/video_player/application/player_provider.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/features/video_player/presentation/helpers/player_channel_input_coordinator.dart';
import 'package:cinemuse_app/features/video_player/presentation/helpers/player_snack_messages.dart';
import 'package:cinemuse_app/features/video_player/presentation/helpers/player_window_coordinator.dart';
import 'package:cinemuse_app/features/video_player/presentation/web_live_player_screen.dart';
import 'package:cinemuse_app/features/video_player/presentation/web_video_player_view.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/overlays/resolving_overlay.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/custom_video_controls.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/player_settings_panel.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/cast_remote_view.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/player_error_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/features/settings/application/local_settings_service.dart';
import 'package:cinemuse_app/features/live_tv/domain/channel_model.dart';
import 'package:cinemuse_app/features/live_tv/application/live_tv_providers.dart';
import 'package:cinemuse_app/features/live_tv/presentation/widgets/number_input_osd.dart';
import 'package:cinemuse_app/shared/widgets/app_back_button.dart';
import 'package:cinemuse_app/shared/widgets/app_snackbar.dart';
import 'package:cinemuse_app/features/media/domain/series_domain_service.dart';

class VideoPlayerScreen extends StatelessWidget {
  final String queryId;
  final String type;
  final int? season;
  final int? episode;
  final String? episodeTitle;
  final int? startPosition;
  final String? loadingMessage;
  final Channel? channel;

  /// The episode before played in full screen: the screen is still in full
  /// screen, and the video goes back in as soon as it shows.
  final bool resumeFullscreen;

  /// Reuses an existing [playerControllerProvider] session (for example when
  /// expanding the mobile Live TV mini-player without dropping playback or Cast).
  final PlayerParams? playerParams;

  const VideoPlayerScreen({
    super.key,
    required this.queryId,
    required this.type,
    this.season,
    this.episode,
    this.episodeTitle,
    this.startPosition,
    this.loadingMessage,
    this.channel,
    this.resumeFullscreen = false,
    this.playerParams,
  });

  /// The page to push on the app's own navigator, with its web address. A
  /// trailer doesn't know its title: the caller gives its [webPath].
  MaterialPageRoute<void> toRoute({String? webPath}) => MaterialPageRoute<void>(
    settings: RouteSettings(
      name: switch (type) {
        'youtube' => webPath,
        'livetv' => AppWebRoute.channelPath(queryId),
        _ =>
          webPath ??
              AppWebRoute.playerPath(
                queryId,
                type,
                season: season,
                episode: episode,
              ),
      },
    ),
    builder: (_) => this,
  );

  @override
  Widget build(BuildContext context) {
    if (!PlatformInfo.supportsNativePlayer) {
      if (channel case final channel? when type == 'livetv') {
        return WebLivePlayerScreen(channel: channel);
      }
      return WebVideoPlayerView(
        queryId: queryId,
        type: type,
        season: season,
        episode: episode,
        episodeTitle: episodeTitle,
        startPosition: startPosition,
        loadingMessage: loadingMessage,
      );
    }
    return _NativeVideoPlayerScreen(
      queryId: queryId,
      type: type,
      season: season,
      episode: episode,
      episodeTitle: episodeTitle,
      startPosition: startPosition,
      loadingMessage: loadingMessage,
      channel: channel,
      resumeFullscreen: resumeFullscreen,
      playerParams: playerParams,
    );
  }
}

class _NativeVideoPlayerScreen extends ConsumerStatefulWidget {
  final String queryId;
  final String type;
  final int? season;
  final int? episode;
  final String? episodeTitle;
  final int? startPosition;
  final String? loadingMessage;
  final Channel? channel;
  final bool resumeFullscreen;
  final PlayerParams? playerParams;

  const _NativeVideoPlayerScreen({
    required this.queryId,
    required this.type,
    this.season,
    this.episode,
    this.episodeTitle,
    this.startPosition,
    this.loadingMessage,
    this.channel,
    this.resumeFullscreen = false,
    this.playerParams,
  });

  @override
  ConsumerState<_NativeVideoPlayerScreen> createState() =>
      _NativeVideoPlayerScreenState();
}

class _NativeVideoPlayerScreenState
    extends ConsumerState<_NativeVideoPlayerScreen> {
  bool _settingsOpen = false;

  /// The tracks panel opens again on the last tab used.
  PlayerSettingsTab _tracksTab = PlayerSettingsTab.audio;

  final _channelInput = PlayerChannelInputCoordinator();

  /// The next episode is on its way: a second press does nothing.
  bool _switchingEpisode = false;

  /// Full screen still to go back to (see [VideoPlayerScreen.resumeFullscreen]).
  late bool _fullscreenToResume = widget.resumeFullscreen;

  bool _takeFullscreenResume() {
    final resume = _fullscreenToResume;
    _fullscreenToResume = false;
    return resume;
  }

  @override
  void initState() {
    super.initState();
    // Not awaited: the screen can't wait in initState, and a turn needs
    // nothing after it.
    unawaited(PhoneOrientation.playerOpened());
    if (widget.type == 'livetv') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          if (widget.channel != null) {
            ref.read(selectedChannelProvider.notifier).select(widget.channel);
          }
          ref.read(liveTvChannelOverlayProvider.notifier).set(false);
          ref.read(liveTvOverlayScrollOffsetProvider.notifier).set(null);
        }
      });
    }
  }

  @override
  void dispose() {
    // Left before the video showed: the screen leaves full screen too. Not
    // when the next episode takes over full screen.
    if (_fullscreenToResume && !_switchingEpisode) {
      unawaited(PlayerWindowCoordinator.leaveResumedFullscreen());
    }
    unawaited(PhoneOrientation.playerClosed());
    super.dispose();
  }

  /// Live TV's channel keys on the loading screen, as in the controls: a
  /// channel that is slow to open never stops the zapping.
  KeyEventResult _handleLoadingChannelKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final numberEntry = ref.read(channelNumberEntryProvider.notifier);
    final digit = channelDigitFor(key);
    if (digit != null) {
      numberEntry.type(
        digit,
        onFound: ref.read(selectedChannelProvider.notifier).select,
      );
      return KeyEventResult.handled;
    }
    if ((key == LogicalKeyboardKey.enter ||
            key == LogicalKeyboardKey.numpadEnter) &&
        ref.read(channelNumberEntryProvider).isNotEmpty) {
      numberEntry.confirm();
      return KeyEventResult.handled;
    }
    final current = ref.read(selectedChannelProvider) ?? widget.channel;
    if (key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.channelUp ||
        key == LogicalKeyboardKey.pageUp) {
      _channelInput.zapPreviousChannel(ref: ref, currentChannel: current);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.channelDown ||
        key == LogicalKeyboardKey.pageDown) {
      _channelInput.zapNextChannel(ref: ref, currentChannel: current);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _openSettings(
    CinemaPlayerState state,
    PlayerParams params,
    PlayerSettingsKind kind,
  ) async {
    if (_settingsOpen) return;
    setState(() => _settingsOpen = true);
    await PlayerSettingsPanel.show(
      context,
      state,
      params,
      kind: kind,
      initialTab: _tracksTab,
      onTabChanged: (tab) => _tracksTab = tab,
    );
    if (mounted) setState(() => _settingsOpen = false);
  }

  /// [fromFullscreen]: pressed in the player's full screen.
  Future<void> _playNextEpisode(
    CinemaPlayerState state,
    PlayerParams params, {
    required bool fromFullscreen,
  }) async {
    if (_switchingEpisode) return;
    _switchingEpisode = true;
    final player = state.controller.player;
    final position =
        state.cast?.position.inSeconds ?? player.state.position.inSeconds;
    final duration =
        state.cast?.duration.inSeconds ?? player.state.duration.inSeconds;
    final controller = ref.read(playerControllerProvider(params).notifier);
    // Stops this player for good: no overlapping audio, and no last save
    // that would bring this episode back to Continue Watching.
    await controller.retire();
    // Ticks the episode when past the threshold, before leaving.
    final notSaved = await controller.historyManager
        ?.markCurrentEpisodeCompleted(position: position, duration: duration);
    // Closed during the save (REV-165).
    if (!mounted) return;
    // The app's messenger keeps it on screen in the next player (REV-310).
    if (notSaved != null) {
      AppSnackBar.show(context, message: notSaved, isError: true);
    }
    _navigateToNextEpisode(
      state.nextEpisode!,
      fullscreen: fromFullscreen || _fullscreenToResume,
    );
  }

  void _navigateToNextEpisode(
    NextEpisodeInfo next, {
    required bool fullscreen,
  }) {
    final nextPlayer = VideoPlayerScreen(
      queryId: widget.queryId,
      type: widget.type,
      season: next.season,
      episode: next.episode,
      episodeTitle: next.title,
      resumeFullscreen: fullscreen,
    ).toRoute();
    replacePlayer(
      Navigator.of(context, rootNavigator: true),
      ModalRoute.of(context),
      nextPlayer,
    );
  }

  @override
  Widget build(BuildContext context) {
    final effectiveTitle = widget.episodeTitle ?? widget.channel?.name;
    final params =
        widget.playerParams ??
        PlayerParams(
          widget.queryId,
          widget.type,
          season: widget.season,
          episode: widget.episode,
          episodeTitle: effectiveTitle,
          startPosition: widget.startPosition,
        );
    final playerState = ref.watch(playerControllerProvider(params));
    final isPortrait =
        MediaQuery.of(context).orientation == Orientation.portrait;

    if (widget.type == 'livetv') {
      ref.listen<Channel?>(selectedChannelProvider, (previous, next) {
        if (next != null && next.uniqueId != previous?.uniqueId) {
          ref.read(recentChannelIdsProvider.notifier).push(next.uniqueId);
          ref
              .read(playerControllerProvider(params).notifier)
              .changeChannel(next);
        }
      });
    }

    ref.listen<AsyncValue<CinemaPlayerState>>(
      playerControllerProvider(params),
      (previous, next) {
        if (next is AsyncData<CinemaPlayerState>) {
          PlayerMessageState? messagesOf(CinemaPlayerState? s) =>
              s == null ? null : (error: s.error, notice: s.notification);
          showPlayerSnackMessages(
            context,
            previous: messagesOf(previous?.value),
            next: messagesOf(next.value)!,
          );
        }
      },
    );

    return Scaffold(
      backgroundColor: AppTheme.primary,
      body: playerState.when(
        data: (state) {
          if (state.isResolving) {
            final isLive = widget.type == 'livetv';
            return _LeavableLoadingView(
              onKeyEvent: isLive ? _handleLoadingChannelKey : null,
              overlay: isLive
                  ? NumberInputOsd(
                      buffer: ref.watch(channelNumberEntryProvider),
                    )
                  : null,
              child: ResolvingOverlay(
                state: state,
                loadingMessage: widget.loadingMessage,
                onSkipResolution: () {
                  ref
                      .read(playerControllerProvider(params).notifier)
                      .skipResolution();
                },
              ),
            );
          }

          if (state.isCasting) {
            return CastRemoteView(
              playerState: state,
              params: params,
              onBackPressed: () => Navigator.of(context).pop(),
              onNextEpisode: state.nextEpisode != null
                  ? () => _playNextEpisode(
                      state,
                      params,
                      fromFullscreen: ref.read(appFullScreenProvider),
                    )
                  : null,
            );
          }

          final subtitleStyle = ref.watch(
            localSettingsProvider.select((s) => s.subtitleStyle),
          );

          return AnimatedAlign(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            alignment: (_settingsOpen && isPortrait)
                ? Alignment.topCenter
                : Alignment.center,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              height: (_settingsOpen && isPortrait)
                  ? MediaQuery.of(context).size.height * 0.4
                  : MediaQuery.of(context).size.height,
              child: Builder(
                builder: (context) {
                  final videoHeight = (_settingsOpen && isPortrait)
                      ? MediaQuery.of(context).size.height * 0.4
                      : MediaQuery.of(context).size.height;

                  // Base padding of 24, plus scaled height minus offset
                  final calculatedPadding =
                      24.0 +
                      (videoHeight - 80.0) * subtitleStyle.verticalPosition;

                  final subtitleConfig = SubtitleViewConfiguration(
                    style: TextStyle(
                      fontSize: subtitleStyle.fontSize,
                      color: subtitleStyle.color,
                      backgroundColor: subtitleStyle.backgroundColor,
                      shadows: [
                        if (subtitleStyle.backgroundColor.a == 0)
                          Shadow(
                            blurRadius: 2.0,
                            color: Theme.of(context).colorScheme.scrim,
                            offset: const Offset(0, 2),
                          ),
                      ],
                    ),
                    padding: EdgeInsets.fromLTRB(24, 24, 24, calculatedPadding),
                  );

                  return Video(
                    // Removed ValueKey to prevent player state from resetting!
                    controller: state.controller,
                    filterQuality: FilterQuality.low,
                    onExitFullscreen: PhoneOrientation.exitFullscreen,
                    subtitleViewConfiguration: const SubtitleViewConfiguration(
                      visible: false, // Turn off internal subtitles
                    ),
                    controls: (videoState) => Stack(
                      children: [
                        Positioned.fill(
                          child: IgnorePointer(
                            child: SubtitleView(
                              key: ValueKey(
                                '${subtitleStyle.verticalPosition}_${subtitleStyle.fontSize}_${subtitleStyle.color}',
                              ),
                              controller: state.controller,
                              configuration: subtitleConfig,
                            ),
                          ),
                        ),
                        if (state.isReconnecting)
                          const IgnorePointer(
                            child: Center(
                              child: CircularProgressIndicator(
                                color: AppTheme.accent,
                              ),
                            ),
                          ),
                        CustomVideoControls(
                          videoState: videoState,
                          playerState: state,
                          params: params,
                          channel: widget.type == 'livetv'
                              ? (ref.watch(selectedChannelProvider) ??
                                    widget.channel)
                              : null,
                          isLive: widget.type == 'livetv',
                          onSettingsPressed: (kind) =>
                              _openSettings(state, params, kind),
                          onBackPressed: () => Navigator.of(context).pop(),
                          onNextEpisode: state.nextEpisode != null
                              ? (fromFullscreen) => _playNextEpisode(
                                  state,
                                  params,
                                  fromFullscreen: fromFullscreen,
                                )
                              : null,
                          takeFullscreenResume: _takeFullscreenResume,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          );
        },
        error: (err, stack) => PlayerErrorView(
          params: params,
          // StreamingFailure = every source failed: the view's own text.
          message: err is StreamingFailure
              ? null
              : ref.read(errorMapperProvider).map(err).message,
          youtubeVideoId: widget.type == 'youtube' ? widget.queryId : null,
          onRetry: () => ref.invalidate(playerControllerProvider(params)),
        ),
        loading: () => _LeavableLoadingView(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text(
                  widget.loadingMessage ??
                      AppLocalizations.of(context)!.playerResolving,
                  style: const TextStyle(color: AppTheme.textMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The next episode's [next] page takes the place of [player]'s page and of
/// what is open over it (the full screen page, a settings panel): replacing
/// only the top page left the old player open below, and Back or Stop came
/// back to it. The pages over it are removed, not closed: the full screen
/// page would take the screen out of full screen as it closed.
void replacePlayer(
  NavigatorState navigator,
  Route<dynamic>? player,
  Route<void> next,
) {
  if (player == null) {
    unawaited(navigator.pushReplacement(next));
    return;
  }
  var reachedPlayer = false;
  unawaited(
    navigator.pushAndRemoveUntil(
      next,
      // From the top down: the pages over the player, then the player.
      (route) {
        if (reachedPlayer) return true;
        reachedPlayer = route == player;
        return false;
      },
    ),
  );
}

/// Loading / source search with a back button and Esc: on PC the player
/// route sits above the shell's Esc handler, so nothing else can leave
/// (REV-159). Leaving disposes the player, which stops the search.
class _LeavableLoadingView extends StatelessWidget {
  final Widget child;

  /// Live TV's channel keys, which keep working while a channel opens.
  final FocusOnKeyEventCallback? onKeyEvent;

  /// Shown over the loading: the channel number being typed.
  final Widget? overlay;

  const _LeavableLoadingView({
    required this.child,
    this.onKeyEvent,
    this.overlay,
  });

  @override
  Widget build(BuildContext context) {
    void leave() => Navigator.of(context).maybePop();
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): leave},
      child: Focus(
        autofocus: true,
        onKeyEvent: onKeyEvent,
        child: Stack(
          children: [
            Positioned.fill(child: child),
            Positioned(
              top: 16,
              left: 16,
              child: SafeArea(child: AppBackButton(onTap: leave)),
            ),
            ?overlay,
          ],
        ),
      ),
    );
  }
}
