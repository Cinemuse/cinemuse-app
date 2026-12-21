import 'package:cinemuse_app/features/streaming/models/stream_metadata.dart';

/// Identifies the source pipeline a candidate belongs to.
/// Used for routing in changeSource() and resolveStream().
enum StreamSourceKind {
  /// Standard VOD: torrent/debrid/direct from Stremio/the anime torrent feed/etc.
  vod,

  /// YouTube trailer/video: direct URL, optional separate audio track.
  youtube,

  /// Live TV channel: direct HLS/TS URL, no resolution needed.
  live,
}

/// Represents a normalized stream result from various sources.
///
/// This class acts as the single source of truth for the UI and the resolution logic,
/// abstracting away source-specific data structures.
class StreamCandidate {
  /// Identifies the source pipeline this candidate belongs to.
  final StreamSourceKind kind;

  /// The display title extracted from the source (usually contains metadata like quality, release group).
  final String title;

  /// The InfoHash of the torrent (if applicable). Used for deduplication and availability checks.
  final String infoHash;

  /// The full magnet URI including tracker information.
  final String magnet;

  /// The number of seeders reported by the source. Used for ranking uncached results.
  final int seeds;

  /// The human-readable name of the source that found this result.
  final String provider;

  /// Used specifically for content with absolute sequence numbers (common in some animation formats).
  final int? absoluteEpisode;

  /// Structured metadata about the stream (Video, Audio, Languages, etc.).
  final StreamMetadata? metadata;

  /// The final calculated priority score used for sorting the list in the UI.
  final int score;

  /// Tracks which external services have this file cached (Service Name -> Is Available).
  /// A candidate is considered instantly playable if any value here is true.
  final Map<String, bool> cachedOn;

  /// A direct playback URL.
  /// If this is present, the resolution phase may be bypassed.
  final String? url;

  /// The total file size in bytes. Useful for sorting and user information.
  final int? sizeInBytes;

  /// Explicit resolution string (e.g., '4K', '1080p') for direct access in UI.
  final String? resolution;

  /// Custom HTTP headers required for playback (e.g. Referer, User-Agent).
  final Map<String, String>? headers;

  /// The add-on's file index in the torrent (Stremio `fileIdx`, 0-based, in
  /// torrent order). Real-Debrid numbers the same files from 1 (STR-04).
  final int? fileIndex;

  /// The add-on's file name (Stremio `behaviorHints.filename`): the surest
  /// way to find the file on any debrid service (STR-04).
  final String? fileName;

  /// Whether the engine may reconnect a dropped connection. Off for a source
  /// whose server the reconnect breaks.
  final bool reconnects;

  /// Optional direct HTTPS URL suitable for casting when [url] points to a
  /// locally rewritten manifest file.
  final String? castUrl;

  /// Whether this stream can be sent to a Cast receiver directly.
  final bool isCastable;

  StreamCandidate({
    required this.kind,
    required this.title,
    this.infoHash = '',
    this.magnet = '',
    this.seeds = 0,
    required this.provider,
    this.absoluteEpisode,
    this.metadata,
    this.score = 0,
    this.cachedOn = const {},
    this.url,
    this.sizeInBytes,
    this.resolution,
    this.headers,
    this.fileIndex,
    this.fileName,
    this.reconnects = true,
    this.castUrl,
    this.isCastable = false,
  });

  /// True if the stream is cached on at least one Debrid provider.
  bool get isCached => cachedOn.values.any((v) => v);

  /// A robust unique identifier for the stream.
  /// Priority: url (for youtube/live) > infoHash > url > fallback (provider:title)
  String get uniqueId {
    if ((kind == StreamSourceKind.youtube || kind == StreamSourceKind.live) &&
        url != null &&
        url!.isNotEmpty) {
      return url!.toLowerCase();
    }
    if (infoHash.isNotEmpty) return infoHash.toLowerCase();
    if (url != null && url!.isNotEmpty) return url!.toLowerCase();
    // Normalize title for fallback identification
    final normalizedTitle = title.toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9]'),
      '',
    );
    return "${provider.toLowerCase()}:$normalizedTitle";
  }

  StreamCandidate copyWith({
    int? score,
    Map<String, bool>? cachedOn,
    StreamMetadata? metadata,
  }) {
    return StreamCandidate(
      kind: kind,
      title: title,
      infoHash: infoHash,
      magnet: magnet,
      seeds: seeds,
      provider: provider,
      absoluteEpisode: absoluteEpisode,
      metadata: metadata ?? this.metadata,
      score: score ?? this.score,
      cachedOn: cachedOn ?? this.cachedOn,
      url: url,
      sizeInBytes: sizeInBytes,
      resolution: resolution,
      headers: headers,
      fileIndex: fileIndex,
      fileName: fileName,
      reconnects: reconnects,
      castUrl: castUrl,
      isCastable: isCastable,
    );
  }
}
