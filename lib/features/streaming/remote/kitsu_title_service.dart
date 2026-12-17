import 'package:cinemuse_app/core/data/server_addresses_model.dart';
import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:dio/dio.dart';

/// Looks up anime titles on Kitsu and strips trailing season words for
/// fallback searches.
class KitsuTitleService {
  final Dio _dio;
  final ServerAddressesLoader _loadAddresses;

  static final _seasonWords = RegExp(
    r'[\s:\-–]+(?:(?:season|part|cour)\s*(?:\d+|[ivx]+)'
    r'|\d+(?:st|nd|rd|th)\s+(?:season|part|cour)|[ivx]+|\d+)$',
    caseSensitive: false,
  );

  static final _letter = RegExp(r'\p{L}', unicode: true);

  KitsuTitleService(this._dio, this._loadAddresses);

  /// Fetches the unique titles of [kitsuId], romaji first.
  Future<List<String>> fetchTitles(String kitsuId) async {
    final addresses = await _loadAddresses();
    final kitsuUrl = addresses.baseUrl(ServerAddress.kitsu);
    if (kitsuUrl == null) return const [];

    try {
      final res = await _dio.get(
        '$kitsuUrl/anime/${Uri.encodeComponent(kitsuId)}',
        queryParameters: {'fields[anime]': 'canonicalTitle,titles'},
      );
      final attributes = res.data?['data']?['attributes'];
      if (attributes is! Map) return const [];

      final titles = attributes['titles'];
      final candidates = [
        if (titles is Map) titles['en_jp'],
        attributes['canonicalTitle'],
        if (titles is Map) titles['en'],
      ];
      return candidates
          .whereType<String>()
          .map((t) => t.trim())
          .where((t) => t.isNotEmpty)
          .toSet()
          .toList();
    } on DioException catch (e, st) {
      final status = e.response?.statusCode;
      if (status == null) {
        throw NetworkFailure(
          'Kitsu lookup: no answer',
          cause: e,
          stackTrace: st,
        );
      }
      throw ServerFailure(
        'Kitsu lookup failed',
        statusCode: status,
        cause: e,
        stackTrace: st,
      );
    }
  }

  /// Strips trailing season words one step at a time, excluding duplicates
  /// already present in [titles] or empty results with no letters left.
  static List<String> withoutSeasonWords(List<String> titles) {
    final seen = titles.map((t) => t.toLowerCase()).toSet();
    final shorter = <String>[];
    for (var title in titles) {
      while (true) {
        final cut = title.replaceFirst(_seasonWords, '').trim();
        if (cut == title || !_letter.hasMatch(cut)) break;
        title = cut;
        if (seen.add(cut.toLowerCase())) shorter.add(cut);
      }
    }
    return shorter;
  }
}
