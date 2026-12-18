import 'package:cinemuse_app/features/media/domain/search_result.dart';
import 'package:cinemuse_app/features/search/application/search_ranker.dart';
import 'package:flutter_test/flutter_test.dart';

SearchResult _movie(
  int id,
  String title, {
  String? originalTitle,
  String? releaseDate = '2020-01-01',
  double popularity = 1.0,
  int voteCount = 0,
  String? posterPath = '/poster.jpg',
}) => SearchResult.fromTmdbMap({
  'id': id,
  'media_type': 'movie',
  'title': title,
  'original_title': originalTitle ?? title,
  'release_date': releaseDate,
  'popularity': popularity,
  'vote_count': voteCount,
  'poster_path': posterPath,
});

SearchResult _tv(
  int id,
  String name, {
  String? originalName,
  String? firstAirDate = '2020-01-01',
  double popularity = 1.0,
  int voteCount = 0,
  String? posterPath = '/poster.jpg',
}) => SearchResult.fromTmdbMap({
  'id': id,
  'media_type': 'tv',
  'name': name,
  'original_name': originalName ?? name,
  'first_air_date': firstAirDate,
  'popularity': popularity,
  'vote_count': voteCount,
  'poster_path': posterPath,
});

SearchResult _person(
  int id,
  String name, {
  String? originalName,
  double popularity = 1.0,
  String? profilePath = '/profile.jpg',
  List<int> knownForVotes = const [],
}) => SearchResult.fromTmdbMap({
  'id': id,
  'media_type': 'person',
  'name': name,
  'original_name': originalName ?? name,
  'popularity': popularity,
  'profile_path': profilePath,
  'known_for': [
    for (final votes in knownForVotes) {'vote_count': votes},
  ],
});

void main() {
  group('rankSearchResults', () {
    test('does not mutate the input list', () {
      final input = [
        _movie(1, 'B Movie', popularity: 1, voteCount: 1),
        _movie(2, 'Exact', popularity: 20, voteCount: 5000),
      ];
      final originalOrder = input.map((e) => e.key).toList();

      final ranked = rankSearchResults(input, 'Exact', currentYear: 2026);

      expect(input.map((e) => e.key).toList(), originalOrder);
      expect(ranked.first.key, 'movie:2');
    });

    test(
      'surfaces famous partial match above low-vote exact-word noise and hidden aliases',
      () {
        // Mirrors TMDB raw order for "oppen": obscure matches at #1-#2,
        // Oppenheimer at #18, unrelated alias-matched film at #19.
        final results = [
          _tv(
            1,
            'Oppen und Ehrlich',
            firstAirDate: '1992-01-01',
            popularity: 2.1,
            voteCount: 1,
            posterPath: null,
          ),
          _movie(
            2,
            'Jan Oppen',
            releaseDate: '1987-01-01',
            popularity: 1.1,
            voteCount: 1,
          ),
          for (var i = 3; i <= 17; i++)
            _person(i, 'Extra Oppen', popularity: 0.0, profilePath: null),
          _movie(
            18,
            'Oppenheimer',
            releaseDate: '2023-07-21',
            popularity: 68.3,
            voteCount: 13176,
          ),
          _movie(
            19,
            'Roma città aperta',
            releaseDate: '1945-09-27',
            popularity: 2.8,
            voteCount: 1024,
          ),
        ];

        final ranked = rankSearchResults(results, 'oppen', currentYear: 2026);

        expect(ranked.first.key, 'movie:18');
        expect(
          ranked.indexWhere((r) => r.key == 'movie:2'),
          lessThan(ranked.indexWhere((r) => r.key == 'movie:19')),
        );
      },
    );

    test('dampens old low-vote TV shows so famous movies rank first', () {
      final results = [
        _tv(
          1,
          'WWE Heat',
          firstAirDate: '1998-08-02',
          popularity: 52.2,
          voteCount: 9,
        ),
        _movie(
          2,
          'Heat - La sfida',
          originalTitle: 'Heat',
          releaseDate: '1995-12-15',
          popularity: 22.2,
          voteCount: 9044,
        ),
      ];

      final ranked = rankSearchResults(results, 'Heat', currentYear: 2026);

      expect(ranked.map((r) => r.key), ['movie:2', 'tv:1']);
    });

    test(
      'balances famous people against noise without inflating unknown extras',
      () {
        final results = [
          _person(1, 'Brad Dicap', popularity: 0.0, profilePath: null),
          _person(
            2,
            'Extra Dicaprio',
            popularity: 0.1,
            profilePath: null,
            knownForVotes: [25000, 15000],
          ),
          _person(
            3,
            'Leonardo DiCaprio',
            popularity: 8.4,
            knownForVotes: [40000, 28000],
          ),
          _movie(
            4,
            'Leonardo DiCaprio: Most Wanted!',
            releaseDate: '2021-01-01',
            popularity: 1.6,
            voteCount: 24,
          ),
        ];

        final ranked = rankSearchResults(results, 'dicap', currentYear: 2026);

        expect(ranked.first.key, 'person:3');
        expect(ranked[1].key, 'movie:4');
      },
    );

    test('handles 1-character query without prefix boosting long titles', () {
      final results = [
        _tv(
          1,
          'M*A*S*H',
          firstAirDate: '1972-09-17',
          popularity: 80.6,
          voteCount: 808,
        ),
        _tv(
          2,
          'M jak miłość',
          firstAirDate: '2000-11-04',
          popularity: 72.0,
          voteCount: 13,
        ),
        for (var i = 3; i <= 10; i++)
          _tv(i, 'Other M Show $i', popularity: 1.0, voteCount: 1),
        _movie(
          11,
          'M - Il mostro di Düsseldorf',
          originalTitle: 'M - Eine Stadt sucht einen Mörder',
          releaseDate: '1931-05-11',
          popularity: 5.5,
          voteCount: 2635,
        ),
        _movie(
          12,
          'Dr. House - Medical Division',
          originalTitle: 'House',
          releaseDate: '2004-11-16',
          popularity: 488.3,
          voteCount: 8124,
        ),
      ];

      final ranked = rankSearchResults(results, 'M', currentYear: 2026);

      expect(
        ranked.take(2).map((r) => r.key),
        containsAll(['tv:1', 'movie:11']),
      );
      expect(
        ranked.indexWhere((r) => r.key == 'movie:11'),
        lessThan(ranked.indexWhere((r) => r.key == 'tv:2')),
      );
    });

    test('strips leading articles only when query has no leading article', () {
      final matrixResults = [
        _movie(1, 'Matrix Reloaded', popularity: 16.1, voteCount: 12680),
        _movie(
          2,
          'Matrix',
          originalTitle: 'The Matrix',
          popularity: 49.6,
          voteCount: 29548,
        ),
      ];
      final matrixRanked = rankSearchResults(
        matrixResults,
        'Matrix',
        currentYear: 2026,
      );
      expect(matrixRanked.first.key, 'movie:2');

      final officeResults = [
        _tv(
          1,
          'Office',
          firstAirDate: '2019-01-01',
          popularity: 5.6,
          voteCount: 10,
        ),
        _tv(
          2,
          'The Office (US)',
          originalName: 'The Office',
          firstAirDate: '2005-03-24',
          popularity: 169.4,
          voteCount: 5830,
        ),
      ];
      final officeRanked = rankSearchResults(
        officeResults,
        'The Office',
        currentYear: 2026,
      );
      expect(officeRanked.first.key, 'tv:2');
    });

    test(
      'preserves top-5 hidden alias matches like F1 -> Drive to Survive',
      () {
        final results = [
          _movie(
            1,
            'F1: Il film',
            originalTitle: 'F1',
            popularity: 28.5,
            voteCount: 5187,
          ),
          _tv(2, 'Race Anatomy F1', popularity: 2.5, voteCount: 0),
          _tv(
            3,
            'Formula 1: Drive to Survive',
            popularity: 20.9,
            voteCount: 688,
          ),
        ];

        final ranked = rankSearchResults(results, 'F1', currentYear: 2026);

        expect(ranked.first.key, 'movie:1');
        expect(ranked[1].key, 'tv:3');
      },
    );

    test('keeps hyped upcoming 0-vote releases above dead 0-vote titles', () {
      final results = [
        _movie(
          1,
          'Unknown Hunt for Gollum Fan Film',
          releaseDate: '2015-01-01',
          popularity: 0.3,
          voteCount: 0,
        ),
        _movie(
          2,
          'Il Signore degli Anelli - La caccia a Gollum',
          originalTitle: 'The Lord of the Rings: The Hunt for Gollum',
          releaseDate: '2027-12-17',
          popularity: 27.2,
          voteCount: 0,
        ),
      ];

      final ranked = rankSearchResults(
        results,
        'Hunt for Gollum',
        currentYear: 2026,
      );

      expect(ranked.first.key, 'movie:2');
    });

    test(
      'normalizes accents, punctuation, and matches localized original titles',
      () {
        final results = [
          _movie(
            1,
            'Napoleon (1995)',
            releaseDate: '1995-01-01',
            popularity: 1.9,
            voteCount: 100,
          ),
          _movie(
            2,
            'Napoléon',
            releaseDate: '2023-11-22',
            popularity: 11.0,
            voteCount: 3395,
          ),
        ];

        final ranked = rankSearchResults(
          results,
          'napoleon',
          currentYear: 2026,
        );
        expect(ranked.first.key, 'movie:2');

        final herResults = [
          _tv(1, 'You Me Her', popularity: 11.8, voteCount: 443),
          _movie(
            2,
            'Lei',
            originalTitle: 'Her',
            releaseDate: '2013-12-18',
            popularity: 19.7,
            voteCount: 15988,
          ),
        ];

        final herRanked = rankSearchResults(
          herResults,
          'Her',
          currentYear: 2026,
        );
        expect(herRanked.first.key, 'movie:2');
      },
    );

    test('penalizes entries without poster or profile photo', () {
      final results = [
        _movie(1, 'Target', popularity: 2.0, voteCount: 20, posterPath: null),
        _movie(
          2,
          'Target',
          popularity: 2.0,
          voteCount: 20,
          posterPath: '/real.jpg',
        ),
      ];

      final ranked = rankSearchResults(results, 'Target', currentYear: 2026);
      expect(ranked.map((r) => r.key), ['movie:2', 'movie:1']);
    });
  });
}
