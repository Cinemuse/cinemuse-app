import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/features/video_player/data/web_manifest_resolver.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockHttpClientAdapter extends Mock implements HttpClientAdapter {}

void main() {
  setUpAll(() {
    registerFallbackValue(RequestOptions(path: ''));
  });

  late Dio dio;
  late _MockHttpClientAdapter adapter;

  setUp(() {
    adapter = _MockHttpClientAdapter();
    dio = Dio()..httpClientAdapter = adapter;
  });

  test(
    'resolves movie manifest with Bearer token and no User-Agent header',
    () async {
      RequestOptions? captured;
      when(() => adapter.fetch(any(), any(), any())).thenAnswer((inv) async {
        captured = inv.positionalArguments[0] as RequestOptions;
        return ResponseBody.fromString(
          '{"manifestUrl":"https://proxy.example/s/abc/master.m3u8","expiresAt":1700000000000}',
          200,
          headers: {
            Headers.contentTypeHeader: ['application/json'],
          },
        );
      });

      final resolver = WebManifestResolver(
        dio: dio,
        getAccessToken: () => 'jwt-token-123',
      );
      final result = await resolver.resolve(
        baseUrl: 'https://proxy.example/',
        type: 'movie',
        tmdbId: '550',
        lang: 'IT',
      );

      expect(result.manifestUrl.host, 'proxy.example');
      expect(result.manifestUrl.path, '/s/abc/master.m3u8');
      expect(
        result.expiresAt,
        DateTime.fromMillisecondsSinceEpoch(1700000000000, isUtc: true),
      );
      expect(captured?.uri.host, 'proxy.example');
      expect(captured?.uri.path, '/api/resolve');
      expect(captured?.uri.queryParameters, {
        'type': 'movie',
        'tmdbId': '550',
        'lang': 'it',
      });
      expect(captured?.headers['Authorization'], 'Bearer jwt-token-123');
      expect(
        captured?.headers.keys.map((k) => k.toLowerCase()),
        isNot(contains('user-agent')),
      );
    },
  );

  test('normalizes series type and passes season/episode params', () async {
    RequestOptions? captured;
    when(() => adapter.fetch(any(), any(), any())).thenAnswer((inv) async {
      captured = inv.positionalArguments[0] as RequestOptions;
      return ResponseBody.fromString(
        '{"manifestUrl":"https://proxy.example/s/def/master.m3u8"}',
        200,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    });

    final resolver = WebManifestResolver(
      dio: dio,
      getAccessToken: () => 'jwt-token',
    );
    final result = await resolver.resolve(
      baseUrl: 'https://proxy.example',
      type: 'series',
      tmdbId: '1399',
      season: 2,
      episode: 5,
    );

    expect(result.manifestUrl.path, '/s/def/master.m3u8');
    expect(result.expiresAt, isNull);
    expect(captured?.uri.queryParameters, {
      'type': 'tv',
      'tmdbId': '1399',
      'season': '2',
      'episode': '5',
    });
  });

  test('throws AuthFailure when access token is missing', () async {
    final resolver = WebManifestResolver(dio: dio, getAccessToken: () => null);
    await expectLater(
      resolver.resolve(
        baseUrl: 'https://proxy.example',
        type: 'movie',
        tmdbId: '550',
      ),
      throwsA(isA<AuthFailure>()),
    );
  });

  test('rejects insecure baseUrl and invalid parameters', () async {
    final resolver = WebManifestResolver(
      dio: dio,
      getAccessToken: () => 'jwt-token',
    );

    await expectLater(
      resolver.resolve(
        baseUrl: 'http://proxy.example',
        type: 'movie',
        tmdbId: '550',
      ),
      throwsA(isA<StreamingFailure>()),
    );
    await expectLater(
      resolver.resolve(
        baseUrl: 'https://proxy.example',
        type: 'movie',
        tmdbId: 'abc',
      ),
      throwsA(isA<ValidationFailure>()),
    );
    await expectLater(
      resolver.resolve(
        baseUrl: 'https://proxy.example',
        type: 'tv',
        tmdbId: '1399',
        season: 1,
      ),
      throwsA(isA<ValidationFailure>()),
    );
    await expectLater(
      resolver.resolve(
        baseUrl: 'https://proxy.example',
        type: 'livetv',
        tmdbId: '1',
      ),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('maps 401, timeout, and 502 responses to AppFailure subtypes', () async {
    final resolver = WebManifestResolver(
      dio: dio,
      getAccessToken: () => 'jwt-token',
    );

    when(() => adapter.fetch(any(), any(), any())).thenAnswer(
      (inv) async => throw DioException.badResponse(
        statusCode: 401,
        requestOptions: inv.positionalArguments[0] as RequestOptions,
        response: Response(
          requestOptions: inv.positionalArguments[0] as RequestOptions,
          statusCode: 401,
        ),
      ),
    );
    await expectLater(
      resolver.resolve(
        baseUrl: 'https://proxy.example',
        type: 'movie',
        tmdbId: '550',
      ),
      throwsA(isA<AuthFailure>()),
    );

    when(() => adapter.fetch(any(), any(), any())).thenAnswer(
      (inv) async => throw DioException.connectionTimeout(
        timeout: const Duration(seconds: 1),
        requestOptions: inv.positionalArguments[0] as RequestOptions,
      ),
    );
    await expectLater(
      resolver.resolve(
        baseUrl: 'https://proxy.example',
        type: 'movie',
        tmdbId: '550',
      ),
      throwsA(isA<NetworkFailure>()),
    );

    when(() => adapter.fetch(any(), any(), any())).thenAnswer(
      (inv) async => throw DioException.badResponse(
        statusCode: 502,
        requestOptions: inv.positionalArguments[0] as RequestOptions,
        response: Response(
          requestOptions: inv.positionalArguments[0] as RequestOptions,
          statusCode: 502,
        ),
      ),
    );
    await expectLater(
      resolver.resolve(
        baseUrl: 'https://proxy.example',
        type: 'movie',
        tmdbId: '550',
      ),
      throwsA(isA<StreamingFailure>()),
    );
  });

  test('rejects invalid or insecure manifestUrl in response', () async {
    when(() => adapter.fetch(any(), any(), any())).thenAnswer(
      (_) async => ResponseBody.fromString(
        '{"manifestUrl":"http://insecure.example/master.m3u8"}',
        200,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      ),
    );

    final resolver = WebManifestResolver(
      dio: dio,
      getAccessToken: () => 'jwt-token',
    );
    await expectLater(
      resolver.resolve(
        baseUrl: 'https://proxy.example',
        type: 'movie',
        tmdbId: '550',
      ),
      throwsA(isA<StreamingFailure>()),
    );
  });
}
