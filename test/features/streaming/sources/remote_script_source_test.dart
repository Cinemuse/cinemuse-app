import 'package:cinemuse_app/core/data/remote_source_model.dart';
import 'package:cinemuse_app/features/streaming/anime/models/anime_match.dart';
import 'package:cinemuse_app/features/streaming/models/stream_metadata.dart';
import 'package:cinemuse_app/features/streaming/models/stream_search_context.dart';
import 'package:cinemuse_app/features/streaming/remote/js_script_runner.dart';
import 'package:cinemuse_app/features/streaming/sources/remote_script_source.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RemoteScriptSource', () {
    test(
      'passes context and converts script output to StreamCandidate',
      () async {
        const remote = RemoteSource(
          addressKey: 'src_1',
          kind: RemoteSource.kindStream,
          categories: ['movie', 'tv'],
          script: r'''
async function run(ctx) {
  return [{
    title: ctx.title + ' [' + ctx.displayName + ']',
    url: ctx.baseUrl + '/stream/' + ctx.tmdbId + '.m3u8',
    castUrl: 'https://cdn.example/stream/' + ctx.tmdbId + '/master.m3u8',
    headers: { Referer: ctx.baseUrl + '/movie/' + ctx.tmdbId },
    reconnects: false,
    resolution: 720,
    languages: ['ita', 'eng'],
    onDemandSubtitles: [{ name: 'French', language: 'fra', uri: 'fr.vtt' }],
  }];
}
''',
          enabled: true,
          address: 'https://movies.example/',
          displayName: 'Movie Site',
        );

        final source = RemoteScriptSource(remote, JsScriptRunner(dio: Dio()));
        expect(source.name, 'Movie Site');
        expect(source.supportedCategories, {'movie', 'tv'});

        final candidates = await source.search(
          StreamSearchContext(
            tmdbId: '27205',
            type: 'movie',
            title: 'Inception',
            preferredLanguages: const ['it'],
          ),
        );

        expect(candidates, hasLength(1));
        final c = candidates.first;
        expect(c.title, 'Inception [Movie Site]');
        expect(c.url, 'https://movies.example/stream/27205.m3u8');
        expect(c.castUrl, 'https://cdn.example/stream/27205/master.m3u8');
        expect(c.isCastable, isTrue);
        expect(c.headers, {'Referer': 'https://movies.example/movie/27205'});
        expect(c.reconnects, isFalse);
        expect(c.metadata?.video.resolution, VideoResolution.r720p);
        expect(c.metadata?.languages, ['ITA', 'ENG']);
        expect(c.metadata?.custom?['onDemandSubtitles'], [
          {'name': 'French', 'language': 'fra', 'uri': 'fr.vtt'},
        ]);
      },
    );

    test(
      'forwards anime mapping in context and returns empty list on error',
      () async {
        const broken = RemoteSource(
          addressKey: 'src_broken',
          kind: RemoteSource.kindStream,
          categories: ['anime'],
          script: 'async function run() { throw new Error("fail"); }',
          enabled: true,
          address: 'https://anime.example',
          displayName: 'Anime Site',
        );

        final source = RemoteScriptSource(broken, JsScriptRunner(dio: Dio()));
        final results = await source.search(
          StreamSearchContext(
            tmdbId: '1',
            type: 'tv',
            title: 'Sample Anime',
            isAnime: true,
            mapping: const AnimeMatch(
              kitsuId: '11',
              anilistId: 20,
              absoluteEpisode: 5,
            ),
          ),
        );

        expect(results, isEmpty);
      },
    );
  });
}
