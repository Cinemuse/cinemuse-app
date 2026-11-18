import 'package:cinemuse_app/features/explore/domain/explore_filters.dart';
import 'package:cinemuse_app/features/explore/domain/explore_type.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';

/// The five kinds of word in Explore's heading sentence.
enum ExploreWord { what, country, theme, service, when }

/// One pressable piece of the sentence; pieces are joined by spaces.
typedef ExploreSentencePiece = ({ExploreWord word, String text});

/// Writes Explore's heading sentence from the choices, in the app's
/// language: "Korean thrillers about revenge on Netflix from the 2000s".
/// Only chosen words appear, always in the same order; two of a kind are
/// joined with "or", three or more become a number.
class ExploreSentence {
  /// [serviceNames] are TMDB's names for the services; a service missing
  /// from it is counted instead of named.
  static List<ExploreSentencePiece> build({
    required ExploreFilters filters,
    required ExploreType type,
    required AppLocalizations l10n,
    required Map<int, String> serviceNames,
  }) {
    final isTv = type == ExploreType.tv;
    final genres = filters.genres;
    final countries = filters.countries;
    String or(Iterable<String> texts) => texts.join(' ${l10n.exploreOr} ');

    String genreName(int? id) {
      final key = id == null ? 'none' : 'g$id';
      return isTv
          ? l10n.exploreSeriesGenres(key)
          : l10n.exploreMovieGenres(key);
    }

    final namesGenres = genres.length <= 2;
    final what = namesGenres && genres.isNotEmpty
        ? or(genres.map(genreName))
        : genreName(null);

    // The country word agrees with what is listed.
    final typeKey = isTv ? 'tv' : 'movie';
    final genders = {
      for (final key
          in namesGenres && genres.isNotEmpty
              ? genres.map((id) => '$typeKey$id')
              : [typeKey])
        l10n.exploreWhatGender(key),
    };
    // A mixed group takes the masculine (Italian: "commedie o drammi
    // coreani").
    final gender = genders.length == 1 ? genders.first : 'masculine';

    final namesCountries = countries.isNotEmpty && countries.length <= 2;
    final pieces = <ExploreSentencePiece>[(word: ExploreWord.what, text: what)];
    if (namesCountries) {
      final country = (
        word: ExploreWord.country,
        text: or(countries.map((c) => l10n.exploreCountries(c, gender))),
      );
      final order = l10n.exploreCountryWhatOrder('\u0000', '\u0001');
      final countryFirst = order.indexOf('\u0000') < order.indexOf('\u0001');
      countryFirst ? pieces.insert(0, country) : pieces.add(country);
    }
    if (!namesGenres) {
      pieces.add((
        word: ExploreWord.what,
        text: l10n.exploreInGenres(genres.length),
      ));
    }
    if (countries.length > 2) {
      pieces.add((
        word: ExploreWord.country,
        text: l10n.exploreFromCountries(countries.length),
      ));
    }

    final themes = filters.themes;
    if (themes.isNotEmpty) {
      pieces.add((
        word: ExploreWord.theme,
        text: themes.length <= 2
            ? or(themes.map((t) => l10n.exploreThemes(t.name, gender)))
            : l10n.exploreAboutThemes(themes.length),
      ));
    }

    final services = filters.services;
    if (services.isNotEmpty) {
      final named =
          services.length <= 2 && services.every(serviceNames.containsKey);
      pieces.add((
        word: ExploreWord.service,
        text: named
            ? l10n.exploreOnServices(
                or(services.map((id) => serviceNames[id]!)),
              )
            : l10n.exploreOnServiceCount(services.length),
      ));
    }

    final when = _when(filters.fromYear, filters.toYear, l10n);
    if (when != null) pieces.add((word: ExploreWord.when, text: when));

    final first = pieces.first;
    pieces[0] = (word: first.word, text: _capitalized(first.text));
    return pieces;
  }

  static String? _when(int? from, int? to, AppLocalizations l10n) {
    if (from == null && to == null) return null;
    if (from == null && to == ExploreChoices.olderUpTo) {
      return l10n.exploreBeforeYear('${ExploreChoices.olderUpTo + 1}');
    }
    if (from != null &&
        to == from + 9 &&
        ExploreChoices.decades.contains(from)) {
      return l10n.exploreDecade('$from');
    }
    if (from == null) return l10n.exploreUpToYear('$to');
    if (to == null) return l10n.exploreFromYear('$from');
    if (from == to) return l10n.exploreInYear('$from');
    return l10n.exploreYearRange('$from', '$to');
  }

  static String _capitalized(String text) =>
      text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
}
