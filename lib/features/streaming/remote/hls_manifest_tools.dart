import 'dart:io';

import 'package:cinemuse_app/core/utils/app_logger.dart';
import 'package:cinemuse_app/features/streaming/models/stream_metadata.dart';
import 'package:cinemuse_app/features/streaming/ranking/language_codes.dart';
import 'package:cinemuse_app/features/streaming/ranking/stream_parser.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Result of trimming unused subtitle renditions out of an HLS master manifest.
class TrimmedHlsManifest {
  final String content;
  final List<String> audioLanguages;
  final List<Map<String, String>> onDemandSubtitles;

  const TrimmedHlsManifest({
    required this.content,
    required this.audioLanguages,
    required this.onDemandSubtitles,
  });
}

/// Summary extracted from an HLS master playlist.
class HlsPlaylistSummary {
  final List<String> languages;
  final int maxHeight;
  final VideoResolution resolution;

  const HlsPlaylistSummary({
    required this.languages,
    required this.maxHeight,
    required this.resolution,
  });
}

/// Shared HLS master-playlist helpers for remote source scripts.
class HlsManifestTools {
  static const String _logTag = 'HlsManifestTools';
  static const Duration _manifestMaxAge = Duration(hours: 12);

  const HlsManifestTools._();

  /// Filters out unused subtitle renditions so mpv doesn't probe dozens of
  /// subtitle tracks at startup. Unused tracks stay in `onDemandSubtitles` so
  /// the player can still load them when picked.
  static TrimmedHlsManifest trimMasterManifest(
    String rawManifest,
    List<String> preferredLanguages,
  ) {
    final lines = rawManifest.split(RegExp(r'\r?\n'));
    final filteredLines = <String>[];
    final audioLanguages = <String>{};
    final preferredSubtitleLines = <String>[];
    final otherSubtitleLines = <String>[];
    final onDemandSubtitles = <Map<String, String>>[];

    for (final line in lines) {
      if (line.startsWith('#EXT-X-MEDIA:TYPE=AUDIO')) {
        final lang = _extractAttribute(line, 'LANGUAGE');
        if (lang != null && lang.isNotEmpty) {
          audioLanguages.add(LanguageCodes.normalize(lang));
        }
        filteredLines.add(line);
      } else if (line.startsWith('#EXT-X-MEDIA:TYPE=SUBTITLES')) {
        final lang = _extractAttribute(line, 'LANGUAGE') ?? '';
        final name = _extractAttribute(line, 'NAME') ?? lang;
        final uri = _extractAttribute(line, 'URI') ?? '';

        if (_isPreferredSubtitleLine(line, preferredLanguages)) {
          preferredSubtitleLines.add(line);
        } else {
          otherSubtitleLines.add(line);
          if (uri.isNotEmpty) {
            onDemandSubtitles.add({'name': name, 'language': lang, 'uri': uri});
          }
        }
      } else {
        filteredLines.add(line);
      }
    }

    final List<String> finalSubtitles;
    if (preferredSubtitleLines.isNotEmpty) {
      finalSubtitles = preferredSubtitleLines;
    } else if (otherSubtitleLines.isNotEmpty) {
      final fallbackLine = otherSubtitleLines.first;
      finalSubtitles = [fallbackLine];
      final fallbackUri = _extractAttribute(fallbackLine, 'URI') ?? '';
      onDemandSubtitles.removeWhere((item) => item['uri'] == fallbackUri);
    } else {
      finalSubtitles = const [];
    }

    final insertIdx = filteredLines.indexWhere(
      (l) => l.startsWith('#EXT-X-STREAM-INF'),
    );
    if (insertIdx != -1) {
      filteredLines.insertAll(insertIdx, finalSubtitles);
    } else {
      filteredLines.addAll(finalSubtitles);
    }

    return TrimmedHlsManifest(
      content: filteredLines.join('\n'),
      audioLanguages: audioLanguages.toList(),
      onDemandSubtitles: onDemandSubtitles,
    );
  }

  /// Writes a trimmed HLS manifest to a temporary `.m3u8` file and cleans up
  /// expired ones older than 12 hours.
  static Future<String> writeManifestToTempFile(
    String content,
    String cacheKey,
  ) async {
    Directory tempDir;
    try {
      tempDir = await getTemporaryDirectory();
    } catch (e) {
      AppLogger.debug(_logTag, 'No app temp folder, using system temp: $e');
      tempDir = Directory.systemTemp;
    }
    final dir = Directory('${tempDir.path}/movie_playlists');
    await dir.create(recursive: true);
    await deleteStaleManifests(dir);
    final file = File('${dir.path}/movie_${cacheKey.hashCode.abs()}.m3u8');
    await file.writeAsString(content);
    return file.path;
  }

  /// Deletes playlists written more than [_manifestMaxAge] ago from [dir].
  @visibleForTesting
  static Future<void> deleteStaleManifests(Directory dir) async {
    final cutoff = DateTime.now().subtract(_manifestMaxAge);
    await for (final entity in dir.list()) {
      if (entity is! File || !entity.path.endsWith('.m3u8')) continue;
      try {
        if (entity.lastModifiedSync().isBefore(cutoff)) {
          await entity.delete();
        }
      } on FileSystemException catch (e) {
        AppLogger.warn(_logTag, 'Could not delete an old playlist', error: e);
      }
    }
  }

  /// Extracts audio languages and the highest video resolution from [playlist].
  static HlsPlaylistSummary inspectMasterPlaylist(String playlist) {
    final languages = {
      for (final match in RegExp(
        r'#EXT-X-MEDIA:TYPE=AUDIO.*LANGUAGE="([^"]+)"',
      ).allMatches(playlist))
        LanguageCodes.normalize(match.group(1)!),
    }.toList();

    String? biggest;
    var biggestHeight = 0;
    for (final match in RegExp(
      r'RESOLUTION=(\d+)x(\d+)',
    ).allMatches(playlist)) {
      final height = int.parse(match.group(2)!);
      if (height > biggestHeight) {
        biggestHeight = height;
        biggest = '${match.group(1)}x$height';
      }
    }
    return HlsPlaylistSummary(
      languages: languages,
      maxHeight: biggestHeight,
      resolution: biggest == null
          ? VideoResolution.unknown
          : StreamParser.parse(biggest).video.resolution,
    );
  }

  static String? _extractAttribute(String line, String attrName) {
    final match = RegExp('$attrName="([^"]+)"').firstMatch(line);
    return match?.group(1);
  }

  static bool _isPreferredSubtitleLine(
    String line,
    List<String> preferredLanguages,
  ) {
    final lang = _extractAttribute(line, 'LANGUAGE')?.toLowerCase();
    final name = _extractAttribute(line, 'NAME')?.toLowerCase();
    if (lang == null && name == null) return false;

    for (final pref in preferredLanguages) {
      final p = pref.toLowerCase();
      if (lang != null && _matchesLanguageCode(lang, p)) return true;
      if (name != null && _matchesDisplayName(name, p)) return true;
    }
    return false;
  }

  static bool _matchesLanguageCode(String lang, String pref) {
    if (lang == pref || lang == '$pref-forced') return true;
    if ((pref == 'it' || pref == 'ita') &&
        (lang == 'it' || lang == 'ita' || lang == 'ita-forced')) {
      return true;
    }
    if ((pref == 'en' || pref == 'eng') &&
        (lang == 'en' || lang == 'eng' || lang == 'eng-forced')) {
      return true;
    }
    return false;
  }

  static bool _matchesDisplayName(String name, String pref) {
    if (pref == 'it' || pref == 'ita') return name.startsWith('italian');
    if (pref == 'en' || pref == 'eng') return name.startsWith('english');
    return name.startsWith(pref);
  }
}
