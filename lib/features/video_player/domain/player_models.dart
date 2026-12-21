import 'package:cinemuse_app/features/streaming/models/resolved_stream.dart';
import 'package:cinemuse_app/features/streaming/models/stream_candidate.dart';
import 'package:cinemuse_app/features/live_tv/domain/channel_model.dart';
import 'package:cinemuse_app/features/live_tv/domain/stream_link.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:cinemuse_app/features/video_player/domain/cast_models.dart';
import 'package:cinemuse_app/features/streaming/models/provider_search_status.dart';
import 'package:cinemuse_app/features/media/domain/series_domain_service.dart';

// Simple data class for params
class PlayerParams {
  final String queryId;
  final String type;
  final int? season;
  final int? episode;
  final String? episodeTitle;
  final int? startPosition;

  const PlayerParams(
    this.queryId,
    this.type, {
    this.season,
    this.episode,
    this.episodeTitle,
    this.startPosition,
  });

  PlayerParams copyWith({
    String? queryId,
    String? type,
    int? season,
    int? episode,
    String? episodeTitle,
    int? startPosition,
  }) {
    return PlayerParams(
      queryId ?? this.queryId,
      type ?? this.type,
      season: season ?? this.season,
      episode: episode ?? this.episode,
      episodeTitle: episodeTitle ?? this.episodeTitle,
      startPosition: startPosition ?? this.startPosition,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlayerParams &&
          runtimeType == other.runtimeType &&
          queryId == other.queryId &&
          type == other.type &&
          season == other.season &&
          episode == other.episode &&
          episodeTitle == other.episodeTitle &&
          startPosition == other.startPosition;

  @override
  int get hashCode =>
      Object.hash(queryId, type, season, episode, episodeTitle, startPosition);
}

/// The live TV channel being played and the link it plays from.
class LivePlayback {
  final Channel? channel;
  final StreamLink? link;
  final LivePictureSizes pictureSizes;

  const LivePlayback({
    this.channel,
    this.link,
    this.pictureSizes = const LivePictureSizes(),
  });
}

/// The picture sizes the live stream holds, as heights in pixels.
class LivePictureSizes {
  /// Biggest first; empty while the stream hasn't said.
  final List<int> heights;

  /// The size the user picked; null for the biggest.
  final int? picked;

  /// The size on screen now.
  final int? playing;

  const LivePictureSizes({this.heights = const [], this.picked, this.playing});

  /// "1080p".
  static String label(int height) => '${height}p';
}

class CinemaPlayerState {
  final VideoController controller;
  final List<StreamCandidate> availableStreams;
  final ResolvedStream? currentStream;
  final String title;
  final NextEpisodeInfo? nextEpisode;
  final CastPlayback? cast;
  final String? posterUrl;
  final String? backdropUrl;
  final String? overview;
  final bool isResolving;

  /// The source playing is opened again where it was (a connection that
  /// dropped): the video stays on screen with a spinner over it.
  final bool isReconnecting;
  final String? error;
  final List<ProviderSearchStatus> providerStatuses;
  final String? detectedMimeType;
  final bool isAnime;
  final AudioTrack? activeAudioTrack;
  final SubtitleTrack? activeSubtitleTrack;
  final double subtitleDelay;
  final bool isLive;
  final LivePlayback live;
  final String? notification;

  bool get isCasting => cast != null;

  CinemaPlayerState({
    required this.controller,
    required this.availableStreams,
    required this.currentStream,
    required this.title,
    this.nextEpisode,
    this.cast,
    this.posterUrl,
    this.backdropUrl,
    this.overview,
    this.isResolving = false,
    this.isReconnecting = false,
    this.error,
    this.providerStatuses = const [],
    this.detectedMimeType,
    this.isAnime = false,
    this.activeAudioTrack,
    this.activeSubtitleTrack,
    this.subtitleDelay = 0.0,
    this.isLive = false,
    this.live = const LivePlayback(),
    this.notification,
  });

  CinemaPlayerState copyWith({
    VideoController? controller,
    List<StreamCandidate>? availableStreams,
    Object? currentStream = _sentinel,
    String? title,
    Object? nextEpisode = _sentinel,
    Object? cast = _sentinel,
    Object? posterUrl = _sentinel,
    Object? backdropUrl = _sentinel,
    Object? overview = _sentinel,
    bool? isResolving,
    bool? isReconnecting,
    Object? error = _sentinel,
    List<ProviderSearchStatus>? providerStatuses,
    Object? detectedMimeType = _sentinel,
    bool? isAnime,
    Object? activeAudioTrack = _sentinel,
    Object? activeSubtitleTrack = _sentinel,
    double? subtitleDelay,
    bool? isLive,
    LivePlayback? live,
    Object? notification = _sentinel,
  }) {
    return CinemaPlayerState(
      controller: controller ?? this.controller,
      availableStreams: availableStreams ?? this.availableStreams,
      currentStream: currentStream == _sentinel
          ? this.currentStream
          : (currentStream as ResolvedStream?),
      title: title ?? this.title,
      nextEpisode: nextEpisode == _sentinel
          ? this.nextEpisode
          : (nextEpisode as NextEpisodeInfo?),
      cast: cast == _sentinel ? this.cast : (cast as CastPlayback?),
      posterUrl: posterUrl == _sentinel
          ? this.posterUrl
          : (posterUrl as String?),
      backdropUrl: backdropUrl == _sentinel
          ? this.backdropUrl
          : (backdropUrl as String?),
      overview: overview == _sentinel ? this.overview : (overview as String?),
      isResolving: isResolving ?? this.isResolving,
      isReconnecting: isReconnecting ?? this.isReconnecting,
      error: error == _sentinel ? this.error : (error as String?),
      providerStatuses: providerStatuses ?? this.providerStatuses,
      detectedMimeType: detectedMimeType == _sentinel
          ? this.detectedMimeType
          : (detectedMimeType as String?),
      isAnime: isAnime ?? this.isAnime,
      activeAudioTrack: activeAudioTrack == _sentinel
          ? this.activeAudioTrack
          : (activeAudioTrack as AudioTrack?),
      activeSubtitleTrack: activeSubtitleTrack == _sentinel
          ? this.activeSubtitleTrack
          : (activeSubtitleTrack as SubtitleTrack?),
      subtitleDelay: subtitleDelay ?? this.subtitleDelay,
      isLive: isLive ?? this.isLive,
      live: live ?? this.live,
      notification: notification == _sentinel
          ? this.notification
          : (notification as String?),
    );
  }
}

class StreamFileInfo {
  final int id;
  final String path;
  final int bytes;

  const StreamFileInfo({
    required this.id,
    required this.path,
    required this.bytes,
  });

  factory StreamFileInfo.fromMap(Map<String, dynamic> map) {
    return StreamFileInfo(
      id: map['id'] as int? ?? 0,
      path: map['path'] as String? ?? '',
      bytes: map['bytes'] as int? ?? 0,
    );
  }

  /// A pack's [files] (as the debrid service lists them), by file name.
  static List<StreamFileInfo> byName(List<Map<String, dynamic>> files) =>
      files.map(StreamFileInfo.fromMap).toList()..sort(
        (a, b) => a.filename.toLowerCase().compareTo(b.filename.toLowerCase()),
      );

  String get filename => path.split('/').last;

  double get sizeInGB => bytes / (1024 * 1024 * 1024);
}

const Object _sentinel = Object();
