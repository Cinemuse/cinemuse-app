import 'package:cinemuse_app/features/live_tv/domain/epg_program.dart';

/// Web stub: no on-disk EPG cache in browsers.
class EpgStorageService {
  static const Duration defaultTtl = Duration(hours: 4);

  static String cacheFileName(String guideId) =>
      'cinemuse_epg_cache_$guideId.json';

  EpgStorageService({dynamic cacheDirectory});

  Future<Map<String, List<EpgProgram>>?> loadCachedEpg(
    String guideId, {
    String? expectedUrl,
    Duration ttl = defaultTtl,
  }) async => null;

  Future<void> saveCachedEpg(
    String guideId,
    String url,
    Map<String, List<EpgProgram>> epgData,
  ) async {}

  Future<void> deleteCachedEpg(String guideId) async {}
}
