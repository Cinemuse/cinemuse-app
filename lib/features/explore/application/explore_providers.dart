import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cinemuse_app/core/application/l10n_provider.dart';
import 'package:cinemuse_app/core/constants/tmdb_constants.dart';
import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/core/error/error_service.dart';
import 'package:cinemuse_app/features/media/application/watch_history_store.dart';
import 'package:cinemuse_app/features/media/data/tmdb_service.dart';
import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/media/domain/search_result.dart';
import 'package:cinemuse_app/features/media/domain/watch_provider.dart';
import 'package:cinemuse_app/features/settings/application/watch_region_providers.dart';
import '../domain/explore_filters.dart';
import 'explore_sentence.dart';
import '../domain/explore_type.dart';

// Not autoDispose: Explore keeps its tab and filters while the user is on
// other screens.
final exploreMediaTypeProvider =
    NotifierProvider<ExploreMediaTypeNotifier, ExploreType>(
      ExploreMediaTypeNotifier.new,
    );

class ExploreMediaTypeNotifier extends Notifier<ExploreType> {
  @override
  ExploreType build() => ExploreType.movie;

  /// Switches the tab and fits the filters to it (series use other genres
  /// and another date field).
  void select(ExploreType type) {
    state = type;
    final filters = ref.read(exploreFiltersProvider);
    ref.read(exploreFiltersProvider.notifier).set(filters.forType(type));
  }
}

// Not autoDispose: same as the tab above.
final exploreFiltersProvider =
    NotifierProvider<ExploreFiltersNotifier, ExploreFilters>(
      ExploreFiltersNotifier.new,
    );

/// Explore's choices; each method is one user action.
class ExploreFiltersNotifier extends Notifier<ExploreFilters> {
  @override
  ExploreFilters build() => const ExploreFilters();

  /// Every change goes through here, so a category whose settings changed
  /// stops being named.
  void set(ExploreFilters filters) =>
      state = filters.keepCategoryIfHolds(DateTime.now().year);

  void clear() => state = const ExploreFilters();

  /// A wall button: a new list with only its choices.
  void start(ExploreFilters filters) => state = filters;

  void openCategory(ExploreCategory category) =>
      state = ExploreFilters.forCategory(category, DateTime.now().year);

  void toggleGenre(int genreId) => set(state.toggleGenre(genreId));

  void toggleCountry(String code) => set(state.toggleCountry(code));

  void toggleTheme(ExploreTheme theme) => set(state.toggleTheme(theme));

  void toggleService(int providerId) => set(state.toggleService(providerId));

  /// Null is "Before 1960".
  void toggleDecade(int? decade) => set(state.toggleDecade(decade));

  /// Null is any year.
  void setFromYear(int? year) => set(state.withFromYear(year));

  void setToYear(int? year) => set(state.withToYear(year));

  void setOrder(ExploreOrder order) => set(state.copyWith(order: order));

  void setMinRating(int rating) => set(state.copyWith(minRating: rating));

  void setLength(ExploreLength length) => set(state.copyWith(length: length));

  void setMinVotes(int votes) => set(state.copyWith(minVotes: votes));

  /// Null is any language.
  void setLanguage(String? code) => set(state.copyWith(language: code));

  /// More filters' "Clear": the sentence's words stay.
  void clearMoreFilters() => set(state.withoutMoreFilters());
}

/// More filters' original languages: the common ones first, then the rest
/// A to Z by their name in the app's language.
final exploreLanguagesProvider = Provider.autoDispose<List<String>>((ref) {
  final l10n = ref.watch(localizationsProvider);
  final rest = [
    for (final code in TmdbConstants.languageCodes)
      if (!ExploreChoices.commonLanguages.contains(code)) code,
  ]..sort((a, b) => l10n.languageName(a).compareTo(l10n.languageName(b)));
  return [...ExploreChoices.commonLanguages, ...rest];
});

final exploreResultsProvider =
    AsyncNotifierProvider<ExploreResultsNotifier, ExploreResults>(
      ExploreResultsNotifier.new,
    );

/// The Explore grid: the pages loaded so far (titles, or people on the
/// people tab).
class ExploreResults {
  final List<SearchResult> items;
  final bool hasMore;

  /// Every title TMDB found, not only the pages loaded (the words sheet's
  /// "Show 24 films").
  final int totalCount;

  /// A next page is loading (shows the spinner under the grid).
  final bool isLoadingMore;

  const ExploreResults({
    required this.items,
    required this.hasMore,
    required this.totalCount,
    this.isLoadingMore = false,
  });
}

class ExploreResultsNotifier extends AsyncNotifier<ExploreResults> {
  late TmdbService _tmdb;
  late ExploreType _type;
  late ExploreFilters _filters;
  late String _watchRegion;
  int _page = 1;
  // Bumped on every rebuild, so a next page still loading for the old
  // type/filters is dropped instead of appended to the new results.
  int _generation = 0;

  @override
  Future<ExploreResults> build() async {
    _tmdb = ref.watch(tmdbServiceProvider);
    _type = ref.watch(exploreMediaTypeProvider);
    _filters = ref.watch(exploreFiltersProvider);
    _watchRegion = ref.watch(watchRegionProvider);
    _generation++;
    _page = 1;
    return _fetchPage(1);
  }

  Future<ExploreResults> _fetchPage(int page) async {
    if (_type == ExploreType.person) {
      final people = await _tmdb.getPopularPersons(page);
      return ExploreResults(
        items: [for (final p in people.results) PersonResult(p)],
        hasMore: page < people.totalPages,
        totalCount: people.totalResults,
      );
    }
    final f = _filters;
    final titles = await _tmdb.discover(
      type: _type == ExploreType.movie ? 'movie' : 'tv',
      page: page,
      sortBy: f.order.sortByFor(_type),
      anyGenres: f.genres,
      withoutGenres: f.leftOutGenresFor(_type),
      anyCountries: f.countries,
      anyKeywords: [for (final t in f.themes) t.keywordId],
      language: f.language,
      minRating: f.minRating > 0 ? f.minRating : null,
      minVotes: f.minVotes > 0 ? f.minVotes : null,
      minRuntime: f.length.minMinutes,
      maxRuntime: f.length.maxMinutes,
      fromYear: f.lookupFromYearFor(_type),
      toYear: f.toYear,
      watchProviders: f.services,
      watchRegion: _watchRegion,
    );
    return ExploreResults(
      items: [for (final t in titles.results) TitleResult(t)],
      hasMore: page < titles.totalPages,
      totalCount: titles.totalResults,
    );
  }

  Future<void> fetchNextPage() async {
    final current = state.value;
    if (state.isLoading ||
        current == null ||
        !current.hasMore ||
        current.isLoadingMore) {
      return;
    }

    final generation = _generation;
    state = AsyncData(
      ExploreResults(
        items: current.items,
        hasMore: true,
        totalCount: current.totalCount,
        isLoadingMore: true,
      ),
    );

    try {
      final next = await _fetchPage(_page + 1);
      if (generation != _generation) return;
      _page++;
      state = AsyncData(
        ExploreResults(
          items: [...current.items, ...next.items],
          hasMore: next.hasMore,
          totalCount: current.totalCount,
        ),
      );
    } catch (e, st) {
      if (generation != _generation) return;
      // Keep the results shown, so the next scroll retries this page; the
      // toast tells the user it failed.
      state = AsyncData(current);
      ref.read(errorServiceProvider.notifier).handle(e, stackTrace: st);
    }
  }
}

/// Where "Surprise me" picks at random; a provider so tests can fix it.
final exploreSurpriseRandomProvider = Provider<Random>((ref) => Random());

/// Explore's "Surprise me"; true while it picks. Not autoDispose: a title
/// comes up once until the app restarts.
final exploreSurpriseProvider = NotifierProvider<ExploreSurpriseNotifier, bool>(
  ExploreSurpriseNotifier.new,
);

class ExploreSurpriseNotifier extends Notifier<bool> {
  // A page of 20 titles all seen is rare: this many in a row means something
  // is wrong, not bad luck.
  static const _maxPages = 5;

  /// The `titleKey`s already picked.
  final _picked = <String>{};
  final _pageCounts = <MediaKind, int>{};

  @override
  bool build() {
    // Keeps the history loaded, so the first press doesn't wait for it.
    ref.listen(watchHistoryStoreProvider, (_, _) {});
    return false;
  }

  /// A well-rated title of [kind] the user never started, or null when one
  /// is already being picked or TMDB can't answer (a message says so).
  Future<MediaItem?> pick(MediaKind kind) async {
    if (state) return null;
    state = true;
    try {
      return await _pick(kind);
    } catch (e, st) {
      if (ref.mounted) {
        ref.read(errorServiceProvider.notifier).handle(e, stackTrace: st);
      }
      return null;
    } finally {
      if (ref.mounted) state = false;
    }
  }

  Future<MediaItem?> _pick(MediaKind kind) async {
    final tmdb = ref.read(tmdbServiceProvider);
    final random = ref.read(exploreSurpriseRandomProvider);
    final history = await ref.read(watchHistoryStoreProvider.future);

    final pageCount = _pageCounts[kind] ??= (await tmdb.getSurpriseTitles(
      kind,
      page: 1,
    )).totalPages;
    for (var i = 0; i < _maxPages && pageCount > 0; i++) {
      final page = await tmdb.getSurpriseTitles(
        kind,
        page: 1 + random.nextInt(pageCount),
      );
      final unseen =
          {
            for (final title in page.results)
              '${title.mediaType.name}-${title.tmdbId}': title,
          }..removeWhere(
            (key, _) => history.containsKey(key) || _picked.contains(key),
          );
      if (unseen.isEmpty) continue;
      final key = unseen.keys.elementAt(random.nextInt(unseen.length));
      _picked.add(key);
      return unseen[key];
    }
    throw const NotFoundFailure('No title left for "Surprise me"');
  }
}

/// [ExploreChoices.services] as TMDB names them in the region, in that
/// order; one TMDB doesn't list there is left out.
List<WatchProvider> exploreServices(List<WatchProvider> providers) {
  final byId = {for (final p in providers) p.id: p};
  return [for (final id in ExploreChoices.services) ?byId[id]];
}

/// Explore's services for the current media type and region.
final exploreServicesProvider = FutureProvider<List<WatchProvider>>((
  ref,
) async {
  final tmdbService = ref.watch(tmdbServiceProvider);
  final mediaType = ref.watch(exploreMediaTypeProvider);
  final watchRegion = ref.watch(watchRegionProvider);

  final providers = await tmdbService.getWatchProviders(
    mediaType == ExploreType.movie ? 'movie' : 'tv',
    watchRegion,
  );
  return exploreServices(providers);
});

/// The list's heading sentence for the current choices, in the app's
/// language: the heading and the words sheet show the same one.
final exploreSentenceProvider =
    Provider.autoDispose<List<ExploreSentencePiece>>((ref) {
      final services = ref.watch(exploreServicesProvider).value ?? const [];
      return ExploreSentence.build(
        filters: ref.watch(exploreFiltersProvider),
        type: ref.watch(exploreMediaTypeProvider),
        l10n: ref.watch(localizationsProvider),
        serviceNames: {for (final s in services) s.id: s.name},
      );
    });

/// The word the sheet opens at from the "+": the first not chosen yet,
/// else the first.
ExploreWord exploreWordToAdd(ExploreFilters f) {
  final unset = {
    ExploreWord.what: f.genres.isEmpty,
    ExploreWord.country: f.countries.isEmpty,
    ExploreWord.theme: f.themes.isEmpty,
    ExploreWord.service: f.services.isEmpty,
    ExploreWord.when: f.fromYear == null && f.toYear == null,
  };
  return ExploreWord.values.firstWhere(
    (w) => unset[w]!,
    orElse: () => ExploreWord.what,
  );
}
