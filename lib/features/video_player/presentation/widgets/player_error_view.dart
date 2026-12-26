import 'package:cinemuse_app/core/error/error_mappers.dart';
import 'package:cinemuse_app/core/utils/app_logger.dart';
import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:cinemuse_app/features/problem_report/presentation/problem_report_sheet.dart';
import 'package:cinemuse_app/features/video_player/application/playing_title_provider.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/features/video_player/domain/youtube_watch_url.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/app_snackbar.dart';
import 'package:cinemuse_app/shared/widgets/error_action.dart';
import 'package:cinemuse_app/shared/widgets/error_view_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Shown when the player can't start: the shared [ErrorViewState] with Go
/// back, Report a problem (not on a TV) and Retry. For a YouTube video ([youtubeVideoId] set) the main button
/// opens the video on YouTube, because YouTube sometimes blocks in-app
/// playback (REV-236).
class PlayerErrorView extends ConsumerWidget {
  /// What was being played, for the report.
  final PlayerParams params;
  final String? message;
  final String? youtubeVideoId;
  final VoidCallback onRetry;

  const PlayerErrorView({
    super.key,
    required this.params,
    this.message,
    this.youtubeVideoId,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final videoId = youtubeVideoId;
    // YouTube refusing a trailer is known, and the message says it.
    final canReport = PlatformInfo.supportsProblemReports && videoId == null;
    final name = canReport ? ref.watch(playingTitleProvider(params)) : null;
    final text = videoId != null
        ? l10n.playerYoutubeBlocked
        : message ?? l10n.playerAllSourcesExhausted;

    return ErrorViewState(
      error: UserFriendlyError(message: text, kind: ErrorKind.streaming),
      onRetry: onRetry,
      extraActions: [
        ErrorAction(
          label: l10n.commonGoBack,
          onPressed: () => Navigator.of(context).pop(),
        ),
        if (canReport)
          ErrorAction(
            label: l10n.reportProblem,
            onPressed: () => ProblemReportSheet.show(
              context,
              title: _describe(l10n, name),
              error: text,
            ),
          ),
      ],
      mainAction: videoId == null
          ? null
          : ErrorAction(
              label: l10n.playerOpenOnYoutube,
              icon: Icons.open_in_new,
              onPressed: () => _openOnYoutube(context, videoId),
            ),
    );
  }

  /// "Dark, season 1, episode 3". Without its name (offline), the TMDB id;
  /// a channel has none.
  String? _describe(AppLocalizations l10n, String? name) {
    if (params.type == 'livetv') return name;
    final title = name ?? 'TMDB ${params.queryId}';
    final season = params.season;
    final episode = params.episode;
    return season == null || episode == null
        ? title
        : l10n.reportEpisode(title, season, episode);
  }
}

Future<void> _openOnYoutube(BuildContext context, String videoId) async {
  final failedText = AppLocalizations.of(context)!.playerOpenOnYoutubeFailed;
  bool opened;
  try {
    opened = await launchUrl(
      youtubeWatchUrl(videoId),
      mode: LaunchMode.externalApplication,
    );
  } on Exception catch (e) {
    // No browser / YouTube app can take the link: the snackbar below
    // tells the user, nothing else depends on it.
    AppLogger.warn('PlayerErrorView', 'Could not open YouTube', error: e);
    opened = false;
  }
  if (!opened && context.mounted) {
    AppSnackBar.show(context, message: failedText, isError: true);
  }
}
