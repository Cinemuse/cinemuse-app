import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/media/domain/person.dart';
import 'package:cinemuse_app/features/media/domain/person_domain_service.dart';
import 'package:cinemuse_app/features/media/domain/person_filters.dart';
import 'package:flutter_test/flutter_test.dart';

/// A film credit as TMDB sends it; [more] changes or adds fields.
PersonCredit film(int id, [Map<String, dynamic> more = const {}]) =>
    PersonCredit.fromTmdbMap({
      'id': id,
      'media_type': 'movie',
      'title': 'Film $id',
      'release_date': '2000-01-01',
      ...more,
    });

PersonCredit series(int id, [Map<String, dynamic> more = const {}]) =>
    PersonCredit.fromTmdbMap({
      'id': id,
      'media_type': 'tv',
      'name': 'Series $id',
      'first_air_date': '2000-01-01',
      ...more,
    });

PersonFilmography filmography({
  List<PersonCredit> cast = const [],
  List<PersonCredit> crew = const [],
  String? knownFor = 'Acting',
}) => PersonDomainService.buildFilmography(
  PersonDetails(
    id: 1,
    name: 'Someone',
    knownForDepartment: knownFor,
    cast: cast,
    crew: crew,
  ),
  now: DateTime(2026),
);

List<String> keys(List<PersonTitle> titles) => [for (final t in titles) t.key];

void main() {
  group('the jobs', () {
    test('an 11th place in the cast, two episodes, uncredited roles and old '
        'footage are small parts', () {
      final result = filmography(
        cast: [
          film(1, {'order': 9, 'character': 'Lead'}),
          film(2, {'order': 10, 'character': 'Waiter'}),
          film(3, {'order': 0, 'character': 'Guard (uncredited)'}),
          film(4, {'order': 0, 'character': 'Hero (archive footage)'}),
          series(5, {'episode_count': 3, 'character': 'Neighbour'}),
          series(6, {'episode_count': 2, 'character': 'Guest'}),
          film(7, {'character': 'No place given'}),
        ],
      );

      expect(keys(result.titlesOf(PersonJob.acting)), [
        'movie-1',
        'tv-5',
        'movie-7',
      ]);
      expect(keys(result.titlesOf(PersonJob.smallParts)), [
        'movie-2',
        'movie-3',
        'movie-4',
        'tv-6',
      ]);
    });

    test('someone with only small parts: they are their acting', () {
      final result = filmography(
        cast: [
          film(1, {'order': 20}),
          film(2, {'order': 30}),
        ],
      );

      expect(keys(result.titlesOf(PersonJob.acting)), ['movie-1', 'movie-2']);
      expect(result.byJob, isNot(contains(PersonJob.smallParts)));
      expect(result.mainJob, PersonJob.acting);
    });

    test('talk shows, award shows and "Self" are appearances, and not in '
        'everything', () {
      final result = filmography(
        cast: [
          film(1, {'order': 0, 'character': 'Lead'}),
          film(2, {'order': 0, 'character': 'Self - Host'}),
          series(3, {
            'episode_count': 9,
            'genre_ids': [10767],
          }),
          series(4, {'name': 'The Oscars', 'episode_count': 5}),
          // A surname, not the word.
          film(5, {'order': 1, 'character': 'Mr. Selfridge'}),
        ],
      );

      expect(keys(result.titlesOf(PersonJob.appearances)), [
        'movie-2',
        'tv-3',
        'tv-4',
      ]);
      expect(keys(result.titlesOf(PersonJob.everything)), [
        'movie-1',
        'movie-5',
      ]);
    });

    test('documentaries, even with a role or no role written, and playing '
        'oneself are appearances; a documentary directed stays directed', () {
      final result = filmography(
        cast: [
          film(1, {'order': 0, 'character': 'Lead'}),
          film(2, {
            'order': 0,
            'character': '',
            'genre_ids': [99],
          }),
          film(3, {
            'order': 0,
            'character': 'Narrator (voice)',
            'genre_ids': [99, 36],
          }),
          film(4, {'order': 1, 'character': 'Someone (voice)'}),
          film(5, {'order': 0, 'character': ''}),
        ],
        crew: [
          film(6, {
            'department': 'Directing',
            'genre_ids': [99],
          }),
        ],
      );

      expect(keys(result.titlesOf(PersonJob.acting)), ['movie-1', 'movie-5']);
      expect(keys(result.titlesOf(PersonJob.appearances)), [
        'movie-2',
        'movie-3',
        'movie-4',
      ]);
      expect(keys(result.titlesOf(PersonJob.directing)), ['movie-6']);
    });

    test('award shows are found by whole words: real films stay roles', () {
      final result = filmography(
        cast: [
          film(1, {'title': 'Oscar'}),
          film(2, {'title': 'Oscar and Lucinda'}),
          film(3, {'title': 'The Award Winner'}),
          film(4, {'title': 'Golden Globe Awards'}),
          film(5, {'title': 'EE BAFTA Film Awards'}),
        ],
      );

      expect(keys(result.titlesOf(PersonJob.acting)), [
        'movie-1',
        'movie-2',
        'movie-3',
      ]);
    });

    test('two roles in one title: once, as the bigger one', () {
      final result = filmography(
        cast: [
          film(1, {'order': 0, 'character': 'Hero (archive footage)'}),
          film(1, {'order': 0, 'character': 'Hero'}),
        ],
      );

      expect(keys(result.titlesOf(PersonJob.acting)), ['movie-1']);
      expect(result.byJob, isNot(contains(PersonJob.smallParts)));
    });

    test('a title directed and written is once per job, once in everything, '
        'with both jobs', () {
      final result = filmography(
        knownFor: 'Directing',
        crew: [
          film(1, {'department': 'Directing', 'job': 'Director'}),
          film(1, {'department': 'Writing', 'job': 'Writer'}),
        ],
      );

      expect(result.titlesOf(PersonJob.directing).single.jobs, ['Director']);
      expect(result.titlesOf(PersonJob.writing).single.jobs, ['Writer']);
      expect(result.titlesOf(PersonJob.everything).single.jobs, [
        'Director',
        'Writer',
      ]);
    });

    test('a movie and a series with the same id are two titles', () {
      final result = filmography(cast: [film(1399), series(1399)]);

      expect(keys(result.titlesOf(PersonJob.acting)), [
        'movie-1399',
        'tv-1399',
      ]);
    });

    test('the main job is what TMDB says, else the one with most titles', () {
      final crew = [
        film(1, {'department': 'Writing', 'job': 'Writer'}),
        film(2, {'department': 'Writing', 'job': 'Writer'}),
        film(3, {'department': 'Directing', 'job': 'Director'}),
      ];

      expect(
        filmography(crew: crew, knownFor: 'Directing').mainJob,
        PersonJob.directing,
      );
      expect(
        filmography(crew: crew, knownFor: 'Acting').mainJob,
        PersonJob.writing,
      );
      expect(
        filmography(crew: crew, knownFor: null).mainJob,
        PersonJob.writing,
      );
    });

    test('someone only on talk shows shows those; no credits, nothing', () {
      final guest = filmography(
        cast: [
          film(1, {'character': 'Self'}),
        ],
      );
      expect(guest.mainJob, PersonJob.appearances);
      expect(guest.titlesOf(guest.mainJob), hasLength(1));

      final nobody = filmography();
      expect(nobody.byJob, isEmpty);
      expect(nobody.titlesOf(nobody.mainJob), isEmpty);
    });
  });

  test('known for: the main job\'s most voted, not the talk shows', () {
    final result = filmography(
      cast: [
        film(1, {'order': 0, 'vote_count': 500}),
        film(2, {'order': 0, 'vote_count': 5000}),
        film(3, {'order': 0, 'vote_count': 1200}),
        film(4, {'character': 'Self', 'vote_count': 90000}),
      ],
    );

    expect(keys(PersonDomainService.knownFor(result, limit: 2)), [
      'movie-2',
      'movie-3',
    ]);
  });

  group('not out yet', () {
    final result = filmography(
      cast: [
        film(1, {'order': 0}),
        film(2, {'order': 0, 'release_date': '2030-01-01'}),
        film(3, {'order': 0, 'release_date': ''}),
        // Voted: out, on a date TMDB doesn't know.
        film(4, {'order': 0, 'release_date': '', 'vote_count': 2}),
        // The lead of a series to come has one episode listed.
        series(5, {'first_air_date': '2030-01-01', 'episode_count': 1}),
        film(6, {'order': 30, 'release_date': '2030-01-01'}),
        film(7, {
          'release_date': '',
          'genre_ids': [99],
        }),
      ],
      crew: [
        film(3, {
          'release_date': '',
          'department': 'Production',
          'job': 'Producer',
        }),
        film(8, {
          'release_date': '',
          'department': 'Directing',
          'job': 'Director',
        }),
      ],
    );

    test('with a date or only announced, in any job, they are together and '
        'nowhere else', () {
      expect(keys(result.titlesOf(PersonJob.upcoming)), [
        'movie-2',
        'movie-3',
        'tv-5',
        'movie-8',
      ]);
      expect(result.titlesOf(PersonJob.upcoming)[1].jobs, ['Producer']);
      expect(keys(result.titlesOf(PersonJob.acting)), ['movie-1', 'movie-4']);
      expect(keys(result.titlesOf(PersonJob.everything)), [
        'movie-1',
        'movie-4',
      ]);
      expect(result.byJob, isNot(contains(PersonJob.directing)));
      expect(result.byJob, isNot(contains(PersonJob.production)));
    });

    test('small parts and documentaries to come stay with their own', () {
      expect(keys(result.titlesOf(PersonJob.smallParts)), ['movie-6']);
      expect(keys(result.titlesOf(PersonJob.appearances)), ['movie-7']);
    });

    test('someone with nothing out yet starts on them', () {
      final newcomer = filmography(
        cast: [
          film(1, {'order': 0, 'release_date': ''}),
        ],
      );
      expect(newcomer.mainJob, PersonJob.upcoming);
    });

    test('none counts in the seen bar; every acting title does', () {
      PersonSeenStats stats(PersonJob job) => PersonDomainService.seenStats(
        result.titlesOf(job),
        // A series with a seen film's number, and a seen film not out yet.
        {'movie-1', 'tv-4', 'movie-2'},
        now: DateTime(2026),
      );
      expect(stats(PersonJob.acting).totalReleased, 2);
      expect(stats(PersonJob.acting).watchedCount, 1);
      expect(stats(PersonJob.upcoming).totalReleased, 0);
      expect(stats(PersonJob.smallParts).totalReleased, 0);
    });
  });

  group('the filters', () {
    final result = filmography(
      cast: [
        film(1, {
          'release_date': '2010-01-01',
          'vote_count': 900,
          'vote_average': 6.0,
        }),
        film(2, {'release_date': '', 'vote_count': 1}),
        series(3, {
          'first_air_date': '2020-01-01',
          'episode_count': 10,
          'vote_count': 100,
          'vote_average': 8.0,
        }),
        film(4, {
          'release_date': '1990-01-01',
          'vote_count': 2,
          'vote_average': 10.0,
        }),
      ],
      crew: [
        film(5, {'department': 'Directing', 'job': 'Director'}),
      ],
    );
    List<String> shown(
      PersonFilters filters, [
      Set<String> watched = const {},
    ]) => keys(PersonDomainService.applyFilters(result, filters, watched));

    test('start on the main job, newest first, no date last', () {
      expect(shown(const PersonFilters()), [
        'tv-3',
        'movie-1',
        'movie-4',
        'movie-2',
      ]);
    });

    test('the other orders; few votes are last in the highest rated', () {
      expect(shown(const PersonFilters(order: PersonOrder.oldest)), [
        'movie-4',
        'movie-1',
        'tv-3',
        'movie-2',
      ]);
      expect(shown(const PersonFilters(order: PersonOrder.popular)).take(2), [
        'movie-1',
        'tv-3',
      ]);
      expect(shown(const PersonFilters(order: PersonOrder.topRated)).take(3), [
        'tv-3',
        'movie-1',
        'movie-4',
      ]);
    });

    test('job, type and seen', () {
      expect(shown(const PersonFilters(job: PersonJob.directing)), ['movie-5']);
      expect(shown(const PersonFilters(type: MediaKind.tv)), ['tv-3']);
      const watched = {'movie-1', 'movie-3'};
      expect(shown(const PersonFilters(seen: PersonSeen.seen), watched), [
        'movie-1',
      ]);
      expect(
        shown(const PersonFilters(seen: PersonSeen.notSeen), watched),
        isNot(contains('movie-1')),
      );
    });

    test('the badge counts what is changed', () {
      expect(const PersonFilters().changedCount, 0);
      expect(
        const PersonFilters(
          job: PersonJob.writing,
          type: MediaKind.tv,
          seen: PersonSeen.seen,
          order: PersonOrder.oldest,
        ).changedCount,
        4,
      );
    });
  });

  group('the person from TMDB', () {
    final english = {
      'translations': {
        'translations': [
          {
            'iso_639_1': 'en',
            'data': {'name': 'Bong Joon Ho', 'biography': 'A director.'},
          },
        ],
      },
    };

    test('no biography, and a name in other letters: the English ones', () {
      final person = PersonDetails.fromTmdbMap({
        'id': 1,
        'name': '봉준호',
        'biography': '',
        ...english,
      });
      expect(person.name, 'Bong Joon Ho');
      expect(person.biography, 'A director.');
    });

    test('what the app\'s language has stays', () {
      final person = PersonDetails.fromTmdbMap({
        'id': 1,
        'name': 'Renée Élise',
        'biography': 'Una regista.',
        ...english,
      });
      expect(person.name, 'Renée Élise');
      expect(person.biography, 'Una regista.');
    });

    test('a name in other letters stays when there is no English one', () {
      expect(PersonDetails.fromTmdbMap({'id': 1, 'name': '봉준호'}).name, '봉준호');
    });

    test('the age: before and on the birthday, and at death', () {
      const alive = PersonDetails(id: 1, name: 'A', birthday: '1974-03-12');
      expect(alive.ageOn(DateTime(2026, 3, 11)), 51);
      expect(alive.ageOn(DateTime(2026, 3, 12)), 52);

      const dead = PersonDetails(
        id: 1,
        name: 'A',
        birthday: '1930-05-31',
        deathday: '2000-05-30',
      );
      expect(dead.ageOn(DateTime(2026)), 69);

      const onlyYear = PersonDetails(id: 1, name: 'A', birthday: '1974');
      expect(onlyYear.ageOn(DateTime(2026)), isNull);
    });
  });
}
