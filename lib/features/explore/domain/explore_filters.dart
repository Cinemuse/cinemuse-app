import 'package:flutter/foundation.dart' show listEquals;

import 'package:cinemuse_app/core/constants/tmdb_constants.dart';
import 'explore_type.dart';

/// The fixed lists Explore offers: the same for everyone, not looked up.
class ExploreChoices {
  /// The ten biggest services in Italy, as TMDB numbers them: Netflix,
  /// Prime Video, Disney+, Apple TV, NOW, Paramount+, Rai Play, Mediaset
  /// Infinity, MUBI, Crunchyroll.
  static const services = [8, 119, 337, 350, 39, 531, 222, 359, 11, 283];

  /// Production countries (ISO 3166-1, as TMDB's `with_origin_country`).
  static const countries = ['IT', 'US', 'GB', 'FR', 'ES', 'KR', 'JP', 'IN'];

  /// The first year of each decade button; "Older" is everything before.
  static const decades = [1960, 1970, 1980, 1990, 2000, 2010, 2020];
  static const olderUpTo = 1959;

  /// The choices a decade button starts the list with; null is "Older".
  static ExploreFilters forDecade(int? decade) => decade == null
      ? const ExploreFilters(toYear: olderUpTo)
      : ExploreFilters(fromYear: decade, toYear: decade + 9);

  /// The year lists' limits: up to next year, so announced titles can be
  /// found too.
  static const firstYear = 1900;
  static int get lastYear => DateTime.now().year + 1;

  /// The From and To lists' years, newest first.
  static List<int> get years => [for (var y = lastYear; y >= firstYear; y--) y];

  /// The original languages More filters lists first; the rest follow,
  /// A to Z.
  static const commonLanguages = ['en', 'it', 'ja', 'ko', 'fr', 'es'];

  /// TV genres series always leave out: talk, reality and news shows.
  static const seriesLeftOutGenres = [10767, 10764, 10763];

  /// Series on a service start from this year unless "when" is set: TMDB
  /// lists every old rerun a service carries.
  static const seriesOnServiceFrom = 2015;

  /// The genres offered for [type]; series don't offer the ones they leave
  /// out.
  static List<int> genreIdsFor(ExploreType type) => type == ExploreType.tv
      ? [
          for (final id in TmdbConstants.tvGenreIds)
            if (!seriesLeftOutGenres.contains(id)) id,
        ]
      : TmdbConstants.movieGenreIds;
}

/// The themes, each a TMDB keyword (mood tags such as "feel good" are
/// nearly empty on TMDB, themes are not).
enum ExploreTheme {
  superheroes(9715),
  heists(10051),
  timeTravel(4379),
  trueStories(9672),
  dystopias(4565),
  comingOfAge(10683),
  roadTrips(7312),
  serialKillers(10714),
  space(9882),
  zombies(12377),
  revenge(9748),
  darkComedies(10123);

  const ExploreTheme(this.keywordId);
  final int keywordId;
}

/// The list's order (More filters).
enum ExploreOrder {
  popular,
  topRated,
  newest;

  /// TMDB's `sort_by`: series name the date field differently.
  String sortByFor(ExploreType type) => switch (this) {
    popular => 'popularity.desc',
    topRated => 'vote_average.desc',
    newest =>
      type == ExploreType.tv
          ? 'first_air_date.desc'
          : 'primary_release_date.desc',
  };
}

/// The length steps (More filters), in minutes; null is no limit.
enum ExploreLength {
  any(null, null),
  // From 1: TMDB gives 0 to the titles whose length it doesn't know.
  under90(1, 89),
  from90To120(90, 120),
  over120(121, null);

  const ExploreLength(this.minMinutes, this.maxMinutes);
  final int? minMinutes;
  final int? maxMinutes;
}

/// The categories on the opening screen: each sets some of the choices.
enum ExploreCategory {
  topRated,
  under90,
  longEpics,
  newThisYear,
  classics;

  /// [filters] with this category's settings; the rest is left as it is.
  ExploreFilters applyTo(ExploreFilters filters, int thisYear) =>
      switch (this) {
        topRated => filters.copyWith(
          order: ExploreOrder.topRated,
          minVotes: 1000,
        ),
        under90 => filters.copyWith(length: ExploreLength.under90),
        longEpics => filters.copyWith(
          length: ExploreLength.over120,
          minVotes: 1000,
        ),
        newThisYear => filters.copyWith(fromYear: thisYear),
        classics => filters.copyWith(toYear: 1969, minVotes: 1000),
      };
}

/// Explore's choices: the sentence's five words (what or genre, country,
/// theme, service, when), More filters' values and the category the list
/// was opened from. Films or series is the tab ([ExploreType]).
class ExploreFilters {
  /// "Rating at least" steps; 0 is any.
  static const ratingSteps = [0, 5, 6, 7, 8, 9];

  /// "Number of votes" steps; 0 is any.
  static const voteSteps = [0, 100, 1000, 10000];

  // Hides titles with almost no votes (mostly empty TMDB entries).
  static const defaultMinVotes = 100;

  /// Two of a kind mean either.
  final List<int> genres;
  final List<String> countries;
  final List<ExploreTheme> themes;
  final List<int> services;

  /// "When": null is no limit on that side.
  final int? fromYear;
  final int? toYear;

  final ExploreOrder order;
  final int minRating;
  final ExploreLength length;
  final int minVotes;

  /// The original language (ISO 639-1); null is any.
  final String? language;

  /// The category the list was opened from, while its settings hold.
  final ExploreCategory? category;

  const ExploreFilters({
    this.genres = const [],
    this.countries = const [],
    this.themes = const [],
    this.services = const [],
    this.fromYear,
    this.toYear,
    this.order = ExploreOrder.popular,
    this.minRating = 0,
    this.length = ExploreLength.any,
    this.minVotes = defaultMinVotes,
    this.language,
    this.category,
  });

  /// A list opened from [category], its settings in their places.
  factory ExploreFilters.forCategory(ExploreCategory category, int thisYear) =>
      category.applyTo(ExploreFilters(category: category), thisYear);

  static const _keep = Object();

  /// The nullable fields take null to clear them; left out, they are kept.
  ExploreFilters copyWith({
    List<int>? genres,
    List<String>? countries,
    List<ExploreTheme>? themes,
    List<int>? services,
    Object? fromYear = _keep,
    Object? toYear = _keep,
    ExploreOrder? order,
    int? minRating,
    ExploreLength? length,
    int? minVotes,
    Object? language = _keep,
    Object? category = _keep,
  }) {
    return ExploreFilters(
      genres: genres ?? this.genres,
      countries: countries ?? this.countries,
      themes: themes ?? this.themes,
      services: services ?? this.services,
      fromYear: fromYear == _keep ? this.fromYear : fromYear as int?,
      toYear: toYear == _keep ? this.toYear : toYear as int?,
      order: order ?? this.order,
      minRating: minRating ?? this.minRating,
      length: length ?? this.length,
      minVotes: minVotes ?? this.minVotes,
      language: language == _keep ? this.language : language as String?,
      category: category == _keep
          ? this.category
          : category as ExploreCategory?,
    );
  }

  /// The same choices for [type]: drops the genres it doesn't have.
  ExploreFilters forType(ExploreType type) {
    final offered = ExploreChoices.genreIdsFor(type);
    return copyWith(genres: genres.where(offered.contains).toList());
  }

  /// Each adds the value, or removes it if already picked.
  ExploreFilters toggleGenre(int genreId) =>
      copyWith(genres: _toggled(genres, genreId));
  ExploreFilters toggleCountry(String code) =>
      copyWith(countries: _toggled(countries, code));
  ExploreFilters toggleTheme(ExploreTheme theme) =>
      copyWith(themes: _toggled(themes, theme));
  ExploreFilters toggleService(int providerId) =>
      copyWith(services: _toggled(services, providerId));

  /// Whether "when" is exactly [decade]'s button (null is "Before 1960").
  bool isDecade(int? decade) {
    final d = ExploreChoices.forDecade(decade);
    return fromYear == d.fromYear && toYear == d.toYear;
  }

  /// One decade at a time: its button sets "when", pressed again clears it.
  ExploreFilters toggleDecade(int? decade) {
    if (isDecade(decade)) return copyWith(fromYear: null, toYear: null);
    final d = ExploreChoices.forDecade(decade);
    return copyWith(fromYear: d.fromYear, toYear: d.toYear);
  }

  /// "From" past "To" moves "To" along, so the years never cross.
  ExploreFilters withFromYear(int? year) {
    final to = toYear;
    final crosses = year != null && to != null && year > to;
    return copyWith(fromYear: year, toYear: crosses ? year : to);
  }

  /// "To" before "From" moves "From" along.
  ExploreFilters withToYear(int? year) {
    final from = fromYear;
    final crosses = year != null && from != null && year < from;
    return copyWith(toYear: year, fromYear: crosses ? year : from);
  }

  static List<T> _toggled<T>(List<T> list, T value) => list.contains(value)
      ? list.where((v) => v != value).toList()
      : [...list, value];

  /// Drops the category once one of its own settings has changed; a change
  /// to anything else keeps it.
  ExploreFilters keepCategoryIfHolds(int thisYear) {
    final c = category;
    if (c == null || c.applyTo(this, thisYear) == this) return this;
    return copyWith(category: null);
  }

  /// The genres TMDB is asked to leave out.
  List<int> leftOutGenresFor(ExploreType type) =>
      type == ExploreType.tv ? ExploreChoices.seriesLeftOutGenres : const [];

  /// The first year TMDB is asked for: series on a service start from
  /// [ExploreChoices.seriesOnServiceFrom] unless "when" is set.
  int? lookupFromYearFor(ExploreType type) {
    final onService =
        type == ExploreType.tv && services.isNotEmpty && toYear == null;
    return fromYear ?? (onService ? ExploreChoices.seriesOnServiceFrom : null);
  }

  /// How many of More filters' values differ from the defaults (the number
  /// on its button).
  int get moreFiltersSet {
    const d = ExploreFilters();
    return [
      order != d.order,
      minRating != d.minRating,
      length != d.length,
      minVotes != d.minVotes,
      language != d.language,
    ].where((changed) => changed).length;
  }

  /// More filters' values back to the defaults; the sentence's words stay.
  ExploreFilters withoutMoreFilters() {
    const d = ExploreFilters();
    return copyWith(
      order: d.order,
      minRating: d.minRating,
      length: d.length,
      minVotes: d.minVotes,
      language: null,
    );
  }

  /// True when anything differs from the defaults ("Clear all" is shown).
  bool get isFiltered => this != const ExploreFilters();

  @override
  bool operator ==(Object other) =>
      other is ExploreFilters &&
      listEquals(other.genres, genres) &&
      listEquals(other.countries, countries) &&
      listEquals(other.themes, themes) &&
      listEquals(other.services, services) &&
      other.fromYear == fromYear &&
      other.toYear == toYear &&
      other.order == order &&
      other.minRating == minRating &&
      other.length == length &&
      other.minVotes == minVotes &&
      other.language == language &&
      other.category == category;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(genres),
    Object.hashAll(countries),
    Object.hashAll(themes),
    Object.hashAll(services),
    fromYear,
    toYear,
    order,
    minRating,
    length,
    minVotes,
    language,
    category,
  );
}
