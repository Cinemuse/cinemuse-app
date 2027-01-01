import 'dart:async';

import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/core/error/error_mappers.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/utils/app_logger.dart';
import 'package:cinemuse_app/features/media/domain/series_domain_service.dart';
import 'package:cinemuse_app/features/navigation/application/web_address_sync.dart';
import 'package:cinemuse_app/features/navigation/domain/web_route.dart';
import 'package:cinemuse_app/features/video_player/application/web_player_controller.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/features/video_player/domain/web_hls_models.dart';
import 'package:cinemuse_app/features/video_player/domain/youtube_watch_url.dart';
import 'package:cinemuse_app/features/video_player/presentation/video_player_screen.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/player_error_view.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/player_sheet.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/settings/selectable_option_tile.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/settings/settings_headers.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/settings/stream_metadata_overview.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/web_hls_video_view.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/web_iframe_view.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/web_player_controls.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/app_back_button.dart';
import 'package:cinemuse_app/shared/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:url_launcher/url_launcher.dart';

/// Builds the HLS `<video>` view for [WebVideoPlayerView] (injectable in tests).
typedef WebHlsViewBuilder =
    Widget Function(
      BuildContext context,
      WebPlayerState state,
      ValueChanged<WebHlsController> onControllerReady,
      ValueChanged<WebPlaybackSnapshot> onSnapshotChanged,
      ValueChanged<WebPlaybackEvent> onPlaybackEvent,
      VoidCallback onPageHide,
      ValueChanged<AppFailure> onError,
    );

/// Builds the YouTube trailer iframe view for [WebVideoPlayerView] (injectable
/// in tests).
typedef WebIframeBuilder = Widget Function(BuildContext context, Uri url);

/// Web player view hosting Cinemuse's ad-free HTML5 `<video>` HLS player for
/// movies and series (with shared Cinemuse controls and watch tracking), and
/// the privacy-enhanced iframe embed for YouTube trailers.
class WebVideoPlayerView extends ConsumerStatefulWidget {
  final String queryId;
  final String type;
  final int? season;
  final int? episode;
  final String? episodeTitle;
  final int? startPosition;
  final String? loadingMessage;
  @visibleForTesting
  final WebHlsViewBuilder? hlsViewBuilder;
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
    this.hlsViewBuilder,
    this.iframeBuilder,
  });

  @override
  ConsumerState<WebVideoPlayerView> createState() => _WebVideoPlayerViewState();
}

class _WebVideoPlayerViewState extends ConsumerState<WebVideoPlayerView> {
  final _snapshotNotifier = ValueNotifier<WebPlaybackSnapshot>(
    WebPlaybackSnapshot.empty,
  );
  WebHlsController? _hlsController;

  /// Shown while another source opens, instead of the browser's 0:00.
  Duration? _keptPosition;
  bool _switchingEpisode = false;

  PlayerParams get _params => PlayerParams(
    widget.queryId,
    widget.type,
    season: widget.season,
    episode: widget.episode,
    episodeTitle: widget.episodeTitle,
    startPosition: widget.startPosition,
  );

  @override
  void dispose() {
    _snapshotNotifier.dispose();
    super.dispose();
  }

  void _onSourceChanged(WebPlayerState state, {required bool isFirst}) {
    final position = Duration(seconds: state.startPositionSeconds);
    _keptPosition = isFirst ? null : position;
    final last = isFirst ? WebPlaybackSnapshot.empty : _snapshotNotifier.value;
    _snapshotNotifier.value = last.copyWith(
      position: isFirst ? null : position,
      videoLanguages: state.activeSource?.languages,
    );
  }

  /// Passes on what the video reports only while it plays [source]: in the
  /// moment before the page follows a change, the old one still reports.
  /// Later, because the video also reports while it is being built.
  ValueChanged<T> _from<T>(WebVideoSource source, ValueChanged<T> onReport) {
    final provider = webPlayerControllerProvider(_params);
    return (report) => scheduleMicrotask(() {
      if (!mounted || ref.read(provider).value?.activeSource != source) return;
      onReport(report);
    });
  }

  void _onSnapshot(WebPlaybackSnapshot snapshot) {
    final last = _snapshotNotifier.value;
    final kept = _keptPosition;
    if (snapshot.position > Duration.zero) _keptPosition = null;
    final isOpening = _keptPosition != null;
    _snapshotNotifier.value = snapshot.copyWith(
      position: isOpening ? kept : null,
      duration: isOpening && snapshot.duration == Duration.zero
          ? last.duration
          : null,
      // A video that loads isn't paused.
      isPlaying: isOpening && snapshot.isBuffering ? true : null,
      videoLanguages: last.videoLanguages,
    );
  }

  Future<void> _openSources(PlayerParams params) {
    return showPlayerSheet(
      context,
      _SourceList(
        params: params,
        onPick: (source) {
          ref
              .read(webPlayerControllerProvider(params).notifier)
              .selectSource(source);
        },
      ),
    );
  }

  void _onControllerReady(WebHlsController controller) {
    if (_hlsController == controller) return;
    _hlsController = controller;
    // Defer rebuild because child views report their controller during initState.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _hlsController == controller) {
        setState(() {});
      }
    });
  }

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
    final nextRoute = VideoPlayerScreen(
      queryId: widget.queryId,
      type: widget.type,
      season: next.season,
      episode: next.episode,
      episodeTitle: next.title,
    ).toRoute();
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
        final before = previous?.value;
        final now = next.value;
        final isNewSource =
            now != null && now.activeSource != before?.activeSource;
        if (isNewSource) _onSourceChanged(now, isFirst: before == null);
        final nextNotice = now?.notice;
        if (nextNotice != null && nextNotice != before?.notice) {
          // Moving on to the next source is news, not an error.
          AppSnackBar.show(context, message: nextNotice, isError: !isNewSource);
        }
        // A series opened without an episode: now it is known.
        final resolved = next.value?.resolvedParams;
        if (resolved != null &&
            previous?.value?.resolvedParams != resolved &&
            (ModalRoute.of(context)?.isCurrent ?? false)) {
          ref
              .read(webAddressSyncProvider)
              .playerShows(
                AppWebRoute.playerPath(
                  resolved.queryId,
                  resolved.type,
                  season: resolved.season,
                  episode: resolved.episode,
                ),
              );
        }
      },
    );

    void leave() => Navigator.of(context).maybePop();

    return Scaffold(
      backgroundColor: Colors.black,
      body: playerState.when(
        data: (state) {
          if (state.isYouTube) {
            return _buildYouTubeView(state, l10n, leave);
          }

          final source = state.activeSource;
          if (source == null) {
            return _buildErrorView(
              params,
              const StreamingFailure('Web stream manifest unavailable'),
              leave,
            );
          }

          final notifier = ref.read(
            webPlayerControllerProvider(params).notifier,
          );
          final onSnapshot = _from(source, _onSnapshot);
          final onPlaybackEvent = _from(source, notifier.handlePlaybackEvent);
          final onError = _from(source, notifier.reportPlaybackError);
          final hlsView =
              widget.hlsViewBuilder?.call(
                context,
                state,
                _onControllerReady,
                onSnapshot,
                onPlaybackEvent,
                notifier.flushProgress,
                onError,
              ) ??
              // One view for all the sources: iPhones allow sound only on a
              // video element the user already started.
              WebHlsVideoView(
                manifestUrl: source.manifestUrl,
                startPositionSeconds: state.startPositionSeconds,
                preferredAudioLang: state.preferredAudioLang,
                showSubtitles: state.showSubtitles,
                preferredSubtitleLang: state.preferredSubtitleLang,
                onControllerReady: _onControllerReady,
                onSnapshotChanged: onSnapshot,
                onPlaybackEvent: onPlaybackEvent,
                onPageHide: notifier.flushProgress,
                onError: onError,
              );

          return Stack(
            children: [
              Positioned.fill(child: hlsView),
              Positioned.fill(
                child: WebPlayerControls(
                  params: state.resolvedParams ?? params,
                  title: state.title,
                  snapshotListenable: _snapshotNotifier,
                  controller: _hlsController,
                  nextEpisode: state.nextEpisode,
                  onBack: leave,
                  onSourcesPressed: state.sources.length > 1
                      ? () => _openSources(params)
                      : null,
                  onNextEpisode: state.nextEpisode != null
                      ? () => unawaited(
                          _playNextEpisode(params, state.nextEpisode!),
                        )
                      : null,
                ),
              ),
            ],
          );
        },
        loading: () => CallbackShortcuts(
          bindings: {const SingleActivator(LogicalKeyboardKey.escape): leave},
          child: Focus(
            autofocus: true,
            child: SafeArea(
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
                    child: AppBackButton(onTap: leave),
                  ),
                ],
              ),
            ),
          ),
        ),
        error: (err, _) => _buildErrorView(params, err, leave),
      ),
    );
  }

  Widget _buildYouTubeView(
    WebPlayerState state,
    AppLocalizations l10n,
    VoidCallback leave,
  ) {
    final embedUrl = state.youtubeEmbedUrl!;
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): leave},
      child: Focus(
        autofocus: true,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              PointerInterceptor(
                child: _YouTubeTopBar(
                  title: state.title,
                  onBack: leave,
                  actionLabel: l10n.playerOpenOnYoutube,
                  onAction: () => unawaited(_openOnYouTube()),
                ),
              ),
              Expanded(
                child:
                    widget.iframeBuilder?.call(context, embedUrl) ??
                    WebIframeView(url: embedUrl),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorView(PlayerParams params, Object err, VoidCallback leave) {
    return PlayerErrorView(
      params: params,
      message: err is StreamingFailure
          ? null
          : ref.read(errorMapperProvider).map(err).message,
      youtubeVideoId: widget.type == 'youtube' ? widget.queryId : null,
      onRetry: () => ref.invalidate(webPlayerControllerProvider(params)),
    );
  }
}

/// The title's videos, the one playing marked.
class _SourceList extends ConsumerWidget {
  final PlayerParams params;
  final ValueChanged<WebVideoSource> onPick;

  const _SourceList({required this.params, required this.onPick});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(webPlayerControllerProvider(params)).value;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SettingsSectionTitle(AppLocalizations.of(context)!.playerQuality),
          for (final source in state?.sources ?? const <WebVideoSource>[])
            SelectableOptionTile(
              isSelected: source == state?.activeSource,
              autofocus: source == state?.activeSource,
              onTap: () {
                Navigator.of(context).pop();
                onPick(source);
              },
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (source.height > 0)
                    SettingsBadge(
                      text: '${source.height}p',
                      color: AppTheme.badgeResolution,
                    ),
                  SettingsLabel(
                    text: source.name,
                    color: AppTheme.accent.withValues(alpha: 0.9),
                  ),
                  if (source.languages.isNotEmpty)
                    SettingsLabel(
                      text: source.languages.join(' • '),
                      color: AppTheme.textSecondary,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _YouTubeTopBar extends StatelessWidget {
  final String title;
  final VoidCallback onBack;
  final String actionLabel;
  final VoidCallback onAction;

  const _YouTubeTopBar({
    required this.title,
    required this.onBack,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: const BoxDecoration(
        color: AppTheme.primary,
        border: Border(bottom: BorderSide(color: AppTheme.borderSubtle)),
      ),
      child: Row(
        children: [
          AppBackButton(onTap: onBack),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.textWhite,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 12),
          OutlinedButton.icon(
            onPressed: onAction,
            icon: const Icon(Icons.open_in_new, size: 18),
            label: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}
