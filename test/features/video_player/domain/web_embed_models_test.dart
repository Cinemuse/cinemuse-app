import 'package:cinemuse_app/features/video_player/domain/web_embed_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('buildYouTubeEmbedUrl', () {
    test('builds a privacy-enhanced YouTube embed URL', () {
      final url = buildYouTubeEmbedUrl('dQw4w9WgXcQ');

      expect(url, isNotNull);
      expect(url!.scheme, 'https');
      expect(url.host, 'www.youtube-nocookie.com');
      expect(url.path, '/embed/dQw4w9WgXcQ');
      expect(url.queryParameters, {'autoplay': '1', 'rel': '0'});
    });

    test('returns null for blank video id', () {
      expect(buildYouTubeEmbedUrl(''), isNull);
      expect(buildYouTubeEmbedUrl('   '), isNull);
    });
  });
}
