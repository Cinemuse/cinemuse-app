import 'package:cinemuse_app/features/video_player/application/language_mapper.dart';
import 'package:cinemuse_app/features/video_player/domain/web_hls_models.dart';
import 'package:cinemuse_app/l10n/app_localizations_en.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('pickInitialWebAudioTrack', () {
    const tracks = [
      WebMediaTrack(index: 0, id: '0', language: 'en', title: 'English'),
      WebMediaTrack(index: 1, id: '1', language: 'it', title: 'Italian'),
      WebMediaTrack(index: 2, id: '2', language: 'fr', title: 'French'),
    ];

    test('matches preferred language using ISO aliases', () {
      expect(pickInitialWebAudioTrack(tracks, 'ita'), 1);
      expect(pickInitialWebAudioTrack(tracks, 'fr'), 2);
      expect(pickInitialWebAudioTrack(tracks, 'es'), isNull);
    });
  });

  group('pickInitialWebSubtitleTrack', () {
    const tracks = [
      WebMediaTrack(
        index: 0,
        id: '0',
        language: 'en',
        title: 'English CC',
        kind: SubtitleKind.cc,
      ),
      WebMediaTrack(
        index: 1,
        id: '1',
        language: 'en',
        title: 'English',
        kind: SubtitleKind.full,
      ),
      WebMediaTrack(
        index: 2,
        id: '2',
        language: 'it',
        title: 'Italian (Forced)',
        kind: SubtitleKind.forced,
      ),
      WebMediaTrack(
        index: 3,
        id: '3',
        language: 'de',
        title: 'Deutsch SDH',
        kind: SubtitleKind.cc,
      ),
    ];

    test('prefers full over CC when subtitles are enabled', () {
      expect(
        pickInitialWebSubtitleTrack(
          subtitleTracks: tracks,
          showSubtitles: true,
          preferredSubLang: 'en',
          activeAudioLang: 'it',
        ),
        1,
      );
      expect(
        pickInitialWebSubtitleTrack(
          subtitleTracks: tracks,
          showSubtitles: true,
          preferredSubLang: 'de',
          activeAudioLang: 'en',
        ),
        3,
      );
      expect(
        pickInitialWebSubtitleTrack(
          subtitleTracks: tracks,
          showSubtitles: true,
          preferredSubLang: 'it',
          activeAudioLang: 'it',
        ),
        -1,
      );
    });

    test('picks forced subtitle matching audio language when subs are off', () {
      expect(
        pickInitialWebSubtitleTrack(
          subtitleTracks: tracks,
          showSubtitles: false,
          preferredSubLang: 'en',
          activeAudioLang: 'it',
        ),
        2,
      );
      expect(
        pickInitialWebSubtitleTrack(
          subtitleTracks: tracks,
          showSubtitles: false,
          preferredSubLang: 'en',
          activeAudioLang: 'en',
        ),
        -1,
      );
    });
  });

  group('LanguageMapper integration', () {
    test('detects forced and CC kinds and formats/sorts WebMediaTrack', () {
      final l10n = AppLocalizationsEn();
      expect(
        LanguageMapper.detectSubtitleKind(title: 'English', forced: true),
        SubtitleKind.forced,
      );
      expect(
        LanguageMapper.detectSubtitleKind(title: 'Italiano (Forzati)'),
        SubtitleKind.forced,
      );
      expect(
        LanguageMapper.detectSubtitleKind(title: 'English SDH'),
        SubtitleKind.cc,
      );

      final unsorted = [
        const WebMediaTrack(index: 0, id: '0', language: 'de', title: 'German'),
        const WebMediaTrack(
          index: 1,
          id: '1',
          language: 'it',
          title: 'Italian',
        ),
        const WebMediaTrack(
          index: 2,
          id: '2',
          language: 'en',
          title: 'English SDH',
          kind: SubtitleKind.cc,
        ),
      ];
      final sorted = LanguageMapper.sortedByLanguage<WebMediaTrack>(
        unsorted,
        (t) => t.kind,
      );
      expect(sorted.map((t) => t.language).toList(), ['en', 'it', 'de']);
      expect(
        LanguageMapper.trackLabel(sorted.first, l10n, kind: sorted.first.kind),
        'English · CC',
      );
    });
  });
}
