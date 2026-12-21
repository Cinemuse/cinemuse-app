import 'package:cinemuse_app/core/data/remote_source_model.dart';
import 'package:cinemuse_app/core/utils/app_logger.dart';
import 'package:cinemuse_app/features/streaming/models/stream_candidate.dart';
import 'package:cinemuse_app/features/streaming/models/stream_metadata.dart';
import 'package:cinemuse_app/features/streaming/models/stream_search_context.dart';
import 'package:cinemuse_app/features/streaming/ranking/language_codes.dart';
import 'package:cinemuse_app/features/streaming/remote/js_script_runner.dart';
import 'package:cinemuse_app/features/streaming/sources/base_source.dart';

/// Runs a server-hosted JavaScript scraper locally on the device through
/// [JsScriptRunner].
class RemoteScriptSource implements BaseSource {
  static const String _logTag = 'RemoteScriptSource';

  final RemoteSource _source;
  final JsScriptRunner _runner;

  RemoteScriptSource(this._source, this._runner);

  @override
  String get name => _source.displayName;

  @override
  Set<String> get supportedCategories => _source.categorySet;

  @override
  Future<List<StreamCandidate>> search(StreamSearchContext context) async {
    final ctx = _buildContext(context);
    try {
      final raw = await _runner.run(script: _source.script, ctx: ctx);
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((item) => _toCandidate(item, context))
          .whereType<StreamCandidate>()
          .toList();
    } catch (e) {
      AppLogger.warn(_logTag, '$name failed', error: e);
      return const [];
    }
  }

  Map<String, Object?> _buildContext(StreamSearchContext context) {
    final mapping = context.mapping;
    return {
      'baseUrl': _source.baseUrl,
      'displayName': _source.displayName,
      'tmdbId': context.tmdbId,
      'imdbId': context.imdbId,
      'type': context.type,
      'title': context.title,
      'season': context.season,
      'episode': context.episode,
      'episodeName': context.episodeName,
      'seasonName': context.seasonName,
      'isAnime': context.isAnime,
      'preferredLanguages': context.preferredLanguages,
      if (mapping != null)
        'mapping': {
          'kitsuId': mapping.kitsuId,
          'anilistId': mapping.anilistId,
          'anidbId': mapping.anidbId,
          'absoluteEpisode': mapping.absoluteEpisode,
        },
    };
  }

  StreamCandidate? _toCandidate(
    Map<dynamic, dynamic> raw,
    StreamSearchContext context,
  ) {
    final url = raw['url']?.toString();
    final infoHash = raw['infoHash']?.toString() ?? '';
    final magnet = raw['magnet']?.toString() ?? '';
    if ((url == null || url.isEmpty) && infoHash.isEmpty && magnet.isEmpty) {
      return null;
    }

    final title = raw['title']?.toString();
    final rawHeaders = raw['headers'];
    final headers = rawHeaders is Map
        ? rawHeaders.map((k, v) => MapEntry(k.toString(), v.toString()))
        : null;

    final rawLangs = raw['languages'];
    final languages = rawLangs is Iterable
        ? rawLangs
              .map((e) => LanguageCodes.normalize(e.toString()))
              .where((e) => e.isNotEmpty)
              .toSet()
              .toList()
        : const <String>[];

    final rawSubs = raw['onDemandSubtitles'];
    final onDemandSubtitles = rawSubs is Iterable
        ? rawSubs
              .whereType<Map>()
              .map((s) => s.map((k, v) => MapEntry(k.toString(), v.toString())))
              .toList()
        : const <Map<String, String>>[];

    final resolution = _parseResolution(raw['resolution']);
    final quality = _parseQuality(raw['quality']?.toString());
    final reconnects = raw['reconnects'] is bool
        ? raw['reconnects'] as bool
        : true;
    final seeds = raw['seeds'] is num ? (raw['seeds'] as num).toInt() : 0;
    final sizeInBytes = raw['sizeInBytes'] is num
        ? (raw['sizeInBytes'] as num).toInt()
        : null;
    final absEp = raw['absoluteEpisode'] is num
        ? (raw['absoluteEpisode'] as num).toInt()
        : context.mapping?.absoluteEpisode;

    final rawCastUrl = raw['castUrl']?.toString();
    final castUrl = (rawCastUrl != null && rawCastUrl.isNotEmpty)
        ? rawCastUrl
        : null;
    final isCastable =
        infoHash.isEmpty && magnet.isEmpty && url != null && url.isNotEmpty;

    return StreamCandidate(
      kind: StreamSourceKind.vod,
      title: (title != null && title.isNotEmpty)
          ? title
          : '${context.title} [$name]',
      infoHash: infoHash,
      magnet: magnet,
      seeds: seeds,
      provider: name,
      absoluteEpisode: absEp,
      url: url,
      sizeInBytes: sizeInBytes,
      headers: headers,
      reconnects: reconnects,
      castUrl: castUrl,
      isCastable: isCastable,
      metadata: StreamMetadata(
        video: VideoMetadata(resolution: resolution),
        audio: const AudioMetadata(),
        languages: languages,
        quality: quality,
        custom: {
          if (onDemandSubtitles.isNotEmpty)
            'onDemandSubtitles': onDemandSubtitles,
        },
      ),
    );
  }

  static VideoResolution _parseResolution(Object? value) {
    if (value is num) {
      final h = value.toInt();
      if (h >= 2160) return VideoResolution.r2160p;
      if (h >= 1440) return VideoResolution.r1440p;
      if (h >= 1080) return VideoResolution.r1080p;
      if (h >= 720) return VideoResolution.r720p;
      if (h >= 480) return VideoResolution.r480p;
      return VideoResolution.unknown;
    }
    if (value is String) {
      final lower = value.trim().toLowerCase();
      if (lower == '4k' || lower == '2160p') return VideoResolution.r2160p;
      if (lower == '2k' || lower == '1440p') return VideoResolution.r1440p;
      if (lower == '1080p' || lower == 'fhd') return VideoResolution.r1080p;
      if (lower == '720p' || lower == 'hd') return VideoResolution.r720p;
      if (lower == '480p' || lower == 'sd') return VideoResolution.r480p;
    }
    return VideoResolution.unknown;
  }

  static ReleaseQuality _parseQuality(String? value) {
    if (value == null || value.isEmpty) return ReleaseQuality.webdl;
    final lower = value.trim().toLowerCase();
    for (final q in ReleaseQuality.values) {
      if (q.name.toLowerCase() == lower || q.label.toLowerCase() == lower) {
        return q;
      }
    }
    return ReleaseQuality.webdl;
  }
}
