import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/core/network/retry_interceptor.dart';
import 'package:cinemuse_app/core/services/system/supabase_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Result returned by the authenticated Web manifest-only service.
class ResolvedWebManifest {
  final Uri manifestUrl;
  final DateTime? expiresAt;

  const ResolvedWebManifest({required this.manifestUrl, this.expiresAt});
}

/// Provides [WebManifestResolver] using a clean [Dio] client without a custom
/// `User-Agent` header so browsers avoid forbidden-header/CORS preflight
/// rejections.
final webManifestResolverProvider = Provider.autoDispose<WebManifestResolver>((
  ref,
) {
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );
  dio.interceptors.add(RetryInterceptor(dio));
  ref.onDispose(dio.close);

  return WebManifestResolver(
    dio: dio,
    getAccessToken: () =>
        ref.read(supabaseClientProvider).auth.currentSession?.accessToken,
  );
});

/// Calls `/api/resolve` on the authenticated manifest service stored under
/// `server_addresses` (`ServerAddress.webManifestProxy`).
class WebManifestResolver {
  static final _digitsOnly = RegExp(r'^\d+$');

  final Dio _dio;
  final String? Function() _getAccessToken;

  WebManifestResolver({
    required Dio dio,
    required String? Function() getAccessToken,
  }) : _dio = dio,
       _getAccessToken = getAccessToken;

  Future<ResolvedWebManifest> resolve({
    required String baseUrl,
    required String type,
    required String tmdbId,
    int? season,
    int? episode,
    String? lang,
  }) async {
    final parsedBase = _parseSecureUri(baseUrl);
    if (parsedBase == null) {
      throw const StreamingFailure('Web stream service address is invalid');
    }

    final cleanId = tmdbId.trim();
    if (!_digitsOnly.hasMatch(cleanId)) {
      throw const ValidationFailure('Invalid title id');
    }

    final normalizedType = switch (type) {
      'movie' => 'movie',
      'tv' || 'series' => 'tv',
      _ => throw const ValidationFailure('Unsupported media type'),
    };

    if (normalizedType == 'tv' &&
        (season == null || season < 0 || episode == null || episode < 1)) {
      throw const ValidationFailure('Invalid season or episode');
    }

    final token = _getAccessToken()?.trim();
    if (token == null || token.isEmpty) {
      throw const AuthFailure('Sign in required to play streams');
    }

    final basePath = parsedBase.path.replaceFirst(RegExp(r'/+$'), '');
    final queryParameters = <String, String>{
      'type': normalizedType,
      'tmdbId': cleanId,
      if (normalizedType == 'tv') 'season': '$season',
      if (normalizedType == 'tv') 'episode': '$episode',
    };
    final cleanLang = lang?.trim().toLowerCase();
    if (cleanLang != null && cleanLang.isNotEmpty) {
      queryParameters['lang'] = cleanLang;
    }

    final uri = parsedBase.replace(
      path: '$basePath/api/resolve',
      queryParameters: queryParameters,
    );

    final Response<Object?> response;
    try {
      response = await _dio.getUri<Object?>(
        uri,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/json',
          },
        ),
      );
    } on DioException catch (e, st) {
      throw _mapDioError(e, st);
    }

    final data = response.data;
    if (data is! Map) {
      throw const StreamingFailure('Web stream service returned invalid data');
    }

    final rawManifestUrl = data['manifestUrl'];
    final manifestUrl = rawManifestUrl is String
        ? _parseSecureUri(rawManifestUrl)
        : null;
    if (manifestUrl == null) {
      throw const StreamingFailure('Web stream manifest URL is invalid');
    }

    final rawExpiresAt = data['expiresAt'];
    final expiresAt = rawExpiresAt is num && rawExpiresAt.isFinite
        ? DateTime.fromMillisecondsSinceEpoch(rawExpiresAt.toInt(), isUtc: true)
        : null;

    return ResolvedWebManifest(manifestUrl: manifestUrl, expiresAt: expiresAt);
  }

  static Uri? _parseSecureUri(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
    return uri;
  }

  static AppFailure _mapDioError(DioException error, StackTrace st) {
    final status = error.response?.statusCode;
    if (status == 401) {
      return AuthFailure(
        'Session rejected by web stream service',
        cause: error,
        stackTrace: st,
      );
    }
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError) {
      return NetworkFailure(
        'Could not reach web stream service',
        cause: error,
        stackTrace: st,
      );
    }
    return StreamingFailure(
      'Web stream resolve failed${status != null ? ' ($status)' : ''}',
      cause: error,
      stackTrace: st,
    );
  }
}
