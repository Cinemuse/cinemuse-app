import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cinemuse_app/core/data/server_addresses_model.dart';
import 'package:cinemuse_app/features/streaming/remote/js_script_runner.dart';
import 'package:cinemuse_app/features/streaming/remote/kitsu_title_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _StubAdapter implements HttpClientAdapter {
  final FutureOr<ResponseBody> Function(RequestOptions options) handler;

  _StubAdapter(this.handler);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return await handler(options);
  }
}

void main() {
  group('JsScriptRunner', () {
    test(
      'runs async script with httpGet, htmlAttr, buildUrl, and trimHls',
      () async {
        final dio = Dio();
        dio.httpClientAdapter = _StubAdapter((options) {
          final path = options.uri.path;
          if (path == '/api/item') {
            return ResponseBody.fromString(
              jsonEncode({'embed': '/page?id=1'}),
              200,
              headers: {
                Headers.contentTypeHeader: ['application/json'],
              },
            );
          }
          if (path == '/page') {
            return ResponseBody.fromString(
              '<div data-page="{&quot;stream&quot;:&quot;https://cdn.example/master.m3u8&quot;}"></div>',
              200,
            );
          }
          if (path == '/master.m3u8') {
            return ResponseBody.fromString('''#EXTM3U
#EXT-X-MEDIA:TYPE=AUDIO,LANGUAGE="ita",URI="a.m3u8"
#EXT-X-MEDIA:TYPE=SUBTITLES,LANGUAGE="ita",NAME="Italian",URI="s_it.m3u8"
#EXT-X-MEDIA:TYPE=SUBTITLES,LANGUAGE="fra",NAME="French",URI="s_fr.m3u8"
#EXT-X-STREAM-INF:BANDWIDTH=1000,RESOLUTION=1280x720
720.m3u8''', 200);
          }
          return ResponseBody.fromString('not found', 404);
        });

        final runner = JsScriptRunner(
          dio: dio,
          kitsuTitles: KitsuTitleService(
            dio,
            () async => const ServerAddresses({
              'kitsu_api': 'https://kitsu.example/api/edge',
            }),
          ),
        );

        const script = r'''
async function run(ctx, tools) {
  const api = await tools.httpGet(tools.buildUrl(ctx.baseUrl + '/api/item', { q: 'test' }));
  if (api.status !== 200 || !api.json) return [];
  const page = await tools.httpGet(ctx.baseUrl + api.json.embed);
  const data = JSON.parse(tools.htmlAttr(page.text, '[data-page]', 'data-page'));
  const pl = await tools.httpGet(data.stream);
  const trimmed = await tools.trimHls(pl.text, ctx.preferredLanguages, 'k1');
  return [{
    url: trimmed.filePath,
    languages: trimmed.audioLanguages,
    onDemandSubtitles: trimmed.onDemandSubtitles,
    built: tools.buildUrl('https://cdn.example/v', { token: 'abc' }),
  }];
}
''';

        final result = await runner.run(
          script: script,
          ctx: {
            'baseUrl': 'https://site.example',
            'preferredLanguages': ['it'],
          },
        );

        final items = (result as List).cast<Map>();
        expect(items, hasLength(1));
        expect(items.first['url'].toString(), endsWith('.m3u8'));
        expect(items.first['languages'], ['ITA']);
        expect(items.first['built'], 'https://cdn.example/v?token=abc');
        expect((items.first['onDemandSubtitles'] as List), hasLength(1));
      },
    );

    test('catches syntax and runtime errors cleanly', () async {
      final runner = JsScriptRunner(dio: Dio());

      await expectLater(
        runner.run(script: 'async function run() { const = ; }', ctx: const {}),
        throwsA(isA<StateError>()),
      );

      await expectLater(
        runner.run(
          script: 'async function run() { throw new Error("boom"); }',
          ctx: const {},
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('kills infinite loops when timeout is reached', () async {
      final runner = JsScriptRunner(
        dio: Dio(),
        timeout: const Duration(milliseconds: 250),
      );

      await expectLater(
        runner.run(
          script: 'async function run() { while (true) {} }',
          ctx: const {},
        ),
        throwsA(isA<TimeoutException>()),
      );
    });
  });
}
