import 'dart:async';

import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/core/error/error_mappers.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/utils/app_logger.dart';
import 'package:cinemuse_app/features/media/domain/series_domain_service.dart';
import 'package:cinemuse_app/features/video_player/application/web_player_controller.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/features/video_player/domain/web_embed_models.dart';
import 'package:cinemuse_app/features/video_player/domain/youtube_watch_url.dart';
import 'package:cinemuse_app/features/video_player/presentation/video_player_screen.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/player_error_view.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/web_iframe_view.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/app_back_button.dart';
import 'package:cinemuse_app/shared/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:url_launcher/url_launcher.dart';

/// Builds the embed view for [WebVideoPlayerView] (injectable in widget tests).
typedef WebIframeBuilder =
    Widget Function(
      BuildContext context,
      Uri url,
      ValueChanged<WebEmbedEvent> onEmbedEvent,
      VoidCallback onPageHide,
    );

/// Web player view hosting a cross-origin iframe embed with `pointer_interceptor`
/// chrome, `postMessage` watch tracking, Next Episode, and YouTube trailer links.
class WebVideoPlayerView extends ConsumerStatefulWidget {
  final String queryId;
  final String type;
  final int? season;
  final int? episode;
  final String? episodeTitle;
  final int? startPosition;
  final String? loadingMessage;
  @visibleForTesting
  final WebIframeBuilder? iframeBuilder;

  const WebVideoPlayerView({
    super.key,
    required this.queryId,
    required this.type,
    this.season,
    this.episode,
    this.episodeTitle,
    this.startPosition,
    this.loadingMessage,
    this.iframeBuilder,
  });

  @override
  ConsumerState<WebVideoPlayerView> createState() => _WebVideoPlayerViewState();
}

class _WebVideoPlayerViewState extends ConsumerState<WebVideoPlayerView> {
  bool _switchingEpisode = false;

  PlayerParams get _params => PlayerParams(
    widget.queryId,
    widget.type,
    season: widget.season,
    episode: widget.episode,
    episodeTitle: widget.episodeTitle,
    startPosition: widget.startPosition,
  );

  Future<void> _playNextEpisode(
    PlayerParams params,
    NextEpisodeInfo next,
  ) async {
    if (_switchingEpisode) return;
    _switchingEpisode = true;
    final notSaved = await ref
        .read(webPlayerControllerProvider(params).notifier)
        .completeAndRetireForNextEpisode();
    if (!mounted) return;
    if (notSaved != null) {
      AppSnackBar.show(context, message: notSaved, isError: true);
    }
    final nextRoute = MaterialPageRoute<void>(
      builder: (_) => VideoPlayerScreen(
        queryId: widget.queryId,
        type: widget.type,
        season: next.season,
        episode: next.episode,
        episodeTitle: next.title,
      ),
    );
    replacePlayer(
      Navigator.of(context, rootNavigator: true),
      ModalRoute.of(context),
      nextRoute,
    );
  }

  Future<void> _openOnYouTube() async {
    final failedText = AppLocalizations.of(context)!.playerOpenOnYoutubeFailed;
    bool opened;
    try {
      opened = await launchUrl(
        youtubeWatchUrl(widget.queryId),
        mode: LaunchMode.externalApplication,
      );
    } on Exception catch (e) {
      AppLogger.warn('WebVideoPlayerView', 'Could not open YouTube', error: e);
      opened = false;
    }
    if (!opened && mounted) {
      AppSnackBar.show(context, message: failedText, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final params = _params;
    final playerState = ref.watch(webPlayerControllerProvider(params));
    final l10n = AppLocalizations.of(context)!;

    ref.listen<AsyncValue<WebPlayerState>>(
      webPlayerControllerProvider(params),
      (previous, next) {
        final prevNotice = previous?.value?.notice;
        final nextNotice = next.value?.notice;
        if (nextNotice != null && nextNotice != prevNotice) {
          AppSnackBar.show(context, message: nextNotice, isError: true);
        }
      },
    );

    void leave() => Navigator.of(context).maybePop();

    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): leave},
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: Colors.black,
          body: playerState.when(
            data: (state) => SafeArea(
              bottom: false,
              child: Column(
                children: [
                  PointerInterceptor(
                    child: _WebPlayerTopBar(
                      title: state.title,
                      subtitle: state.subtitle,
                      onBack: leave,
                      action: state.isYouTube
                          ? _TopBarActionButton(
                              icon: Icons.open_in_new,
                              label: l10n.playerOpenOnYoutube,
                              onPressed: () => unawaited(_openOnYouTube()),
                            )
                          : (state.nextEpisode != null
                                ? _TopBarActionButton(
                                    icon: Icons.skip_next,
                                    label: l10n.playerNextEpisode,
                                    onPressed: () => unawaited(
                                      _playNextEpisode(
                                        params,
                                        state.nextEpisode!,
                                      ),
                                    ),
                                  )
                                : null),
                    ),
                  ),
                  Expanded(
                    child:
                        widget.iframeBuilder?.call(
                          context,
                          state.embedUrl,
                          (event) => ref
                              .read(
                                webPlayerControllerProvider(params).notifier,
                              )
                              .handleEmbedEvent(event),
                          () => ref
                              .read(
                                webPlayerControllerProvider(params).notifier,
                              )
                              .flushProgress(),
                        ) ??
                        WebIframeView(
                          url: state.embedUrl,
                          onEmbedEvent: (event) => ref
                              .read(
                                webPlayerControllerProvider(params).notifier,
                              )
                              .handleEmbedEvent(event),
                          onPageHide: () => ref
                              .read(
                                webPlayerControllerProvider(params).notifier,
                              )
                              .flushProgress(),
                        ),
                  ),
                ],
              ),
            ),
            loading: () => SafeArea(
              child: Stack(
                children: [
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const CircularProgressIndicator(color: AppTheme.accent),
                        const SizedBox(height: 16),
                        Text(
                          widget.loadingMessage ?? l10n.playerResolving,
                          style: const TextStyle(color: AppTheme.textMuted),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 16,
                    left: 16,
                    child: PointerInterceptor(
                      child: AppBackButton(onTap: leave),
                    ),
                  ),
                ],
              ),
            ),
            error: (err, _) => PointerInterceptor(
              child: PlayerErrorView(
                message: err is StreamingFailure
                    ? null
                    : ref.read(errorMapperProvider).map(err).message,
                youtubeVideoId: widget.type == 'youtube'
                    ? widget.queryId
                    : null,
                onRetry: () =>
                    ref.invalidate(webPlayerControllerProvider(params)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WebPlayerTopBar extends StatelessWidget {
  final String title;
  final String? subtitle;
  final VoidCallback onBack;
  final Widget? action;

  const _WebPlayerTopBar({
    required this.title,
    this.subtitle,
    required this.onBack,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: const BoxDecoration(
        color: AppTheme.primary,
        border: Border(bottom: BorderSide(color: Colors.white10)),
      ),
      child: Row(
        children: [
          AppBackButton(onTap: onBack),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textWhite,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
          if (action != null) ...[const SizedBox(width: 12), action!],
        ],
      ),
    );
  }
}

class _TopBarActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  const _TopBarActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
    );
  }
}
