import 'dart:async';
import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/features/media/data/tmdb_service.dart';
import 'package:cinemuse_app/features/streaming/unified_stream_resolver.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/streaming/models/provider_search_status.dart';
import 'package:cinemuse_app/features/streaming/models/stream_candidate.dart';
import 'package:cinemuse_app/features/streaming/models/resolved_stream.dart';
import 'dart:developer' as developer;

class VodInitializationResult {
  final List<StreamCandidate> candidates;
  final ResolvedStream resolvedStream;
  final bool isAnime;

  /// The better sources whose link failed before [resolvedStream]'s worked:
  /// moving on to the next source skips them.
  final List<StreamCandidate> failed;

  VodInitializationResult({
    required this.candidates,
    required this.resolvedStream,
    this.isAnime = false,
    this.failed = const [],
  });
}

class VodSourceHandler {
  final UnifiedStreamResolver _resolver;
  final TmdbService _tmdbService;

  /// False once the player was closed: each step checks it and stops, so a
  /// closed player doesn't go on resolving (an RD torrent, STR-03, REV-147).
  final bool Function() _isMounted;

  VodSourceHandler(
    this._resolver,
    this._tmdbService, {
    required bool Function() isMounted,
  }) : _isMounted = isMounted;

  /// Searches the sources and finds the first one with a working link; the
  /// player opens it. Returns `null` when the player was closed meanwhile.
  Future<VodInitializationResult?> initialize(
    PlayerParams params, {
    required Function(List<ProviderSearchStatus>) onStatusUpdate,
    required void Function(MediaItem?) onMediaDetailsFetched,
    Future<void>? skipTrigger,
  }) async {
    final details = await _tmdbService.getMediaDetails(
      params.queryId,
      params.type,
    );
    onMediaDetailsFetched(details);
    if (!_isMounted()) return null;

    final searchResult = await _searchAvailableStreams(
      params,
      onStatusUpdate,
      skipTrigger: skipTrigger,
      preloadedDetails: details,
    );
    if (!_isMounted()) return null;

    final resolution = await _resolveBestStream(
      params,
      searchResult.candidates,
    );
    if (resolution == null || !_isMounted()) return null;

    return VodInitializationResult(
      candidates: searchResult.candidates,
      resolvedStream: resolution.stream,
      isAnime: searchResult.isAnime,
      failed: resolution.failed,
    );
  }

  Future<StreamSearchResult> _searchAvailableStreams(
    PlayerParams params,
    Function(List<ProviderSearchStatus>) onStatusUpdate, {
    Future<void>? skipTrigger,
    MediaItem? preloadedDetails,
  }) async {
    final result = await _resolver.searchStreams(
      params.queryId,
      params.type,
      season: params.season,
      episode: params.episode,
      onStatusUpdate: onStatusUpdate,
      skipTrigger: skipTrigger,
      preloadedDetails: preloadedDetails,
    );

    if (result.candidates.isEmpty) {
      throw const NoStreamsFailure(
        NoStreamsReason.noResults,
        'No results found across add-ons',
      );
    }
    return result;
  }

  Future<({ResolvedStream stream, List<StreamCandidate> failed})?>
  _resolveBestStream(
    PlayerParams params,
    List<StreamCandidate> candidates,
  ) async {
    final refusals = <DebridFileFailure>[];
    final failed = <StreamCandidate>[];
    for (var candidate in candidates) {
      if (!_isMounted()) return null;
      try {
        final resolvedStream = await _resolver.resolveStream(
          candidate,
          season: params.season,
          episode: params.episode,
        );

        if (resolvedStream != null) {
          return (stream: resolvedStream, failed: failed);
        }
        failed.add(candidate);
      } on DebridFileFailure catch (refusal) {
        refusals.add(refusal);
        failed.add(candidate);
      } catch (e, st) {
        failed.add(candidate);
        developer.log(
          'Failed to resolve candidate: ${candidate.title}',
          name: 'VideoPlayer.VodSourceHandler',
          error: e,
          stackTrace: st,
          level: 800,
        );
      }
    }

    // The player screen says why: "still downloading" first, the one a
    // later try can fix; else the best source's reason.
    if (refusals.isNotEmpty) {
      throw refusals.firstWhere(
        (r) => r.reason == DebridRefusal.downloading,
        orElse: () => refusals.first,
      );
    }
    // The player screen shows "all sources failed" for this (REV-164).
    throw const StreamingFailure('All streams failed to resolve');
  }
}
