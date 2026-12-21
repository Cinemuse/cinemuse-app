import 'package:flutter/foundation.dart';

/// A Cast-capable device discovered on the local network.
@immutable
class CastDeviceInfo {
  final String id;
  final String name;
  final String host;
  final int port;
  final String? modelName;

  const CastDeviceInfo({
    required this.id,
    required this.name,
    required this.host,
    this.port = 8009,
    this.modelName,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CastDeviceInfo &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          host == other.host &&
          port == other.port &&
          modelName == other.modelName;

  @override
  int get hashCode => Object.hash(id, name, host, port, modelName);

  @override
  String toString() => 'CastDeviceInfo($name @ $host:$port, id=$id)';
}

/// An audio, text, or video track reported by the Cast receiver or attached
/// externally when loading media.
@immutable
class CastTrack {
  final int trackId;
  final String type; // 'AUDIO', 'TEXT', 'VIDEO'
  final String? name;
  final String? language;
  final String? subtype;
  final String? trackContentId;
  final String? trackContentType;
  final bool isExternal;

  const CastTrack({
    required this.trackId,
    required this.type,
    this.name,
    this.language,
    this.subtype,
    this.trackContentId,
    this.trackContentType,
    this.isExternal = false,
  });

  factory CastTrack.fromJson(Map<String, dynamic> json) {
    return CastTrack(
      trackId: (json['trackId'] as num?)?.toInt() ?? 0,
      type: (json['type'] as String? ?? '').toUpperCase(),
      name: json['name'] as String?,
      language: json['language'] as String?,
      subtype: json['subtype'] as String?,
      trackContentId: json['trackContentId'] as String?,
      trackContentType: json['trackContentType'] as String?,
      isExternal: false,
    );
  }

  /// JSON payload expected by Google Cast `LOAD` for external sidecar tracks.
  Map<String, dynamic> toCastJson() => {
    'trackId': trackId,
    'type': type,
    if (subtype != null) 'subtype': subtype,
    if (trackContentId != null) 'trackContentId': trackContentId,
    if (trackContentType != null) 'trackContentType': trackContentType,
    if (name != null) 'name': name,
    if (language != null) 'language': language,
  };

  /// Display label for pickers.
  String get displayLabel {
    final trimmedName = name?.trim() ?? '';
    final trimmedLang = language?.trim() ?? '';
    if (trimmedName.isNotEmpty) return trimmedName;
    if (trimmedLang.isNotEmpty) return trimmedLang.toUpperCase();
    return 'Track $trackId';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CastTrack &&
          runtimeType == other.runtimeType &&
          trackId == other.trackId &&
          type == other.type &&
          name == other.name &&
          language == other.language &&
          subtype == other.subtype &&
          trackContentId == other.trackContentId &&
          trackContentType == other.trackContentType &&
          isExternal == other.isExternal;

  @override
  int get hashCode => Object.hash(
    trackId,
    type,
    name,
    language,
    subtype,
    trackContentId,
    trackContentType,
    isExternal,
  );
}

/// Snapshot of the remote Cast receiver's media and volume status.
@immutable
class CastMediaStatus {
  final int? mediaSessionId;
  final String playerState; // 'IDLE', 'BUFFERING', 'PLAYING', 'PAUSED'
  final String? idleReason;
  final Duration currentTime;
  final Duration duration;
  final bool isLive;
  final List<CastTrack> tracks;
  final List<int> activeTrackIds;
  final double volumeLevel;
  final bool isMuted;

  const CastMediaStatus({
    this.mediaSessionId,
    this.playerState = 'IDLE',
    this.idleReason,
    this.currentTime = Duration.zero,
    this.duration = Duration.zero,
    this.isLive = false,
    this.tracks = const [],
    this.activeTrackIds = const [],
    this.volumeLevel = 1.0,
    this.isMuted = false,
  });

  bool get isPlaying => playerState == 'PLAYING';
  bool get isBuffering => playerState == 'BUFFERING';

  CastMediaStatus copyWith({
    Object? mediaSessionId = _sentinel,
    String? playerState,
    Object? idleReason = _sentinel,
    Duration? currentTime,
    Duration? duration,
    bool? isLive,
    List<CastTrack>? tracks,
    List<int>? activeTrackIds,
    double? volumeLevel,
    bool? isMuted,
  }) {
    return CastMediaStatus(
      mediaSessionId: mediaSessionId == _sentinel
          ? this.mediaSessionId
          : (mediaSessionId as int?),
      playerState: playerState ?? this.playerState,
      idleReason: idleReason == _sentinel
          ? this.idleReason
          : (idleReason as String?),
      currentTime: currentTime ?? this.currentTime,
      duration: duration ?? this.duration,
      isLive: isLive ?? this.isLive,
      tracks: tracks ?? this.tracks,
      activeTrackIds: activeTrackIds ?? this.activeTrackIds,
      volumeLevel: volumeLevel ?? this.volumeLevel,
      isMuted: isMuted ?? this.isMuted,
    );
  }
}

/// Active casting state exposed by `CinemaPlayerState.cast`.
@immutable
class CastPlayback {
  final CastDeviceInfo device;
  final bool isConnecting;
  final bool isPlaying;
  final bool isBuffering;
  final Duration position;
  final Duration duration;
  final double volumeLevel;
  final bool isMuted;
  final List<CastTrack> tracks;
  final List<int> activeTrackIds;
  final String? externalSubtitleLabel;

  const CastPlayback({
    required this.device,
    this.isConnecting = false,
    this.isPlaying = false,
    this.isBuffering = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.volumeLevel = 1.0,
    this.isMuted = false,
    this.tracks = const [],
    this.activeTrackIds = const [],
    this.externalSubtitleLabel,
  });

  List<CastTrack> get audioTracks =>
      tracks.where((t) => t.type == 'AUDIO').toList(growable: false);

  List<CastTrack> get textTracks =>
      tracks.where((t) => t.type == 'TEXT').toList(growable: false);

  int? get activeAudioTrackId {
    for (final id in activeTrackIds) {
      if (tracks.any((t) => t.trackId == id && t.type == 'AUDIO')) return id;
    }
    return null;
  }

  int? get activeTextTrackId {
    for (final id in activeTrackIds) {
      if (tracks.any((t) => t.trackId == id && t.type == 'TEXT')) return id;
    }
    return null;
  }

  CastPlayback copyWith({
    CastDeviceInfo? device,
    bool? isConnecting,
    bool? isPlaying,
    bool? isBuffering,
    Duration? position,
    Duration? duration,
    double? volumeLevel,
    bool? isMuted,
    List<CastTrack>? tracks,
    List<int>? activeTrackIds,
    Object? externalSubtitleLabel = _sentinel,
  }) {
    return CastPlayback(
      device: device ?? this.device,
      isConnecting: isConnecting ?? this.isConnecting,
      isPlaying: isPlaying ?? this.isPlaying,
      isBuffering: isBuffering ?? this.isBuffering,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      volumeLevel: volumeLevel ?? this.volumeLevel,
      isMuted: isMuted ?? this.isMuted,
      tracks: tracks ?? this.tracks,
      activeTrackIds: activeTrackIds ?? this.activeTrackIds,
      externalSubtitleLabel: externalSubtitleLabel == _sentinel
          ? this.externalSubtitleLabel
          : (externalSubtitleLabel as String?),
    );
  }
}

/// Request payload passed to `CastV2Client.load`.
@immutable
class CastLoadRequest {
  final String contentId;
  final String contentType;
  final String streamType; // 'BUFFERED' or 'LIVE'
  final Duration? currentTime;
  final String title;
  final String? subtitle;
  final String? seriesTitle;
  final int? season;
  final int? episode;
  final String? imageUrl;
  final List<CastTrack> tracks;
  final List<int> activeTrackIds;
  final Map<String, dynamic>? textTrackStyle;
  final String? preferredAudioLanguage;

  const CastLoadRequest({
    required this.contentId,
    required this.contentType,
    required this.streamType,
    this.currentTime,
    required this.title,
    this.subtitle,
    this.seriesTitle,
    this.season,
    this.episode,
    this.imageUrl,
    this.tracks = const [],
    this.activeTrackIds = const [],
    this.textTrackStyle,
    this.preferredAudioLanguage,
  });

  bool get isLive => streamType == 'LIVE';

  /// Builds the Cast `MediaInfo.metadata` map for Google Home and the TV UI.
  Map<String, dynamic> toMetadataJson() {
    final isTvShow = !isLive && (season != null || episode != null);
    final metadataType = isLive ? 0 : (isTvShow ? 2 : 1);
    final map = <String, dynamic>{'metadataType': metadataType, 'title': title};
    if (subtitle != null && subtitle!.isNotEmpty) {
      map['subtitle'] = subtitle;
    }
    if (isTvShow) {
      if (seriesTitle != null && seriesTitle!.isNotEmpty) {
        map['seriesTitle'] = seriesTitle;
      }
      if (season != null) map['season'] = season;
      if (episode != null) map['episode'] = episode;
    }
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      map['images'] = [
        {'url': imageUrl},
      ];
    }
    return map;
  }

  CastLoadRequest copyWith({
    String? contentId,
    String? contentType,
    String? streamType,
    Object? currentTime = _sentinel,
    String? title,
    Object? subtitle = _sentinel,
    Object? seriesTitle = _sentinel,
    Object? season = _sentinel,
    Object? episode = _sentinel,
    Object? imageUrl = _sentinel,
    List<CastTrack>? tracks,
    List<int>? activeTrackIds,
    Object? textTrackStyle = _sentinel,
    Object? preferredAudioLanguage = _sentinel,
  }) {
    return CastLoadRequest(
      contentId: contentId ?? this.contentId,
      contentType: contentType ?? this.contentType,
      streamType: streamType ?? this.streamType,
      currentTime: currentTime == _sentinel
          ? this.currentTime
          : (currentTime as Duration?),
      title: title ?? this.title,
      subtitle: subtitle == _sentinel ? this.subtitle : (subtitle as String?),
      seriesTitle: seriesTitle == _sentinel
          ? this.seriesTitle
          : (seriesTitle as String?),
      season: season == _sentinel ? this.season : (season as int?),
      episode: episode == _sentinel ? this.episode : (episode as int?),
      imageUrl: imageUrl == _sentinel ? this.imageUrl : (imageUrl as String?),
      tracks: tracks ?? this.tracks,
      activeTrackIds: activeTrackIds ?? this.activeTrackIds,
      textTrackStyle: textTrackStyle == _sentinel
          ? this.textTrackStyle
          : (textTrackStyle as Map<String, dynamic>?),
      preferredAudioLanguage: preferredAudioLanguage == _sentinel
          ? this.preferredAudioLanguage
          : (preferredAudioLanguage as String?),
    );
  }
}

const Object _sentinel = Object();
