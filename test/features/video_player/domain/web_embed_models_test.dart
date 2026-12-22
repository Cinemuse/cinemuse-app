import 'dart:convert';

import 'package:cinemuse_app/features/video_player/domain/web_embed_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('buildWebEmbedUrl', () {
    test('builds a movie embed URL with resume time, lang, and colors', () {
      final url = buildWebEmbedUrl(
        baseUrl: 'https://embed.example/',
        type: 'movie',
        queryId: '550',
        lang: 'IT',
        startAtSeconds: 120,
        primaryColorHex: '#D946EF',
        secondaryColorHex: '0f0518',
      );

      expect(url, isNotNull);
      expect(url!.scheme, 'https');
      expect(url.host, 'embed.example');
      expect(url.path, '/movie/550');
      expect(url.queryParameters, {
        'autoplay': 'true',
        'lang': 'it',
        'startAt': '120',
        'primaryColor': 'd946ef',
        'secondaryColor': '0f0518',
      });
    });

    test('builds a series episode embed URL and omits startAt when zero', () {
      final url = buildWebEmbedUrl(
        baseUrl: 'https://embed.example',
        type: 'tv',
        queryId: '1399',
        season: 2,
        episode: 5,
      );

      expect(url, isNotNull);
      expect(url!.path, '/tv/1399/2/5');
      expect(url.queryParameters, {'autoplay': 'true'});
    });

    test('builds a privacy-enhanced YouTube embed URL without baseUrl', () {
      final url = buildWebEmbedUrl(
        baseUrl: null,
        type: 'youtube',
        queryId: 'dQw4w9WgXcQ',
      );

      expect(url, isNotNull);
      expect(url!.host, 'www.youtube-nocookie.com');
      expect(url.path, '/embed/dQw4w9WgXcQ');
      expect(url.queryParameters, {'autoplay': '1', 'rel': '0'});
    });

    test(
      'returns null when baseUrl is missing, insecure, or params invalid',
      () {
        expect(
          buildWebEmbedUrl(baseUrl: null, type: 'movie', queryId: '550'),
          isNull,
        );
        expect(
          buildWebEmbedUrl(
            baseUrl: 'http://embed.example',
            type: 'movie',
            queryId: '550',
          ),
          isNull,
        );
        expect(
          buildWebEmbedUrl(
            baseUrl: 'https://embed.example',
            type: 'tv',
            queryId: '1399',
            season: 1,
          ),
          isNull,
        );
        expect(
          buildWebEmbedUrl(
            baseUrl: 'https://embed.example',
            type: 'livetv',
            queryId: '1',
          ),
          isNull,
        );
        expect(
          buildWebEmbedUrl(
            baseUrl: 'https://embed.example',
            type: 'movie',
            queryId: '  ',
          ),
          isNull,
        );
      },
    );

    test('ignores invalid hex color values', () {
      final url = buildWebEmbedUrl(
        baseUrl: 'https://embed.example',
        type: 'movie',
        queryId: '550',
        primaryColorHex: 'not-a-color',
        secondaryColorHex: '12345',
      );

      expect(url!.queryParameters.containsKey('primaryColor'), isFalse);
      expect(url.queryParameters.containsKey('secondaryColor'), isFalse);
    });
  });

  group('parseWebEmbedMessage', () {
    test('parses wrapped PLAYER_EVENT payload map', () {
      final event = parseWebEmbedMessage({
        'type': 'PLAYER_EVENT',
        'data': {'event': 'timeupdate', 'currentTime': 42.7, 'duration': 5400},
      });

      expect(
        event,
        const WebEmbedEvent(
          type: WebEmbedEventType.timeupdate,
          currentTime: 42.7,
          duration: 5400,
        ),
      );
    });

    test('parses JSON-encoded flat payload with numeric strings', () {
      final raw = jsonEncode({
        'event': 'pause',
        'currentTime': '95.5',
        'duration': '1800',
      });

      final event = parseWebEmbedMessage(raw);
      expect(
        event,
        const WebEmbedEvent(
          type: WebEmbedEventType.pause,
          currentTime: 95.5,
          duration: 1800,
        ),
      );
    });

    test('sanitizes negative, NaN, and infinite values', () {
      final event = parseWebEmbedMessage({
        'event': 'seeked',
        'currentTime': -5,
        'duration': double.infinity,
      });

      expect(event, const WebEmbedEvent(type: WebEmbedEventType.seeked));
    });

    test('ignores unrelated or malformed messages', () {
      expect(parseWebEmbedMessage(null), isNull);
      expect(parseWebEmbedMessage('hello'), isNull);
      expect(parseWebEmbedMessage('{bad json'), isNull);
      expect(parseWebEmbedMessage({'type': 'OTHER_EVENT', 'data': {}}), isNull);
      expect(parseWebEmbedMessage({'event': 'volumechange'}), isNull);
    });
  });
}
