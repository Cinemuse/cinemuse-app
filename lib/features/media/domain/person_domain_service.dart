import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/media/domain/person.dart';
import 'package:cinemuse_app/features/media/domain/person_filters.dart';

/// A title of a person's filmography, with what they did in it.
class PersonTitle {
  final MediaItem title;
  final int voteCount;

  /// The roles played and the jobs done, as TMDB names them.
  final List<String> characters;
  final List<String> jobs;

  const PersonTitle({
    required this.title,
    this.voteCount = 0,
    this.characters = const [],
    this.jobs = const [],
  });

  /// A title is type + id: a movie and a show can share an id. The same key
  /// as the watch history's.
  String get key => '${title.mediaType.name}-${title.tmdbId}';
}

/// A person's titles by job. A job with no titles isn't in [byJob].
class PersonFilmography {
  final Map<PersonJob, List<PersonTitle>> byJob;
  final PersonJob mainJob;

  const PersonFilmography({required this.byJob, required this.mainJob});

  static const empty = PersonFilmography(
    byJob: {},
    mainJob: PersonJob.everything,
  );

  List<PersonTitle> titlesOf(PersonJob job) => byJob[job] ?? const [];
}

class PersonSeenStats {
  final int watchedCount;
  final int totalReleased;

  const PersonSeenStats({
    required this.watchedCount,
    required this.totalReleased,
  });
}

/// The rules of a person's page: what counts as which job, what they are
/// known for, and how the filmography is filtered and ordered.
class PersonDomainService {
  // Documentary, news, reality, talk show.
  static const _notFictionGenreIds = {99, 10763, 10764, 10767};
  // Award shows by whole words ("The Oscars", "Golden Globe Awards"), so
  // films like "Oscar and Lucinda" stay (REV-202).
  static final _awardShowTitle = RegExp(
    r'\b(awards|oscars|bafta)\b',
    caseSensitive: false,
  );
  // TMDB writes these in English in every language.
  static final _asThemselves = RegExp(
    r'\b(self|himself|herself|themselves)\b',
    caseSensitive: false,
  );
  // "(voice)".
  static final _note = RegExp(r'\(.*?\)');
  static final _notReallyInIt = RegExp(
    r'uncredited|archive',
    caseSensitive: false,
  );

  /// From the 11th place in a film's cast a role is a small part.
  static const _smallPartOrder = 10;

  /// So is one in this many episodes of a series, or fewer.
  static const _smallPartEpisodes = 2;

  /// A rating from fewer votes than this says little: it is ordered last.
  static const _reliableVotes = 50;

  /// Without a date a title is only announced, unless people voted it: then
  /// it is out and TMDB doesn't know when.
  static bool _isUpcoming(MediaItem title, int voteCount, DateTime now) {
    final date = title.releaseDate;
    return date == null ? voteCount == 0 : !date.isBefore(now);
  }

  static PersonJob _roleOf(
    PersonCredit credit, {
    required String name,
    required bool isUpcoming,
  }) {
    final character = credit.character ?? '';
    if (_asThemselves.hasMatch(character) ||
        (name.isNotEmpty && character.replaceAll(_note, '').trim() == name) ||
        credit.genreIds.any(_notFictionGenreIds.contains) ||
        _awardShowTitle.hasMatch(credit.title.titleEn ?? '')) {
      return PersonJob.appearances;
    }
    final order = credit.castOrder;
    final episodes = credit.episodeCount;
    final isSmall =
        _notReallyInIt.hasMatch(character) ||
        (order != null && order >= _smallPartOrder) ||
        // A series to come has few episodes listed, also for its lead.
        (!isUpcoming && episodes != null && episodes <= _smallPartEpisodes);
    if (isSmall) return PersonJob.smallParts;
    return isUpcoming ? PersonJob.upcoming : PersonJob.acting;
  }

  /// Sorts a person's credits by job, each title once per job.
  static PersonFilmography buildFilmography(
    PersonDetails details, {
    DateTime? now,
  }) {
    final today = now ?? DateTime.now();
    bool isUpcoming(PersonCredit c) => _isUpcoming(c.title, c.voteCount, today);

    final credits = <PersonJob, List<PersonCredit>>{};
    void add(PersonJob job, PersonCredit c) =>
        credits.putIfAbsent(job, () => []).add(c);
    for (final c in details.cast) {
      add(_roleOf(c, name: details.name, isUpcoming: isUpcoming(c)), c);
    }
    for (final c in details.crew) {
      add(
        isUpcoming(c)
            ? PersonJob.upcoming
            : PersonJob.ofDepartment(c.department),
        c,
      );
    }

    // Two credits of one title (a role and its old footage): the bigger says
    // what it is.
    const byWeight = [
      PersonJob.upcoming,
      PersonJob.acting,
      PersonJob.smallParts,
      PersonJob.appearances,
    ];
    final taken = <String>{};
    for (final job in byWeight) {
      credits[job]?.removeWhere((c) => taken.contains(_keyOf(c)));
      taken.addAll([...?credits[job]?.map(_keyOf)]);
    }

    // Someone with only small parts: those are their roles.
    if (credits[PersonJob.acting]?.isEmpty ?? true) {
      for (final c in credits.remove(PersonJob.smallParts) ?? const []) {
        add(isUpcoming(c) ? PersonJob.upcoming : PersonJob.acting, c);
      }
    }

    credits[PersonJob.everything] = [
      for (final MapEntry(:key, :value) in credits.entries)
        if (key != PersonJob.appearances && key != PersonJob.upcoming)
          // A small part can be in a film to come.
          ...value.where((c) => !isUpcoming(c)),
    ];

    final byJob = {
      for (final job in PersonJob.values)
        if (credits[job]?.isNotEmpty ?? false) job: _mergeTitles(credits[job]!),
    };
    return PersonFilmography(byJob: byJob, mainJob: _mainJob(details, byJob));
  }

  static String _keyOf(PersonCredit c) =>
      '${c.title.mediaType.name}-${c.title.tmdbId}';

  static List<PersonTitle> _mergeTitles(List<PersonCredit> credits) {
    final byTitle = <String, List<PersonCredit>>{};
    for (final c in credits) {
      byTitle.putIfAbsent(_keyOf(c), () => []).add(c);
    }
    return [
      for (final same in byTitle.values)
        PersonTitle(
          title: same.first.title,
          voteCount: same.first.voteCount,
          characters: {for (final c in same) ?c.character}.toList(),
          jobs: {for (final c in same) ?c.job}.toList(),
        ),
    ];
  }

  /// TMDB's "known for", or else the job with the most titles.
  static PersonJob _mainJob(
    PersonDetails details,
    Map<PersonJob, List<PersonTitle>> byJob,
  ) {
    final known = PersonJob.ofDepartment(details.knownForDepartment);
    if (byJob.containsKey(known)) return known;
    return jobsBySize(byJob).firstOrNull ??
        [
          PersonJob.upcoming,
          PersonJob.appearances,
        ].where(byJob.containsKey).firstOrNull ??
        PersonJob.everything;
  }

  /// The real jobs, the one with the most titles first.
  static List<PersonJob> jobsBySize(Map<PersonJob, List<PersonTitle>> byJob) =>
      byJob.keys.where((job) => !job.isPartial).toList()
        ..sort((a, b) => byJob[b]!.length.compareTo(byJob[a]!.length));

  /// The best-known titles of their main job.
  static List<PersonTitle> knownFor(
    PersonFilmography filmography, {
    int limit = 10,
  }) => ([
    ...filmography.titlesOf(filmography.mainJob),
  ]..sort((a, b) => b.voteCount.compareTo(a.voteCount))).take(limit).toList();

  /// How many of [titles] are out and in the watch history. [watchedKeys] are
  /// titles as in `'movie-603'`, `'tv-1399'`.
  static PersonSeenStats seenStats(
    List<PersonTitle> titles,
    Set<String> watchedKeys, {
    DateTime? now,
  }) {
    final today = now ?? DateTime.now();
    final released = titles.where(
      (t) => !_isUpcoming(t.title, t.voteCount, today),
    );
    return PersonSeenStats(
      watchedCount: released.where((t) => watchedKeys.contains(t.key)).length,
      totalReleased: released.length,
    );
  }

  static List<PersonTitle> applyFilters(
    PersonFilmography filmography,
    PersonFilters filters,
    Set<String> watchedKeys,
  ) {
    final titles = filmography
        .titlesOf(filters.job ?? filmography.mainJob)
        .where(
          (t) =>
              (filters.type == null || t.title.mediaType == filters.type) &&
              switch (filters.seen) {
                PersonSeen.any => true,
                PersonSeen.seen => watchedKeys.contains(t.key),
                PersonSeen.notSeen => !watchedKeys.contains(t.key),
              },
        )
        .toList();
    return titles..sort(switch (filters.order) {
      PersonOrder.newest => (a, b) => _byDate(a, b, isNewestFirst: true),
      PersonOrder.oldest => (a, b) => _byDate(a, b, isNewestFirst: false),
      PersonOrder.popular => (a, b) => b.voteCount.compareTo(a.voteCount),
      PersonOrder.topRated => _byRating,
    });
  }

  /// A title with no date is always last.
  static int _byDate(
    PersonTitle a,
    PersonTitle b, {
    required bool isNewestFirst,
  }) {
    final (dateA, dateB) = (a.title.releaseDate, b.title.releaseDate);
    if (dateA == null && dateB == null) return 0;
    if (dateA == null) return 1;
    if (dateB == null) return -1;
    return isNewestFirst ? dateB.compareTo(dateA) : dateA.compareTo(dateB);
  }

  static int _byRating(PersonTitle a, PersonTitle b) {
    final isReliableA = a.voteCount >= _reliableVotes;
    final isReliableB = b.voteCount >= _reliableVotes;
    if (isReliableA != isReliableB) return isReliableA ? -1 : 1;
    return (b.title.voteAverage ?? 0).compareTo(a.title.voteAverage ?? 0);
  }
}
