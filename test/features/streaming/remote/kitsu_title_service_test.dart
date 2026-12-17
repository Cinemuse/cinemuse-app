import 'package:cinemuse_app/core/data/server_addresses_model.dart';
import 'package:cinemuse_app/features/streaming/remote/kitsu_title_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockDio extends Mock implements Dio {}

void main() {
  late _MockDio dio;
  late KitsuTitleService service;

  setUp(() {
    dio = _MockDio();
    service = KitsuTitleService(
      dio,
      () async => const ServerAddresses({
        'kitsu_api': 'https://kitsu.example/api/edge',
      }),
    );
  });

  group('KitsuTitleService', () {
    test('fetches deduplicated titles with romaji first', () async {
      when(
        () => dio.get(
          'https://kitsu.example/api/edge/anime/42765',
          queryParameters: {'fields[anime]': 'canonicalTitle,titles'},
        ),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: ''),
          statusCode: 200,
          data: {
            'data': {
              'attributes': {
                'canonicalTitle': 'Jujutsu Kaisen',
                'titles': {'en_jp': 'Jujutsu Kaisen', 'en': 'Sorcery Fight'},
              },
            },
          },
        ),
      );

      final titles = await service.fetchTitles('42765');
      expect(titles, ['Jujutsu Kaisen', 'Sorcery Fight']);
    });

    test('withoutSeasonWords strips season suffixes step by step', () {
      final shorter = KitsuTitleService.withoutSeasonWords([
        'Slime 2nd Season Part 2',
        'Edgerunners II',
        '100',
      ]);

      expect(shorter, ['Slime 2nd Season', 'Slime', 'Edgerunners']);
    });
  });
}
