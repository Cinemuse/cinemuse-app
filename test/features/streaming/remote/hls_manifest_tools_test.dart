import 'dart:io';

import 'package:cinemuse_app/features/streaming/models/stream_metadata.dart';
import 'package:cinemuse_app/features/streaming/remote/hls_manifest_tools.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HlsManifestTools.trimMasterManifest', () {
    const sampleManifest = '''#EXTM3U
#EXT-X-MEDIA:TYPE=AUDIO,GROUP-ID="aud",LANGUAGE="ita",NAME="Italian",URI="aud_it.m3u8"
#EXT-X-MEDIA:TYPE=AUDIO,GROUP-ID="aud",LANGUAGE="eng",NAME="English",URI="aud_en.m3u8"
#EXT-X-MEDIA:TYPE=SUBTITLES,GROUP-ID="sub",LANGUAGE="ita",NAME="Italian",URI="sub_it.m3u8"
#EXT-X-MEDIA:TYPE=SUBTITLES,GROUP-ID="sub",LANGUAGE="fra",NAME="French",URI="sub_fr.m3u8"
#EXT-X-STREAM-INF:BANDWIDTH=2000000,RESOLUTION=1280x720
720.m3u8''';

    test(
      'keeps preferred subtitles and puts others into onDemandSubtitles',
      () {
        final result = HlsManifestTools.trimMasterManifest(sampleManifest, [
          'it',
        ]);

        expect(result.audioLanguages, containsAll(['ITA', 'ENG']));
        expect(result.content, contains('sub_it.m3u8'));
        expect(result.content, isNot(contains('sub_fr.m3u8')));
        expect(result.onDemandSubtitles, [
          {'name': 'French', 'language': 'fra', 'uri': 'sub_fr.m3u8'},
        ]);
      },
    );

    test(
      'falls back to first subtitle when none match preferred languages',
      () {
        final result = HlsManifestTools.trimMasterManifest(sampleManifest, [
          'de',
        ]);

        expect(result.content, contains('sub_it.m3u8'));
        expect(result.onDemandSubtitles, hasLength(1));
        expect(result.onDemandSubtitles.first['language'], 'fra');
      },
    );
  });

  group('HlsManifestTools.inspectMasterPlaylist', () {
    test('extracts normalized languages and max resolution', () {
      const playlist = '''#EXTM3U
#EXT-X-MEDIA:TYPE=AUDIO,LANGUAGE="jpn"
#EXT-X-MEDIA:TYPE=AUDIO,LANGUAGE="ita"
#EXT-X-STREAM-INF:BANDWIDTH=1000000,RESOLUTION=1280x720
720.m3u8
#EXT-X-STREAM-INF:BANDWIDTH=4000000,RESOLUTION=1920x1080
1080.m3u8''';

      final summary = HlsManifestTools.inspectMasterPlaylist(playlist);

      expect(summary.languages, containsAll(['JPN', 'ITA']));
      expect(summary.maxHeight, 1080);
      expect(summary.resolution, VideoResolution.r1080p);
    });
  });

  group('HlsManifestTools.deleteStaleManifests', () {
    test('removes expired m3u8 files while keeping fresh ones', () async {
      final dir = await Directory.systemTemp.createTemp('hls_tools_test_');
      addTearDown(() async {
        if (dir.existsSync()) await dir.delete(recursive: true);
      });

      final oldFile = File('${dir.path}/old.m3u8')
        ..writeAsStringSync('#EXTM3U');
      oldFile.setLastModifiedSync(
        DateTime.now().subtract(const Duration(hours: 13)),
      );
      final freshFile = File('${dir.path}/fresh.m3u8')
        ..writeAsStringSync('#EXTM3U');

      await HlsManifestTools.deleteStaleManifests(dir);

      expect(oldFile.existsSync(), isFalse);
      expect(freshFile.existsSync(), isTrue);
    });
  });
}
