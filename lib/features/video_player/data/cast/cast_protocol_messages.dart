import 'package:cinemuse_app/features/video_player/domain/cast_models.dart';

/// Pure JSON payload builders and status parsers for CastV2 messages.
class CastProtocolMessages {
  const CastProtocolMessages._();

  /// Builds the `LOAD` message payload for [request].
  static Map<String, dynamic> buildLoadPayload(
    CastLoadRequest request,
    int requestId,
  ) {
    final media = <String, dynamic>{
      'contentId': request.contentId,
      'contentType': request.contentType,
      'streamType': request.streamType,
      'metadata': request.toMetadataJson(),
      if (request.tracks.isNotEmpty)
        'tracks': request.tracks.map((t) => t.toCastJson()).toList(),
      if (request.textTrackStyle != null)
        'textTrackStyle': request.textTrackStyle,
    };

    return <String, dynamic>{
      'type': 'LOAD',
      'requestId': requestId,
      'autoplay': true,
      'media': media,
      if (!request.isLive && request.currentTime != null)
        'currentTime': request.currentTime!.inSeconds.toDouble(),
      if (request.activeTrackIds.isNotEmpty)
        'activeTrackIds': request.activeTrackIds,
      if (request.preferredAudioLanguage != null &&
          request.preferredAudioLanguage!.isNotEmpty)
        'customData': {
          'preferredAudioLanguage': request.preferredAudioLanguage,
        },
    };
  }

  /// Extracts `(volumeLevel, isMuted, volumeChanged)` from a `RECEIVER_STATUS`
  /// `status` map relative to [current].
  static ({double level, bool muted, bool changed}) parseVolume(
    Map<dynamic, dynamic> status,
    CastMediaStatus current,
  ) {
    var level = current.volumeLevel;
    var muted = current.isMuted;
    var changed = false;
    final volume = status['volume'];
    if (volume is Map) {
      final rawLevel = (volume['level'] as num?)?.toDouble();
      final rawMuted = volume['muted'] as bool?;
      if (rawLevel != null) {
        final clamped = rawLevel.clamp(0.0, 1.0);
        if (clamped != level) {
          level = clamped;
          changed = true;
        }
      }
      if (rawMuted != null && rawMuted != muted) {
        muted = rawMuted;
        changed = true;
      }
    }
    return (level: level, muted: muted, changed: changed);
  }

  /// Finds the running application entry matching [appId], or `null`.
  static ({String? sessionId, String? transportId})? findApplication(
    Map<dynamic, dynamic> status,
    String appId,
  ) {
    final apps = status['applications'];
    if (apps is! List) return null;
    for (final app in apps) {
      if (app is Map && app['appId'] == appId) {
        return (
          sessionId: app['sessionId']?.toString(),
          transportId: app['transportId']?.toString(),
        );
      }
    }
    return null;
  }

  /// Parses the first item of a `MEDIA_STATUS` message, returning `null` if
  /// absent or if its `mediaSessionId` is in [retiredSessionIds].
  static CastMediaStatus? parseMediaStatus(
    Map<String, dynamic> json,
    CastMediaStatus current,
    Set<int> retiredSessionIds,
  ) {
    final statusList = json['status'];
    if (statusList is! List || statusList.isEmpty) return null;
    final raw = statusList.first;
    if (raw is! Map) return null;

    final sessionId = (raw['mediaSessionId'] as num?)?.toInt();
    if (sessionId != null && retiredSessionIds.contains(sessionId)) {
      return null;
    }

    final playerState = (raw['playerState'] as String?) ?? current.playerState;
    final idleReason = raw['idleReason'] as String?;

    final currentTimeRaw = raw['currentTime'] as num?;
    final currentTime = currentTimeRaw != null
        ? Duration(milliseconds: (currentTimeRaw * 1000).round())
        : current.currentTime;

    var duration = current.duration;
    var isLive = current.isLive;
    var tracks = current.tracks;
    final media = raw['media'];
    if (media is Map) {
      final durationRaw = media['duration'] as num?;
      if (durationRaw != null && durationRaw >= 0) {
        duration = Duration(milliseconds: (durationRaw * 1000).round());
      }
      final streamType = media['streamType'] as String?;
      if (streamType != null) {
        isLive = streamType == 'LIVE';
      }
      final rawTracks = media['tracks'];
      if (rawTracks is List) {
        tracks = rawTracks
            .whereType<Map>()
            .map((t) => CastTrack.fromJson(Map<String, dynamic>.from(t)))
            .toList(growable: false);
      }
    }

    final activeTrackIdsRaw = raw['activeTrackIds'];
    final activeTrackIds = activeTrackIdsRaw is List
        ? activeTrackIdsRaw
              .whereType<num>()
              .map((n) => n.toInt())
              .toList(growable: false)
        : current.activeTrackIds;

    return current.copyWith(
      mediaSessionId: sessionId ?? current.mediaSessionId,
      playerState: playerState,
      idleReason: idleReason,
      currentTime: currentTime,
      duration: duration,
      isLive: isLive,
      tracks: tracks,
      activeTrackIds: activeTrackIds,
    );
  }
}
