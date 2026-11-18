import 'package:cinemuse_app/features/explore/application/explore_sentence.dart';
import 'package:cinemuse_app/features/explore/domain/explore_filters.dart';
import 'package:cinemuse_app/features/explore/domain/explore_type.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

final _en = lookupAppLocalizations(const Locale('en'));
final _it = lookupAppLocalizations(const Locale('it'));

const _names = {8: 'Netflix', 119: 'Prime Video', 337: 'Disney Plus'};

List<ExploreSentencePiece> _pieces(
  ExploreFilters filters, {
  ExploreType type = ExploreType.movie,
  AppLocalizations? l10n,
  Map<int, String> names = _names,
}) => ExploreSentence.build(
  filters: filters,
  type: type,
  l10n: l10n ?? _en,
  serviceNames: names,
);

String _say(
  ExploreFilters filters, {
  ExploreType type = ExploreType.movie,
  AppLocalizations? l10n,
  Map<int, String> names = _names,
}) => _pieces(
  filters,
  type: type,
  l10n: l10n,
  names: names,
).map((p) => p.text).join(' ');

void main() {
  const thriller = 53, comedy = 35, drama = 18;

  test('with nothing picked it names the tab', () {
    expect(_say(const ExploreFilters()), 'Movies');
    expect(_say(const ExploreFilters(), type: ExploreType.tv), 'Series');
    expect(_say(const ExploreFilters(), l10n: _it), 'Film');
    expect(
      _say(const ExploreFilters(), type: ExploreType.tv, l10n: _it),
      'Serie TV',
    );
  });

  test('every word in its place, in English and Italian', () {
    const filters = ExploreFilters(
      genres: [thriller],
      countries: ['KR'],
      themes: [ExploreTheme.revenge],
      services: [8],
      fromYear: 2000,
      toYear: 2009,
    );
    expect(
      _say(filters),
      'Korean thrillers about revenge on Netflix from the 2000s',
    );
    expect(
      _say(filters, l10n: _it),
      'Thriller coreani sulla vendetta su Netflix degli anni 2000',
    );
  });

  test('each piece says which word it is; the country leads in English '
      'and follows in Italian', () {
    const filters = ExploreFilters(
      genres: [thriller],
      countries: ['KR'],
      services: [8],
    );
    expect(_pieces(filters).map((p) => p.word), [
      ExploreWord.country,
      ExploreWord.what,
      ExploreWord.service,
    ]);
    expect(_pieces(filters, l10n: _it).map((p) => p.word), [
      ExploreWord.what,
      ExploreWord.country,
      ExploreWord.service,
    ]);
  });

  test('in Italian the country agrees with the genre', () {
    expect(
      _say(
        const ExploreFilters(genres: [comedy], countries: ['KR']),
        l10n: _it,
      ),
      'Commedie coreane',
    );
    expect(
      _say(
        const ExploreFilters(countries: ['KR']),
        type: ExploreType.tv,
        l10n: _it,
      ),
      'Serie TV coreane',
    );
    // A mixed pair takes the masculine.
    expect(
      _say(
        const ExploreFilters(genres: [comedy, drama], countries: ['KR']),
        l10n: _it,
      ),
      'Commedie o drammi coreani',
    );
    expect(
      _say(
        const ExploreFilters(genres: [comedy], countries: ['ES', 'FR']),
        l10n: _it,
      ),
      'Commedie spagnole o francesi',
    );
  });

  test('series have their own genre names', () {
    expect(
      _say(const ExploreFilters(genres: [comedy]), type: ExploreType.tv),
      'Comedy series',
    );
    expect(
      _say(
        const ExploreFilters(genres: [comedy]),
        type: ExploreType.tv,
        l10n: _it,
      ),
      'Serie comiche',
    );
  });

  test('two of a kind are joined with "or"', () {
    expect(
      _say(
        const ExploreFilters(
          genres: [comedy, drama],
          themes: [ExploreTheme.heists, ExploreTheme.revenge],
          services: [8, 119],
        ),
      ),
      'Comedies or dramas about heists or about revenge '
      'on Netflix or Prime Video',
    );
    expect(
      _say(const ExploreFilters(services: [8, 119]), l10n: _it),
      'Film su Netflix o Prime Video',
    );
  });

  test('three or more of a kind become a number', () {
    const filters = ExploreFilters(
      genres: [comedy, drama, thriller],
      countries: ['IT', 'FR', 'ES'],
      themes: [ExploreTheme.heists, ExploreTheme.revenge, ExploreTheme.space],
      services: [8, 119, 337],
    );
    expect(
      _say(filters),
      'Movies in 3 genres from 3 countries about 3 themes on 3 services',
    );
    expect(
      _say(filters, l10n: _it),
      'Film di 3 generi di 3 paesi su 3 temi su 3 servizi',
    );
    expect(_pieces(filters).map((p) => p.word), [
      ExploreWord.what,
      ExploreWord.what,
      ExploreWord.country,
      ExploreWord.theme,
      ExploreWord.service,
    ]);
  });

  test('a service whose name is not loaded yet is counted', () {
    expect(
      _say(const ExploreFilters(services: [8]), names: const {}),
      'Movies on 1 service',
    );
    expect(
      _say(
        const ExploreFilters(services: [8]),
        names: const {},
        l10n: _it,
      ),
      'Film su 1 servizio',
    );
  });

  test('"when" says decades, older titles and years', () {
    String when(int? from, int? to, [AppLocalizations? l10n]) => _say(
      ExploreFilters(fromYear: from, toYear: to),
      l10n: l10n,
    );

    expect(when(1990, 1999), 'Movies from the 1990s');
    expect(when(1990, 1999, _it), "Film degli anni '90");
    expect(when(2010, 2019, _it), 'Film degli anni 2010');
    expect(when(null, 1959), 'Movies from before 1960');
    expect(when(null, 1959, _it), 'Film prima del 1960');
    expect(when(2005, null), 'Movies from 2005 on');
    expect(when(2005, null, _it), 'Film dal 2005 in poi');
    expect(when(null, 1969), 'Movies up to 1969');
    expect(when(null, 1969, _it), 'Film fino al 1969');
    expect(when(2024, 2024), 'Movies from 2024');
    expect(when(2024, 2024, _it), 'Film del 2024');
    expect(when(2000, 2005), 'Movies from 2000 to 2005');
    expect(when(2000, 2005, _it), 'Film dal 2000 al 2005');
    // Ten years not starting a decade are a plain range.
    expect(when(1995, 2004), 'Movies from 1995 to 2004');
  });

  test('every theme and offered genre has its own words', () {
    for (final l10n in [_en, _it]) {
      for (final theme in ExploreTheme.values) {
        expect(
          l10n.exploreThemes(theme.name, 'masculine'),
          isNotEmpty,
          reason: '$theme',
        );
      }
      for (final type in [ExploreType.movie, ExploreType.tv]) {
        final plain = _say(const ExploreFilters(), type: type, l10n: l10n);
        for (final id in ExploreChoices.genreIdsFor(type)) {
          expect(
            _say(
              ExploreFilters(genres: [id]),
              type: type,
              l10n: l10n,
            ),
            isNot(plain),
            reason: '$type genre $id',
          );
        }
      }
      for (final code in ExploreChoices.countries) {
        expect(l10n.exploreCountries(code, 'masculine'), isNot(code));
      }
      for (final category in ExploreCategory.values) {
        expect(l10n.exploreCategoryName(category.name), isNotEmpty);
      }
    }
  });
}
