import 'package:cinemuse_app/features/explore/domain/explore_filters.dart';
import 'package:cinemuse_app/features/explore/domain/explore_type.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the defaults count as "not filtered" and hide titles with fewer '
      'than 100 votes', () {
    expect(const ExploreFilters().isFiltered, isFalse);
    expect(const ExploreFilters().minVotes, 100);
    expect(
      const ExploreFilters().copyWith(order: ExploreOrder.newest).isFiltered,
      isTrue,
    );
  });

  test('the year lists reach next year', () {
    expect(ExploreChoices.lastYear, DateTime.now().year + 1);
  });

  test('"newest" asks for each kind\'s own date field', () {
    expect(
      ExploreOrder.newest.sortByFor(ExploreType.movie),
      'primary_release_date.desc',
    );
    expect(
      ExploreOrder.newest.sortByFor(ExploreType.tv),
      'first_air_date.desc',
    );
    expect(ExploreOrder.popular.sortByFor(ExploreType.tv), 'popularity.desc');
  });

  test('moving the choices to series drops movie-only genres', () {
    const movieFilters = ExploreFilters(genres: [28, 35]);

    expect(movieFilters.forType(ExploreType.tv).genres, [35]);
  });

  test('series offer no talk, reality or news genres and leave them out of '
      'every lookup', () {
    final tvGenres = ExploreChoices.genreIdsFor(ExploreType.tv);

    expect(tvGenres, isNot(contains(10767)));
    expect(tvGenres, isNot(contains(10764)));
    expect(tvGenres, isNot(contains(10763)));
    expect(tvGenres, contains(18));
    expect(const ExploreFilters().leftOutGenresFor(ExploreType.tv), [
      10767,
      10764,
      10763,
    ]);
    expect(const ExploreFilters().leftOutGenresFor(ExploreType.movie), isEmpty);
  });

  test('series on a service start from 2015 unless "when" is set', () {
    const onNetflix = ExploreFilters(services: [8]);

    expect(onNetflix.lookupFromYearFor(ExploreType.tv), 2015);
    expect(onNetflix.lookupFromYearFor(ExploreType.movie), isNull);
    expect(const ExploreFilters().lookupFromYearFor(ExploreType.tv), isNull);
    expect(
      onNetflix.copyWith(fromYear: 1990).lookupFromYearFor(ExploreType.tv),
      1990,
    );
    // "Up to 1999" on a service: 2015 would leave nothing.
    expect(
      onNetflix.copyWith(toYear: 1999).lookupFromYearFor(ExploreType.tv),
      isNull,
    );
  });

  test('picking a genre, country, theme or service twice removes it', () {
    final picked = const ExploreFilters()
        .toggleGenre(28)
        .toggleGenre(35)
        .toggleCountry('KR')
        .toggleTheme(ExploreTheme.revenge)
        .toggleService(8);

    expect(picked.genres, [28, 35]);
    expect(picked.countries, ['KR']);
    expect(picked.themes, [ExploreTheme.revenge]);
    expect(picked.services, [8]);

    final removed = picked
        .toggleGenre(28)
        .toggleCountry('KR')
        .toggleTheme(ExploreTheme.revenge)
        .toggleService(8);

    expect(removed, const ExploreFilters(genres: [35]));
  });

  test(
    'a decade button sets its ten years; "Older" everything before 1960',
    () {
      expect(
        ExploreChoices.forDecade(1990),
        const ExploreFilters(fromYear: 1990, toYear: 1999),
      );
      expect(
        ExploreChoices.forDecade(null),
        const ExploreFilters(toYear: 1959),
      );
    },
  );

  test('null clears the years and the language; left out, they stay', () {
    const set = ExploreFilters(fromYear: 2000, toYear: 2009, language: 'ko');

    expect(set.copyWith(order: ExploreOrder.newest).fromYear, 2000);
    expect(set.copyWith(language: null).language, isNull);
    expect(set.copyWith(fromYear: null, toYear: null).isFiltered, isTrue);
    expect(
      set.copyWith(fromYear: null, toYear: null, language: null).isFiltered,
      isFalse,
    );
  });

  test("More filters counts its changed values; Clear puts them back and "
      "keeps the sentence's words", () {
    expect(const ExploreFilters(genres: [28]).moreFiltersSet, 0);
    // 100+ votes is where it starts: Any counts as a change.
    const set = ExploreFilters(
      genres: [28],
      fromYear: 2000,
      order: ExploreOrder.newest,
      minRating: 7,
      length: ExploreLength.under90,
      minVotes: 0,
      language: 'ko',
    );
    expect(set.moreFiltersSet, 5);

    expect(
      set.withoutMoreFilters(),
      const ExploreFilters(genres: [28], fromYear: 2000),
    );
  });

  group('categories', () {
    test('each opens with its settings in their places', () {
      expect(
        ExploreFilters.forCategory(ExploreCategory.topRated, 2026),
        const ExploreFilters(
          order: ExploreOrder.topRated,
          minVotes: 1000,
          category: ExploreCategory.topRated,
        ),
      );
      expect(
        ExploreFilters.forCategory(ExploreCategory.under90, 2026).length,
        ExploreLength.under90,
      );
      expect(
        ExploreFilters.forCategory(ExploreCategory.newThisYear, 2026).fromYear,
        2026,
      );
      expect(
        ExploreFilters.forCategory(ExploreCategory.classics, 2026).toYear,
        1969,
      );
    });

    test('a change to one of its settings drops it; another change keeps '
        'it', () {
      final topRated = ExploreFilters.forCategory(
        ExploreCategory.topRated,
        2026,
      );

      final onNetflix = topRated.toggleService(8).keepCategoryIfHolds(2026);
      expect(onNetflix.category, ExploreCategory.topRated);

      final newest = onNetflix
          .copyWith(order: ExploreOrder.newest)
          .keepCategoryIfHolds(2026);
      expect(newest.category, isNull);
      expect(newest.minVotes, 1000);
    });
  });

  test('a decade button sets "when", and pressed again clears it; one '
      'decade at a time', () {
    final nineties = const ExploreFilters().toggleDecade(1990);
    expect((nineties.fromYear, nineties.toYear), (1990, 1999));
    expect(nineties.isDecade(1990), isTrue);
    expect(nineties.isDecade(2000), isFalse);

    final older = nineties.toggleDecade(null);
    expect((older.fromYear, older.toYear), (null, 1959));
    expect(older.isDecade(null), isTrue);

    final cleared = older.toggleDecade(null);
    expect((cleared.fromYear, cleared.toYear), (null, null));
    // From 1990 alone is not the 90s button.
    expect(const ExploreFilters(fromYear: 1990).isDecade(1990), isFalse);
  });

  test('From and To never cross: one moves the other along', () {
    const f = ExploreFilters(fromYear: 1990, toYear: 1999);

    final laterFrom = f.withFromYear(2005);
    expect((laterFrom.fromYear, laterFrom.toYear), (2005, 2005));
    final earlierTo = f.withToYear(1980);
    expect((earlierTo.fromYear, earlierTo.toYear), (1980, 1980));
    final inside = f.withFromYear(1995);
    expect((inside.fromYear, inside.toYear), (1995, 1999));
    final anyFrom = f.withFromYear(null);
    expect((anyFrom.fromYear, anyFrom.toYear), (null, 1999));
  });

  test('the year lists go from next year down to 1900', () {
    final years = ExploreChoices.years;
    expect(years.first, DateTime.now().year + 1);
    expect(years.last, 1900);
    expect(years, hasLength(DateTime.now().year + 2 - 1900));
  });
}
