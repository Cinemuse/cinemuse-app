import 'dart:async';

import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/features/streaming/models/stream_candidate.dart';
import 'package:cinemuse_app/features/streaming/subtitles/external_subtitle.dart';
import 'package:cinemuse_app/features/video_player/application/managers/track_manager.dart';
import 'package:cinemuse_app/features/video_player/application/player_provider.dart';
import 'package:cinemuse_app/features/video_player/domain/cast_models.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/settings/selectable_option_tile.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/settings/settings_headers.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/app_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Opens the castable VOD source picker using the shared [AppBottomSheet].
Future<void> showCastSourcesSheet({
  required BuildContext context,
  required WidgetRef ref,
  required CinemaPlayerState playerState,
  required PlayerParams params,
}) {
  final l10n = AppLocalizations.of(context)!;
  final notifier = ref.read(playerControllerProvider(params).notifier);
  final castable = playerState.availableStreams
      .where((s) => s.isCastable)
      .toList();
  final currentId = playerState.currentStream?.candidate.uniqueId;

  return _showCastSheet(
    context: context,
    title: l10n.castSources,
    children: [
      for (final StreamCandidate stream in castable)
        SelectableOptionTile(
          isSelected: stream.uniqueId == currentId,
          autofocus: stream.uniqueId == currentId,
          onTap: () {
            Navigator.of(context, rootNavigator: true).pop();
            unawaited(notifier.changeSource(stream));
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                stream.provider,
                style: const TextStyle(
                  color: AppTheme.textWhite,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                stream.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
              ),
            ],
          ),
        ),
    ],
  );
}

/// Opens the Cast audio track picker using the shared [AppBottomSheet].
Future<void> showCastAudioSheet({
  required BuildContext context,
  required WidgetRef ref,
  required CastPlayback cast,
  required PlayerParams params,
}) {
  final l10n = AppLocalizations.of(context)!;
  final notifier = ref.read(playerControllerProvider(params).notifier);
  final activeId = cast.activeAudioTrackId;

  return _showCastSheet(
    context: context,
    title: l10n.castAudioTracks,
    children: [
      for (final track in cast.audioTracks)
        SelectableOptionTile(
          isSelected: track.trackId == activeId,
          autofocus: track.trackId == activeId,
          onTap: () {
            Navigator.of(context, rootNavigator: true).pop();
            unawaited(notifier.selectCastAudioTrack(track));
          },
          child: Row(
            children: [
              const Icon(
                Icons.audiotrack_rounded,
                color: AppTheme.textSecondary,
                size: 18,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  track.displayLabel,
                  style: const TextStyle(color: AppTheme.textWhite),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

/// Opens the Cast subtitle track picker (embedded + external OpenSubtitles)
/// using the shared [AppBottomSheet].
Future<void> showCastSubtitlesSheet({
  required BuildContext context,
  required WidgetRef ref,
  required CastPlayback cast,
  required bool isLive,
  required PlayerParams params,
}) {
  final l10n = AppLocalizations.of(context)!;
  final notifier = ref.read(playerControllerProvider(params).notifier);
  final activeId = cast.activeTextTrackId;
  final externalSubs = isLive
      ? const AsyncValue<List<ExternalSubtitle>>.data([])
      : ref.read(externalSubtitlesProvider(params));

  return _showCastSheet(
    context: context,
    title: l10n.castSubtitles,
    children: [
      SelectableOptionTile(
        isSelected: activeId == null,
        autofocus: activeId == null,
        onTap: () {
          Navigator.of(context, rootNavigator: true).pop();
          unawaited(notifier.selectCastSubtitleTrack(null));
        },
        child: Row(
          children: [
            const Icon(
              Icons.subtitles_off_rounded,
              color: AppTheme.textSecondary,
              size: 18,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                l10n.playerTrackOff,
                style: const TextStyle(color: AppTheme.textWhite),
              ),
            ),
          ],
        ),
      ),
      for (final track in cast.textTracks)
        SelectableOptionTile(
          isSelected: track.trackId == activeId,
          autofocus: track.trackId == activeId,
          onTap: () {
            Navigator.of(context, rootNavigator: true).pop();
            unawaited(notifier.selectCastSubtitleTrack(track));
          },
          child: Row(
            children: [
              const Icon(
                Icons.subtitles_rounded,
                color: AppTheme.textSecondary,
                size: 18,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  track.displayLabel,
                  style: const TextStyle(color: AppTheme.textWhite),
                ),
              ),
            ],
          ),
        ),
      if (externalSubs.value != null && externalSubs.value!.isNotEmpty) ...[
        const Divider(color: AppTheme.borderSubtle, height: 24),
        for (final sub in externalSubs.value!)
          SelectableOptionTile(
            isSelected: false,
            onTap: () {
              Navigator.of(context, rootNavigator: true).pop();
              unawaited(notifier.applyCastExternalSubtitle(sub));
            },
            child: Row(
              children: [
                const Icon(
                  Icons.cloud_download_rounded,
                  color: AppTheme.textSecondary,
                  size: 18,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        sub.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppTheme.textWhite),
                      ),
                      Text(
                        sub.language.toUpperCase(),
                        style: const TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    ],
  );
}

Future<void> _showCastSheet({
  required BuildContext context,
  required String title,
  required List<Widget> children,
}) {
  return AppBottomSheet.show<void>(
    context: context,
    heightFactor: 0.65,
    child: AppBottomSheet(
      blurSigma: 12,
      backgroundColor: AppTheme.glass.withValues(alpha: 0.9),
      border: Border.all(
        color: AppTheme.border.withValues(alpha: 0.1),
        width: 1.5,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SettingsPanelTitle(title),
            ),
            Flexible(child: ListView(shrinkWrap: true, children: children)),
          ],
        ),
      ),
    ),
  );
}
