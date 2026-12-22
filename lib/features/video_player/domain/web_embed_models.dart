import 'dart:convert';

import 'package:equatable/equatable.dart';

/// Builds the embed player URL for a movie, TV episode, or YouTube trailer.
///
/// The embed host for movies and series is loaded at runtime from
/// `server_addresses` (`ServerAddress.movieSite`), never hardcoded.
Uri? buildWebEmbedUrl({
  required String? baseUrl,
  required String type,
  required String queryId,
  int? season,
  int? episode,
  String? lang,
  int startAtSeconds = 0,
  String? primaryColorHex,
  String? secondaryColorHex,
}) {
  final trimmedId = queryId.trim();
  if (trimmedId.isEmpty) return null;

  if (type == 'youtube') {
    return Uri.https('www.youtube-nocookie.com', '/embed/$trimmedId', const {
      'autoplay': '1',
      'rel': '0',
    });
  }

  if (baseUrl == null || baseUrl.trim().isEmpty) return null;
  final parsedBase = Uri.tryParse(baseUrl.trim());
  if (parsedBase == null ||
      parsedBase.scheme != 'https' ||
      parsedBase.host.isEmpty) {
    return null;
  }

  final String path;
  if (type == 'movie') {
    path = '/movie/$trimmedId';
  } else if ((type == 'tv' || type == 'series') &&
      season != null &&
      episode != null) {
    path = '/tv/$trimmedId/$season/$episode';
  } else {
    return null;
  }

  final queryParameters = <String, String>{'autoplay': 'true'};
  final cleanLang = lang?.trim().toLowerCase();
  if (cleanLang != null && cleanLang.isNotEmpty) {
    queryParameters['lang'] = cleanLang;
  }
  if (startAtSeconds > 0) {
    queryParameters['startAt'] = '$startAtSeconds';
  }
  final primary = _normalizeHexColor(primaryColorHex);
  if (primary != null) {
    queryParameters['primaryColor'] = primary;
  }
  final secondary = _normalizeHexColor(secondaryColorHex);
  if (secondary != null) {
    queryParameters['secondaryColor'] = secondary;
  }

  final normalizedBasePath = parsedBase.path.replaceFirst(RegExp(r'/+$'), '');
  return parsedBase.replace(
    path: '$normalizedBasePath$path',
    queryParameters: queryParameters,
  );
}

String? _normalizeHexColor(String? raw) {
  if (raw == null) return null;
  final cleaned = raw.trim().replaceFirst(RegExp(r'^#'), '');
  if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(cleaned)) return null;
  return cleaned.toLowerCase();
}

/// Playback lifecycle events posted by the embedded player via `postMessage`.
enum WebEmbedEventType { play, pause, seeked, ended, timeupdate }

/// Parsed playback event emitted by the embedded player iframe.
class WebEmbedEvent extends Equatable {
  final WebEmbedEventType type;
  final double? currentTime;
  final double? duration;

  const WebEmbedEvent({required this.type, this.currentTime, this.duration});

  @override
  List<Object?> get props => [type, currentTime, duration];
}

/// Parses a `window.postMessage` payload from the embedded player.
///
/// Accepts either a JSON-encoded string or a decoded map, and supports both
/// wrapped `{ "type": "PLAYER_EVENT", "data": { "event": ..., ... } }` and
/// flat `{ "event": ..., "currentTime": ..., "duration": ... }` payloads.
WebEmbedEvent? parseWebEmbedMessage(Object? raw) {
  Object? decoded = raw;
  if (raw is String) {
    final trimmed = raw.trim();
    if (!trimmed.startsWith('{')) return null;
    try {
      decoded = jsonDecode(trimmed);
    } on FormatException {
      return null;
    }
  }
  if (decoded is! Map) return null;

  final payload = _extractEventPayload(decoded);
  if (payload == null) return null;

  final eventName = payload['event'];
  if (eventName is! String) return null;

  final type = switch (eventName.trim().toLowerCase()) {
    'play' => WebEmbedEventType.play,
    'pause' => WebEmbedEventType.pause,
    'seeked' => WebEmbedEventType.seeked,
    'ended' => WebEmbedEventType.ended,
    'timeupdate' => WebEmbedEventType.timeupdate,
    _ => null,
  };
  if (type == null) return null;

  return WebEmbedEvent(
    type: type,
    currentTime: _readNonNegativeDouble(payload['currentTime']),
    duration: _readNonNegativeDouble(payload['duration']),
  );
}

Map? _extractEventPayload(Map decoded) {
  final messageType = decoded['type'];
  if (messageType is String) {
    if (messageType == 'PLAYER_EVENT') {
      final data = decoded['data'];
      if (data is Map) return data;
      return decoded;
    }
    if (decoded['event'] == null) return null;
  }
  return decoded;
}

double? _readNonNegativeDouble(Object? value) {
  final double? parsed = switch (value) {
    final num n => n.toDouble(),
    final String s => double.tryParse(s.trim()),
    _ => null,
  };
  if (parsed == null || parsed.isNaN || parsed.isInfinite || parsed < 0) {
    return null;
  }
  return parsed;
}
