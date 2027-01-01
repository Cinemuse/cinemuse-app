import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/features/video_player/data/web_manifest_resolver.dart';
import 'package:cinemuse_app/features/video_player/domain/web_hls_models.dart';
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
          '{"manifestUrl":"https://proxy.example/s/abc/master.m3u8",'
          '"expiresAt":1700000000000,"isAnime":true,"sources":['
          '{"name":"Site A","languages":["ITA"],"height":1080,'
          '"manifestUrl":"https://proxy.example/s/abc/master.m3u8"},'
          '{"name":"Site A","languages":["JPN"],"height":720,'
          '"manifestUrl":"https://proxy.example/s/def/master.m3u8"},'
          '{"name":"Insecure","languages":["ITA"],"height":1080,'
          '"manifestUrl":"http://proxy.example/s/ghi/master.m3u8"}]}',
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
        animeLang: 'JA',
      );

      expect(result.isAnime, isTrue);
      expect(result.sources, [
        WebVideoSource(
          name: 'Site A',
          languages: const ['ITA'],
          height: 1080,
          manifestUrl: Uri.parse('https://proxy.example/s/abc/master.m3u8'),
        ),
        WebVideoSource(
          name: 'Site A',
          languages: const ['JPN'],
          height: 720,
          manifestUrl: Uri.parse('https://proxy.example/s/def/master.m3u8'),
        ),
      ]);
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
        'animeLang': 'ja',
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
        '{"sources":[{"manifestUrl":"https://proxy.example/s/def/master.m3u8"}]}',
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

    expect(result.sources.single.manifestUrl.path, '/s/def/master.m3u8');
    expect(result.isAnime, isFalse);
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

  test('fails when every video in the response is insecure', () async {
    when(() => adapter.fetch(any(), any(), any())).thenAnswer(
      (_) async => ResponseBody.fromString(
        '{"sources":[{"manifestUrl":"http://insecure.example/master.m3u8"}]}',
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
