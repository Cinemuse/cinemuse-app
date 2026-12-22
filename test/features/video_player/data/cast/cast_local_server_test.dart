import 'dart:convert';
import 'dart:io';

import 'package:cinemuse_app/features/video_player/data/cast/cast_local_server_io.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CastLocalServer helpers', () {
    test('srtToVtt strips BOM, normalizes CRLF, and converts commas', () {
      const srt =
          '\uFEFF1\r\n'
          '00:00:01,250 --> 00:00:03,500\r\n'
          'Hello world\r\n'
          'Line two\r\n\r\n'
          '2\r\n'
          '00:00:04,000 --> 00:00:05,750\r\n'
          'Second cue\r\n';

      final vtt = CastLocalServer.srtToVtt(srt);

      expect(vtt, startsWith('WEBVTT\n\n'));
      expect(vtt, contains('00:00:01.250 --> 00:00:03.500'));
      expect(vtt, contains('00:00:04.000 --> 00:00:05.750'));
      expect(vtt, isNot(contains('\r')));
      expect(vtt, isNot(contains('\uFEFF')));
    });

    test('srtToVtt keeps existing WEBVTT header intact', () {
      const input =
          '\uFEFFWEBVTT\r\n\r\n00:00:01.000 --> 00:00:02.000\r\nHi\r\n';

      final vtt = CastLocalServer.srtToVtt(input);

      expect(vtt, startsWith('WEBVTT\n\n'));
      expect(RegExp('WEBVTT').allMatches(vtt), hasLength(1));
    });

    test('selectLanIp prefers target subnet over Tailscale and loopback', () {
      final ip = CastLocalServer.selectLanIp(const [
        '127.0.0.1',
        '100.80.1.2',
        '169.254.1.5',
        '192.168.1.25',
      ], '192.168.1.17');
      expect(ip, '192.168.1.25');
    });

    test('selectLanIp falls back to RFC1918 when subnet differs', () {
      final ip = CastLocalServer.selectLanIp(const [
        '100.90.0.1',
        '192.168.2.10',
        '10.0.0.5',
      ], '192.168.1.17');
      expect(ip, '192.168.2.10');
    });
  });

  group('CastLocalServer HTTP', () {
    late CastLocalServer server;
    late HttpClient client;
    late Directory tempDir;

    setUp(() async {
      server = CastLocalServer();
      await server.start(targetHost: '127.0.0.1');
      client = HttpClient();
      tempDir = await Directory.systemTemp.createTemp('cast_local_test_');
    });

    tearDown(() async {
      client.close(force: true);
      await server.stop();
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('serves converted subtitle with CORS and PNA headers', () async {
      final url = server.registerSubtitle(
        '1\r\n00:00:01,000 --> 00:00:02,000\r\nCiao\r\n',
      );
      // Rewrite advertised LAN IP to loopback for deterministic local test.
      final localUri = Uri.parse(url).replace(host: '127.0.0.1');

      final req = await client.getUrl(localUri);
      final res = await req.close();
      final body = await utf8.decodeStream(res);

      expect(res.statusCode, HttpStatus.ok);
      expect(res.headers.contentType?.mimeType, 'text/vtt');
      expect(res.headers.value('access-control-allow-origin'), '*');
      expect(res.headers.value('access-control-private-network'), 'true');
      expect(body, contains('WEBVTT'));
      expect(body, contains('00:00:01.000 --> 00:00:02.000'));
    });

    test('responds 204 to OPTIONS preflight', () async {
      final localUri = Uri.parse(
        '${server.baseUrl}/sub_1.vtt',
      ).replace(host: '127.0.0.1');
      final req = await client.openUrl('OPTIONS', localUri);
      final res = await req.close();
      await res.drain<void>();

      expect(res.statusCode, HttpStatus.noContent);
      expect(res.headers.value('access-control-allow-origin'), '*');
      expect(res.headers.value('access-control-private-network'), 'true');
    });

    test('returns 403 for wrong token and 404 for unknown file', () async {
      final wrongToken = Uri.parse(
        'http://127.0.0.1:${server.port}/bad/sub.vtt',
      );
      final req1 = await client.getUrl(wrongToken);
      final res1 = await req1.close();
      await res1.drain<void>();
      expect(res1.statusCode, HttpStatus.forbidden);

      final missing = Uri.parse(
        '${server.baseUrl}/nope.vtt',
      ).replace(host: '127.0.0.1');
      final req2 = await client.getUrl(missing);
      final res2 = await req2.close();
      await res2.drain<void>();
      expect(res2.statusCode, HttpStatus.notFound);
    });

    test('serves local manifest with HLS content type', () async {
      final manifest = File('${tempDir.path}/master.m3u8');
      await manifest.writeAsString('#EXTM3U\n#EXT-X-VERSION:3\n');

      final url = await server.registerLocalManifest(manifest);
      final localUri = Uri.parse(url).replace(host: '127.0.0.1');
      final req = await client.getUrl(localUri);
      final res = await req.close();
      final body = await utf8.decodeStream(res);

      expect(res.statusCode, HttpStatus.ok);
      expect(
        res.headers.contentType?.mimeType,
        'application/vnd.apple.mpegurl',
      );
      expect(body, contains('#EXTM3U'));
    });
  });
}
