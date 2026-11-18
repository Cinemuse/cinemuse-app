import 'dart:async';

import 'package:cinemuse_app/core/application/l10n_provider.dart';
import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/core/error/error_service.dart';
import 'package:cinemuse_app/features/explore/application/explore_providers.dart';
import 'package:cinemuse_app/features/explore/application/explore_sentence.dart';
import 'package:cinemuse_app/features/explore/domain/explore_filters.dart';
import 'package:cinemuse_app/features/explore/domain/explore_type.dart';
import 'package:cinemuse_app/features/media/data/tmdb_service.dart';
import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/media/domain/person.dart';
import 'package:cinemuse_app/features/media/domain/search_result.dart';
import 'package:cinemuse_app/features/media/domain/watch_provider.dart';
import 'package:cinemuse_app/features/settings/application/watch_region_providers.dart';
import 'package:cinemuse_app/l10n/app_localizations_en.dart';
import 'package:cinemuse_app/l10n/app_localizations_it.dart';
import 'package:cinemuse_app/core/constants/tmdb_constants.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cinemuse_app/core/application/provider_retry.dart';

/// Page 1 works, later pages fail until [isOnline] is set back to true.
/// While [nextPageGate] is set, later pages wait for it.
class _FlakyTmdbService extends TmdbService {
  _FlakyTmdbService() : super(Dio(), 'en-US', () async => 'test-key');

  bool isOnline = true;
  Completer<void>? nextPageGate;

  @override
  Future<TmdbPage<MediaItem>> discover({
    required String type,
    required int page,
    String sortBy = 'popularity.desc',
    List<int> anyGenres = const [],
    List<int> withoutGenres = const [],
    List<String> anyCountries = const [],
    List<int> anyKeywords = const [],
    String? language,
    int? minRating,
    int? minVotes,
    int? minRuntime,
    int? maxRuntime,
    int? fromYear,
    int? toYear,
    List<int> watchProviders = const [],
    String? watchRegion,
  }) async {
    if (page > 1) await nextPageGate?.future;
    if (page > 1 && !isOnline) {
      throw const NetworkFailure('offline');
    }
    // The title names the genres asked for, so a test can tell pages apart.
    return (
      results: [
        MediaItem.fromTmdbMap({
          'id': page,
          'media_type': type,
          'title': 'Genres $anyGenres',
        }),
      ],
      totalPages: 5,
      totalResults: 87,
    );
  }

  @override
  Future<TmdbPage<PersonSummary>> getPopularPersons(int page) async => (
    results: [
      PersonSummary.fromTmdbMap({
        'id': 287,
        'name': 'Brad Pitt',
        'profile_path': '/brad.jpg',
      }),
    ],
    totalPages: 1,
    totalResults: 1,
  );
}

/// Remembers the country each call was made for, and what discover was
/// asked.
class _RegionTmdbService extends TmdbService {
  _RegionTmdbService() : super(Dio(), 'en-US', () async => 'test-key');

  String? discoverRegion;
  String? providersRegion;
  Map<String, Object?> asked = {};

  @override
  Future<TmdbPage<MediaItem>> discover({
    required String type,
    required int page,
    String sortBy = 'popularity.desc',
    List<int> anyGenres = const [],
    List<int> withoutGenres = const [],
    List<String> anyCountries = const [],
    List<int> anyKeywords = const [],
    String? language,
    int? minRating,
    int? minVotes,
    int? minRuntime,
    int? maxRuntime,
    int? fromYear,
    int? toYear,
    List<int> watchProviders = const [],
    String? watchRegion,
  }) async {
    discoverRegion = watchRegion;
    asked = {
      'sortBy': sortBy,
      'anyGenres': anyGenres,
      'withoutGenres': withoutGenres,
      'anyCountries': anyCountries,
      'anyKeywords': anyKeywords,
      'language': language,
      'minRating': minRating,
      'minVotes': minVotes,
      'minRuntime': minRuntime,
      'maxRuntime': maxRuntime,
      'fromYear': fromYear,
      'toYear': toYear,
      'watchProviders': watchProviders,
    };
    return (results: <MediaItem>[], totalPages: 1, totalResults: 0);
  }

  @override
  Future<List<WatchProvider>> getWatchProviders(
    String type,
    String region,
  ) async {
    providersRegion = region;
    return [];
  }
}

List<int> _ids(ProviderContainer container) => container
    .read(exploreResultsProvider)
    .value!
    .items
    .map((r) => (r as TitleResult).title.tmdbId)
    .toList();

void main() {
  late _FlakyTmdbService tmdb;
  late ProviderContainer container;

  setUp(() {
    tmdb = _FlakyTmdbService();
    container = ProviderContainer(
      retry: noProviderRetry,
      overrides: [
        tmdbServiceProvider.overrideWithValue(tmdb),
        localizationsProvider.overrideWithValue(AppLocalizationsEn()),
        watchRegionProvider.overrideWithValue('IT'),
      ],
    );
  });

  tearDown(() => container.dispose());

  test('a failed next page keeps the results, tells the user, and retries '
      'the same page on the next scroll', () async {
    final notifier = container.read(exploreResultsProvider.notifier);
    await container.read(exploreResultsProvider.future);

    tmdb.isOnline = false;
    await notifier.fetchNextPage();

    expect(_ids(container), [1]);
    expect(container.read(errorServiceProvider), isNotNull);

    tmdb.isOnline = true;
    await notifier.fetchNextPage();

    expect(_ids(container), [1, 2]);
  });

  test('a next page that was loading for old filters is dropped', () async {
    final notifier = container.read(exploreResultsProvider.notifier);
    await container.read(exploreResultsProvider.future);

    tmdb.nextPageGate = Completer<void>();
    final pending = notifier.fetchNextPage();
    expect(container.read(exploreResultsProvider).value!.isLoadingMore, isTrue);

    container
        .read(exploreFiltersProvider.notifier)
        .set(const ExploreFilters(genres: [35]));
    final fresh = await container.read(exploreResultsProvider.future);
    tmdb.nextPageGate!.complete();
    await pending;

    final results = container.read(exploreResultsProvider).value!;
    expect(identical(results, fresh), isTrue);
    expect(results.items.map((r) => (r as TitleResult).title.titleEn), [
      'Genres [35]',
    ]);
  });

  test('the people tab lists people, not titles', () async {
    container
        .read(exploreMediaTypeProvider.notifier)
        .select(ExploreType.person);

    final results = await container.read(exploreResultsProvider.future);

    final person = (results.items.single as PersonResult).person;
    expect(person.id, 287);
    expect(person.name, 'Brad Pitt');
    expect(results.hasMore, isFalse);
  });

  // REV-77: the country was fixed to Italy.
  test('the services and the provider filter use the streaming country '
      'setting', () async {
    final regionTmdb = _RegionTmdbService();
    final usContainer = ProviderContainer(
      retry: noProviderRetry,
      overrides: [
        tmdbServiceProvider.overrideWithValue(regionTmdb),
        watchRegionProvider.overrideWithValue('US'),
      ],
    );
    addTearDown(usContainer.dispose);

    usContainer.read(exploreFiltersProvider.notifier).toggleService(8);
    await usContainer.read(exploreResultsProvider.future);
    await usContainer.read(exploreServicesProvider.future);

    expect(regionTmdb.discoverRegion, 'US');
    expect(regionTmdb.providersRegion, 'US');
  });

  group('what TMDB is asked', () {
    late _RegionTmdbService askTmdb;
    late ProviderContainer asking;

    setUp(() {
      askTmdb = _RegionTmdbService();
      asking = ProviderContainer(
        retry: noProviderRetry,
        overrides: [
          tmdbServiceProvider.overrideWithValue(askTmdb),
          watchRegionProvider.overrideWithValue('IT'),
        ],
      );
    });

    tearDown(() => asking.dispose());

    test(
      'the defaults: most popular, 100 votes or more, nothing else',
      () async {
        await asking.read(exploreResultsProvider.future);

        expect(askTmdb.asked, {
          'sortBy': 'popularity.desc',
          'anyGenres': <int>[],
          'withoutGenres': <int>[],
          'anyCountries': <String>[],
          'anyKeywords': <int>[],
          'language': null,
          'minRating': null,
          'minVotes': 100,
          'minRuntime': null,
          'maxRuntime': null,
          'fromYear': null,
          'toYear': null,
          'watchProviders': <int>[],
        });
      },
    );

    test('Korean thrillers about revenge from the 2000s, 7+, under 90 '
        'minutes, in Korean', () async {
      final notifier = asking.read(exploreFiltersProvider.notifier);
      notifier
        ..toggleGenre(53)
        ..toggleCountry('KR')
        ..toggleTheme(ExploreTheme.revenge)
        ..setFromYear(2000)
        ..setToYear(2009)
        ..setMinRating(7)
        ..setLength(ExploreLength.under90)
        ..setMinVotes(0)
        ..setLanguage('ko');
      await asking.read(exploreResultsProvider.future);

      expect(askTmdb.asked, containsPair('anyGenres', [53]));
      expect(askTmdb.asked, containsPair('anyCountries', ['KR']));
      expect(askTmdb.asked, containsPair('anyKeywords', [9748]));
      expect(askTmdb.asked, containsPair('fromYear', 2000));
      expect(askTmdb.asked, containsPair('toYear', 2009));
      expect(askTmdb.asked, containsPair('minRating', 7));
      expect(askTmdb.asked, containsPair('minRuntime', 1));
      expect(askTmdb.asked, containsPair('maxRuntime', 89));
      expect(askTmdb.asked, containsPair('minVotes', null));
      expect(askTmdb.asked, containsPair('language', 'ko'));
    });

    test('series on a service leave out talk, reality and news and start '
        'from 2015', () async {
      asking.read(exploreMediaTypeProvider.notifier).select(ExploreType.tv);
      asking.read(exploreFiltersProvider.notifier).toggleService(8);
      await asking.read(exploreResultsProvider.future);

      expect(
        askTmdb.asked,
        containsPair('withoutGenres', [10767, 10764, 10763]),
      );
      expect(askTmdb.asked, containsPair('fromYear', 2015));
      expect(askTmdb.asked, containsPair('watchProviders', [8]));
    });
  });

  test('a wall button starts a new list: the old choices are gone', () {
    final notifier = container.read(exploreFiltersProvider.notifier);
    notifier.openCategory(ExploreCategory.topRated);
    notifier.toggleService(8);
    notifier.setLanguage('ko');

    notifier.start(const ExploreFilters(genres: [28]));

    expect(
      container.read(exploreFiltersProvider),
      const ExploreFilters(genres: [28]),
    );
  });

  test("More filters' Clear drops a category it set", () {
    final notifier = container.read(exploreFiltersProvider.notifier);
    notifier.openCategory(ExploreCategory.topRated);
    notifier.toggleService(8);

    notifier.clearMoreFilters();

    expect(
      container.read(exploreFiltersProvider),
      const ExploreFilters(services: [8]),
    );
  });

  test("More filters' languages: the common ones first, then the rest A to "
      "Z in the app's language", () {
    const common = ['en', 'it', 'ja', 'ko', 'fr', 'es'];
    final english = container.read(exploreLanguagesProvider);
    expect(english.take(6), common);
    expect(english.skip(6), [
      'zh', 'da', 'nl', 'de', 'hi', 'id', //
      'pl', 'pt', 'ru', 'sv', 'th', 'tr',
    ]);

    final italian = ProviderContainer(
      overrides: [
        localizationsProvider.overrideWithValue(AppLocalizationsIt()),
      ],
    );
    addTearDown(italian.dispose);
    final it = italian.read(exploreLanguagesProvider);
    expect(it.take(6), common);
    // Tedesco (German) comes late in Italian, not after Danish.
    expect(it.indexOf('de'), greaterThan(it.indexOf('sv')));
    expect(it.toSet().length, TmdbConstants.languageCodes.length);
  });

  test('a category stays named until one of its own settings changes', () {
    final notifier = container.read(exploreFiltersProvider.notifier);
    notifier.openCategory(ExploreCategory.topRated);
    notifier.toggleService(8);
    expect(
      container.read(exploreFiltersProvider).category,
      ExploreCategory.topRated,
    );

    notifier.setMinVotes(100);
    final filters = container.read(exploreFiltersProvider);
    expect(filters.category, isNull);
    expect(filters.order, ExploreOrder.topRated);
    expect(filters.services, [8]);
  });

  test("Explore's services are the fixed ten in their order; one TMDB "
      "doesn't list in the country is left out", () {
    WatchProvider provider(int id, String name) =>
        WatchProvider(id: id, name: name);

    final result = exploreServices([
      provider(2, 'Apple TV Store'),
      provider(119, 'Amazon Prime Video'),
      provider(8, 'Netflix'),
      provider(283, 'Crunchyroll'),
    ]);

    expect(result.map((p) => p.name), [
      'Netflix',
      'Amazon Prime Video',
      'Crunchyroll',
    ]);
  });

  test('the list keeps TMDB\'s count of every title, not only the pages '
      'loaded', () async {
    final notifier = container.read(exploreResultsProvider.notifier);
    await container.read(exploreResultsProvider.future);
    expect(container.read(exploreResultsProvider).value!.totalCount, 87);

    await notifier.fetchNextPage();

    final results = container.read(exploreResultsProvider).value!;
    expect(results.items, hasLength(2));
    expect(results.totalCount, 87);
  });

  test('the sentence follows the choices', () {
    final filters = container.read(exploreFiltersProvider.notifier);
    filters.toggleGenre(53);
    filters.toggleTheme(ExploreTheme.revenge);

    expect(container.read(exploreSentenceProvider).map((p) => p.text), [
      'Thrillers',
      'about revenge',
    ]);
  });

  test('the "+" opens the sheet at the first word not chosen yet', () {
    expect(exploreWordToAdd(const ExploreFilters()), ExploreWord.what);
    expect(
      exploreWordToAdd(const ExploreFilters(genres: [53], countries: ['KR'])),
      ExploreWord.theme,
    );
    expect(
      exploreWordToAdd(const ExploreFilters(genres: [53], toYear: 1959)),
      ExploreWord.country,
    );
    expect(
      exploreWordToAdd(
        const ExploreFilters(
          genres: [53],
          countries: ['KR'],
          themes: [ExploreTheme.revenge],
          services: [8],
          fromYear: 2000,
        ),
      ),
      ExploreWord.what,
    );
  });
}
