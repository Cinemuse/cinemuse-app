import 'package:cinemuse_app/core/data/remote_source_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RemoteSource & RemoteSources', () {
    test('parses joined server_addresses rows and strips trailing slash', () {
      final source = RemoteSource.tryFromRow({
        'address_key': 'src_m1',
        'kind': 'stream',
        'categories': ['Movie', 'TV'],
        'script': 'async function run() { return []; }',
        'enabled': true,
        'updated_at': '2026-12-12T10:00:00Z',
        'server_addresses': {
          'address': 'https://movies.example///',
          'display_name': 'Movie Site',
        },
      });

      expect(source, isNotNull);
      expect(source!.baseUrl, 'https://movies.example');
      expect(source.displayName, 'Movie Site');
      expect(source.categorySet, {'movie', 'tv'});
      expect(source.isAnimeOnly, isFalse);
    });

    test('parses flat cached JSON and identifies anime-only sources', () {
      final source = RemoteSource.tryFromRow({
        'address_key': 'src_a1',
        'kind': 'stream',
        'categories': ['anime'],
        'script': 'async function run() { return []; }',
        'enabled': true,
        'address': 'https://anime.example',
        'display_name': 'Anime Site',
      });

      expect(source, isNotNull);
      expect(source!.isAnimeOnly, isTrue);
      expect(source.toJson()['address'], 'https://anime.example');
    });

    test('rejects non-https addresses, missing scripts, or empty keys', () {
      expect(
        RemoteSource.tryFromRow({
          'address_key': 'src_1',
          'kind': 'stream',
          'script': 'run()',
          'server_addresses': {'address': 'http://insecure.example'},
        }),
        isNull,
      );
      expect(
        RemoteSource.tryFromRow({
          'address_key': 'src_1',
          'kind': 'stream',
          'script': '   ',
          'server_addresses': {'address': 'https://ok.example'},
        }),
        isNull,
      );
      expect(
        RemoteSource.tryFromRow({
          'address_key': '',
          'kind': 'stream',
          'script': 'run()',
          'server_addresses': {'address': 'https://ok.example'},
        }),
        isNull,
      );
    });

    test('enabledByKind filters disabled rows and other kinds', () {
      final sources = RemoteSources.fromRows([
        {
          'address_key': 'src_1',
          'kind': 'stream',
          'script': 'run()',
          'enabled': true,
          'address': 'https://one.example',
          'display_name': 'One',
        },
        {
          'address_key': 'src_2',
          'kind': 'stream',
          'script': 'run()',
          'enabled': false,
          'address': 'https://two.example',
          'display_name': 'Two',
        },
        {
          'address_key': 'src_3',
          'kind': 'reviews',
          'script': 'run()',
          'enabled': true,
          'address': 'https://three.example',
          'display_name': 'Three',
        },
      ]);

      final streams = sources.enabledByKind(RemoteSource.kindStream);
      expect(streams.map((s) => s.addressKey), ['src_1']);
      expect(sources.byKey('src_3', 'reviews')?.displayName, 'Three');
    });
  });
}
