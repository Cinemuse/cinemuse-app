import 'package:cinemuse_app/core/constants/tmdb_constants.dart';
import 'package:cinemuse_app/features/explore/domain/explore_filters.dart';
import 'package:cinemuse_app/features/explore/domain/explore_type.dart';
import 'package:cinemuse_app/features/navigation/domain/web_route.dart';

/// An Explore list's address: films or series in the path, its choices after
/// the `?`. Only what differs from a plain list is written, and a choice
/// Explore doesn't offer is left out when read.
abstract final class ExploreListAddress {
  static const _plain = ExploreFilters();

  static String pathOf(ExploreType type, ExploreFilters f) {
    final choices = <String, String>{
      'category': ?f.category?.name,
      if (f.genres.isNotEmpty) 'genre': f.genres.join(','),
      if (f.countries.isNotEmpty) 'country': f.countries.join(','),
      if (f.themes.isNotEmpty) 'theme': f.themes.map((t) => t.name).join(','),
      if (f.services.isNotEmpty) 'service': f.services.join(','),
      if (f.fromYear case final year?) 'from': '$year',
      if (f.toYear case final year?) 'to': '$year',
      if (f.order != _plain.order) 'order': f.order.name,
      if (f.minRating != _plain.minRating) 'rating': '${f.minRating}',
      if (f.length != _plain.length) 'length': f.length.name,
      if (f.minVotes != _plain.minVotes) 'votes': '${f.minVotes}',
      'language': ?f.language,
    };
    final path = '/explore/${type == ExploreType.tv ? 'tv' : 'movie'}';
    if (choices.isEmpty) return path;
    // Every value is plain letters, digits and commas: nothing to encode.
    return '$path?${choices.entries.map((e) => '${e.key}=${e.value}').join('&')}';
  }

  /// Null when [typeSegment] is not films or series.
  static ExploreListWebRoute? parse(String typeSegment, Uri? uri) {
    final type = switch (typeSegment.toLowerCase()) {
      'movie' => ExploreType.movie,
      'tv' || 'series' => ExploreType.tv,
      _ => null,
    };
    if (type == null) return null;
    final choices = _choicesOf(uri);

    List<T> picked<T>(String key, T? Function(String) read) => {
      for (final value in (choices[key] ?? '').split(',')) ?read(value),
    }.toList();
    int? number(String key, bool Function(int) isOffered) {
      final value = int.tryParse(choices[key] ?? '');
      return value != null && isOffered(value) ? value : null;
    }

    int? idIn(List<int> offered, String value) {
      final id = int.tryParse(value);
      return offered.contains(id) ? id : null;
    }

    bool isYear(int year) =>
        year >= ExploreChoices.firstYear && year <= ExploreChoices.lastYear;

    final genres = ExploreChoices.genreIdsFor(type);
    final language = choices['language'];
    final filters = ExploreFilters(
      genres: picked('genre', (v) => idIn(genres, v)),
      countries: picked(
        'country',
        (v) => ExploreChoices.countries.contains(v) ? v : null,
      ),
      themes: picked('theme', (v) => ExploreTheme.values.asNameMap()[v]),
      services: picked('service', (v) => idIn(ExploreChoices.services, v)),
      fromYear: number('from', isYear),
      order: ExploreOrder.values.asNameMap()[choices['order']] ?? _plain.order,
      minRating:
          number('rating', ExploreFilters.ratingSteps.contains) ??
          _plain.minRating,
      length:
          ExploreLength.values.asNameMap()[choices['length']] ?? _plain.length,
      minVotes:
          number('votes', ExploreFilters.voteSteps.contains) ?? _plain.minVotes,
      language: TmdbConstants.languageCodes.contains(language)
          ? language
          : null,
      category: ExploreCategory.values.asNameMap()[choices['category']],
    ).withToYear(number('to', isYear));
    return ExploreListWebRoute(
      type: type,
      filters: filters.keepCategoryIfHolds(DateTime.now().year),
    );
  }

  static Map<String, String> _choicesOf(Uri? uri) {
    // Either error is a broken % in the link: a plain list.
    try {
      return uri?.queryParameters ?? const {};
    } on ArgumentError {
      return const {};
    } on FormatException {
      return const {};
    }
  }
}
