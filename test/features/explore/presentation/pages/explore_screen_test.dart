import 'dart:async';

import 'package:cinemuse_app/core/application/l10n_provider.dart';
import 'package:cinemuse_app/core/application/provider_retry.dart';
import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/services/system/connectivity_service.dart';
import 'package:cinemuse_app/features/explore/application/explore_providers.dart';
import 'package:cinemuse_app/features/explore/domain/explore_filters.dart';
import 'package:cinemuse_app/features/explore/presentation/pages/explore_list_screen.dart';
import 'package:cinemuse_app/features/explore/presentation/pages/explore_screen.dart';
import 'package:cinemuse_app/features/explore/presentation/widgets/explore_more_filters_sheet.dart';
import 'package:cinemuse_app/features/explore/presentation/widgets/explore_result_card.dart';
import 'package:cinemuse_app/features/explore/presentation/widgets/explore_wall_tiles.dart';
import 'package:cinemuse_app/features/explore/presentation/widgets/explore_words_sheet.dart';
import 'package:cinemuse_app/features/media/application/details_provider.dart';
import 'package:cinemuse_app/features/media/application/watch_history_store.dart';
import 'package:cinemuse_app/features/media/data/tmdb_service.dart';
import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/media/domain/person.dart';
import 'package:cinemuse_app/features/media/domain/search_result.dart';
import 'package:cinemuse_app/features/media/domain/watch_provider.dart';
import 'package:cinemuse_app/features/media/presentation/media_details_screen.dart';
import 'package:cinemuse_app/features/settings/application/watch_region_providers.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/l10n/app_localizations_en.dart';
import 'package:cinemuse_app/shared/widgets/app_back_button.dart';
import 'package:cinemuse_app/shared/widgets/error_card.dart';
import 'package:cinemuse_app/shared/widgets/filters_button.dart';
import 'package:cinemuse_app/shared/widgets/heading_button.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/app_font.dart';
import '../../../../helpers/focus_helpers.dart';

/// Answers every discover page with 20 titles (no posters) out of 10 pages,
/// and remembers which pages were asked for.
class _PagedTmdbService extends TmdbService {
  _PagedTmdbService() : super(Dio(), 'en-US', () async => 'test-key');

  final requestedPages = <int>[];

  /// While set, "Surprise me" waits for it.
  Completer<void>? surpriseGate;

  @override
  Future<TmdbPage<MediaItem>> getSurpriseTitles(
    MediaKind type, {
    required int page,
  }) async {
    await surpriseGate?.future;
    return (
      results: [
        MediaItem.fromTmdbMap({'id': 7, 'media_type': type.name}),
      ],
      totalPages: 1,
      totalResults: 1,
    );
  }

  // What TMDB says it found in all, for "Show 24 movies".
  int totalResults = 200;

  @override
  Future<List<WatchProvider>> getWatchProviders(
    String type,
    String region,
  ) async => const [WatchProvider(id: 8, name: 'Netflix')];

  @override
  Future<TmdbPage<PersonSummary>> getPopularPersons(int page) async => (
    results: [
      PersonSummary.fromTmdbMap({'id': page, 'name': 'Person $page'}),
    ],
    totalPages: 1,
    totalResults: 1,
  );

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
    requestedPages.add(page);
    return (
      results: [
        for (var i = 0; i < 20; i++)
          MediaItem.fromTmdbMap({
            'id': page * 100 + i,
            'media_type': type,
            'title': 'Movie $page-$i',
          }),
      ],
      totalPages: 10,
      totalResults: totalResults,
    );
  }
}

/// Fails every discover call while [isOnline] is false.
class _OfflineTmdbService extends _PagedTmdbService {
  bool isOnline = false;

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
    if (!isOnline) throw const NetworkFailure('offline');
    return super.discover(type: type, page: page);
  }
}

Future<void> _pumpExplore(
  WidgetTester tester,
  TmdbService tmdb, {
  ProviderContainer? container,
  Locale? locale,
}) async {
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container ?? _container(tmdb),
      child: MaterialApp(
        theme: AppTheme.darkTheme,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const ExploreScreen(),
      ),
    ),
  );
  for (var i = 0; i < 20; i++) {
    await tester.pump();
  }
}

ProviderContainer _container(TmdbService tmdb) => ProviderContainer(
  retry: noProviderRetry,
  overrides: [
    tmdbServiceProvider.overrideWithValue(tmdb),
    localizationsProvider.overrideWithValue(AppLocalizationsEn()),
    watchRegionProvider.overrideWithValue('IT'),
    connectivityProvider.overrideWith(
      (ref) => Stream.value(ConnectivityResult.wifi),
    ),
    watchHistoryStoreProvider.overrideWith((ref) => Stream.value({})),
    // Keep a title page loading: no lookup in tests.
    mediaItemProvider.overrideWith((ref, _) => Completer<MediaItem?>().future),
    mediaDetailsProvider.overrideWith(
      (ref, _) => Completer<MediaItem?>().future,
    ),
  ],
);

/// Lets a page open or close and its results load.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Presses the wall button named [label] and lets the list open.
Future<void> _press(WidgetTester tester, String label) async {
  final button = find.text(label, skipOffstage: false);
  await tester.ensureVisible(button);
  await tester.pump();
  await tester.tap(button);
  await _settle(tester);
}

/// Closes the list, as Back does.
Future<void> _back(WidgetTester tester) async {
  Navigator.of(tester.element(find.byType(ExploreListScreen))).pop();
  await _settle(tester);
}

void _window(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  setUpAll(loadAppFont);

  testWidgets('Explore opens on the wall of buttons, without loading a list', (
    tester,
  ) async {
    _window(tester, const Size(1920, 1080));
    final tmdb = _PagedTmdbService();
    await _pumpExplore(tester, tmdb);

    expect(find.text('movies'), findsOneWidget);
    for (final label in [
      'Streaming services',
      'Netflix',
      'Top rated',
      'Action',
      'Heists',
      '90s',
      'Before 1960',
      'South Korea',
      'KR',
    ]) {
      expect(find.text(label, skipOffstage: false), findsOneWidget);
    }
    expect(tmdb.requestedPages, isEmpty);
    expect(find.byType(ExploreResultCard), findsNothing);
  });

  testWidgets('a button opens its list; Back returns to the wall, on that '
      'button', (tester) async {
    _window(tester, const Size(1600, 1000));
    final tmdb = _PagedTmdbService();
    await _pumpExplore(tester, tmdb);

    await tabTo(tester, find.text('Netflix'));
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await _settle(tester);

    expect(find.text('on Netflix'), findsOneWidget);
    expect(find.byType(ExploreResultCard), findsWidgets);
    expect(isFocused(find.text('Movies')), isTrue);

    await _back(tester);

    expect(find.byType(ExploreListScreen), findsNothing);
    expect(find.text('Streaming services'), findsOneWidget);
    expect(isFocused(find.text('Netflix')), isTrue);
  });

  testWidgets('each button starts a list with only its choice', (tester) async {
    _window(tester, const Size(1600, 1000));
    final tmdb = _PagedTmdbService();
    final container = _container(tmdb);
    addTearDown(container.dispose);
    container.read(exploreFiltersProvider.notifier).toggleService(8);
    await _pumpExplore(tester, tmdb, container: container);

    final year = DateTime.now().year;
    for (final (label, choices) in [
      ('Top rated', ExploreFilters.forCategory(ExploreCategory.topRated, year)),
      ('Action', const ExploreFilters(genres: [28])),
      ('Heists', const ExploreFilters(themes: [ExploreTheme.heists])),
      ('90s', const ExploreFilters(fromYear: 1990, toYear: 1999)),
      ('Before 1960', const ExploreFilters(toYear: 1959)),
      ('South Korea', const ExploreFilters(countries: ['KR'])),
    ]) {
      await _press(tester, label);
      expect(find.byType(ExploreListScreen), findsOneWidget, reason: label);
      expect(container.read(exploreFiltersProvider), choices, reason: label);
      await _back(tester);
    }
  });

  testWidgets("the heading's word switches the wall to series, and to the "
      'people', (tester) async {
    _window(tester, const Size(1600, 1000));
    final tmdb = _PagedTmdbService();
    await _pumpExplore(tester, tmdb);
    expect(find.text('Soap', skipOffstage: false), findsNothing);

    await tester.tap(find.text('movies'));
    await _settle(tester);
    await tester.tap(find.text('Series'));
    await _settle(tester);

    expect(find.text('series'), findsOneWidget);
    expect(find.text('Soap', skipOffstage: false), findsOneWidget);

    await tester.tap(find.text('series'));
    await _settle(tester);
    await tester.tap(find.text('People'));
    await _settle(tester);

    expect(find.text('people'), findsOneWidget);
    expect(find.text('Streaming services'), findsNothing);
    expect(find.text('Person 1'), findsOneWidget);
  });

  testWidgets("the wall's More filters opens the list of every film with "
      'the More filters sheet', (tester) async {
    _window(tester, const Size(1600, 1000));
    final tmdb = _PagedTmdbService();
    final container = _container(tmdb);
    addTearDown(container.dispose);
    container.read(exploreFiltersProvider.notifier).toggleService(8);
    await _pumpExplore(tester, tmdb, container: container);

    await tester.tap(find.text('More filters'));
    await _settle(tester);

    expect(find.byType(ExploreListScreen), findsOneWidget);
    expect(find.byType(ExploreMoreFiltersSheet), findsOneWidget);
    expect(container.read(exploreFiltersProvider), const ExploreFilters());
  });

  testWidgets('Surprise me opens the page of a title of the kind in the '
      'heading; Back returns to the button', (tester) async {
    _window(tester, const Size(1600, 1000));
    await _pumpExplore(tester, _PagedTmdbService());

    for (final (word, kind) in [('movies', 'movie'), ('series', 'tv')]) {
      if (kind == 'tv') {
        await tester.tap(find.text('movies'));
        await _settle(tester);
        await tester.tap(find.text('Series'));
        await _settle(tester);
      }
      expect(find.text(word), findsOneWidget);

      await tabTo(tester, find.text('Surprise me'), max: 60);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await _settle(tester);

      final page = find.byType(MediaDetailsScreen);
      final screen = tester.widget<MediaDetailsScreen>(page);
      expect((screen.mediaId, screen.mediaType), ('7', kind));

      Navigator.of(tester.element(page)).pop();
      await _settle(tester);
      expect(page, findsNothing);
      expect(isFocused(find.text('Surprise me')), isTrue);

      if (kind == 'movie') {
        // The fake knows one film: it came up already, so nothing opens.
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await _settle(tester);
        expect(page, findsNothing);
      }
    }
  });

  testWidgets('Surprise me spins while it picks, and never opens over a list '
      'opened meanwhile', (tester) async {
    _window(tester, const Size(1600, 1000));
    final tmdb = _PagedTmdbService()..surpriseGate = Completer();
    await _pumpExplore(tester, tmdb);
    final spinner = find.descendant(
      of: find.widgetWithText(HeadingButton, 'Surprise me'),
      matching: find.byType(CircularProgressIndicator),
    );
    expect(spinner, findsNothing);

    await tester.tap(find.text('Surprise me'));
    await tester.pump();
    expect(spinner, findsOneWidget);

    await _press(tester, 'Netflix');
    tmdb.surpriseGate!.complete();
    await _settle(tester);

    expect(find.byType(MediaDetailsScreen), findsNothing);
    expect(find.byType(ExploreListScreen), findsOneWidget);
    await _back(tester);
    expect(spinner, findsNothing);
  });

  testWidgets('the remote goes from the heading to Surprise me, then More '
      'filters', (tester) async {
    _window(tester, const Size(1920, 1080));
    await _pumpExplore(tester, _PagedTmdbService());
    await tabTo(tester, find.text('movies'));

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(isFocused(find.text('Surprise me')), isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(isFocused(find.text('More filters')), isTrue);
  });

  testWidgets('the people have no Surprise me', (tester) async {
    _window(tester, const Size(1600, 1000));
    await _pumpExplore(tester, _PagedTmdbService());

    await tester.tap(find.text('movies'));
    await _settle(tester);
    await tester.tap(find.text('People'));
    await _settle(tester);

    expect(find.text('Person 1'), findsOneWidget);
    expect(find.text('Surprise me'), findsNothing);
  });

  testWidgets('phone: Surprise me and More filters share a row, in English '
      'and Italian', (tester) async {
    _window(tester, const Size(360, 800));
    for (final (locale, surprise, filters) in [
      (const Locale('en'), 'Surprise me', 'More filters'),
      (const Locale('it'), 'Sorprendimi', 'Altri filtri'),
    ]) {
      await _pumpExplore(tester, _PagedTmdbService(), locale: locale);
      expect(
        tester.getRect(find.text(filters)).top,
        tester.getRect(find.text(surprise)).top,
      );
    }
  });

  testWidgets(
    'phone: two pictures a row, More filters under the heading; TV: six '
    'a row',
    (tester) async {
      _window(tester, const Size(360, 800));
      final tmdb = _PagedTmdbService();
      await _pumpExplore(tester, tmdb);

      Rect rectOf(String label) =>
          tester.getRect(find.text(label, skipOffstage: false));
      // Action, Comedy, Thriller: the third starts the second row.
      expect(rectOf('Comedy').top, rectOf('Action').top);
      expect(rectOf('Thriller').top, greaterThan(rectOf('Action').bottom));
      expect(rectOf('Thriller').left, rectOf('Action').left);
      expect(rectOf('More filters').top, greaterThan(rectOf('movies').bottom));

      _window(tester, const Size(1920, 1080));
      await _settle(tester);
      // The sixth closes the first row; Drama, the seventh, starts the next.
      expect(rectOf('Sci-Fi').top, rectOf('Action').top);
      expect(rectOf('Drama').left, rectOf('Action').left);
      expect(rectOf('Drama').top, greaterThan(rectOf('Action').bottom));
      expect(rectOf('More filters').top, lessThan(rectOf('movies').bottom));
    },
  );

  testWidgets('phone: the decades two a row, so "Before 1960" fits', (
    tester,
  ) async {
    _window(tester, const Size(360, 800));
    await _pumpExplore(tester, _PagedTmdbService());

    Rect rectOf(String label) => tester.getRect(
      find.ancestor(
        of: find.text(label, skipOffstage: false),
        matching: find.byType(ExploreTextTile),
      ),
    );
    expect(rectOf('60s').top, rectOf('Before 1960').top);
    expect(rectOf('70s').top, greaterThan(rectOf('Before 1960').bottom));
    expect(rectOf('70s').left, rectOf('Before 1960').left);
  });

  testWidgets('phone list: Back and More filters on one row, the heading '
      'under them, three cards a row', (tester) async {
    _window(tester, const Size(360, 800));
    await _pumpExplore(tester, _PagedTmdbService());
    await _press(tester, 'Netflix');

    final back = tester.getRect(find.byType(AppBackButton));
    final filters = tester.getRect(find.byType(FiltersButton));
    final heading = tester.getRect(find.text('Movies'));
    expect(filters.center.dy, closeTo(back.center.dy, 1));
    expect(filters.left, greaterThan(back.right));
    expect(heading.top, greaterThan(back.bottom));
    expect(heading.left, closeTo(back.left, 1));

    Rect cardOf(String title) => tester.getRect(find.text(title));
    expect(cardOf('Movie 1-2').top, cardOf('Movie 1-0').top);
    expect(cardOf('Movie 1-3').top, greaterThan(cardOf('Movie 1-0').bottom));
    expect(cardOf('Movie 1-3').left, cardOf('Movie 1-0').left);
  });

  testWidgets('a service fills its tenth of the row; a category is as wide '
      'as its name', (tester) async {
    _window(tester, const Size(1920, 1080));
    final tmdb = _PagedTmdbService();
    await _pumpExplore(tester, tmdb);

    final service = find.ancestor(
      of: find.text('Netflix'),
      matching: find.byType(ExploreServiceTile),
    );
    final grid = find.ancestor(
      of: service,
      matching: find.byType(ExploreTileGrid),
    );
    final gridWidth = tester.getSize(grid).width;
    // Ten a row, 12 apart.
    expect(
      tester.getSize(service).width,
      closeTo((gridWidth - 9 * 12) / 10, 1),
    );

    final category = find.ancestor(
      of: find.text('Top rated'),
      matching: find.byType(ExploreTextTile),
    );
    expect(tester.getSize(category).width, lessThan(gridWidth / 4));
  });

  testWidgets('the list: the heading says the choices; a word opens the '
      'words sheet at it, the + at the first word not chosen', (tester) async {
    _window(tester, const Size(1600, 1000));
    final tmdb = _PagedTmdbService();
    await _pumpExplore(tester, tmdb);

    await _press(tester, 'Heists');
    expect(find.text('Movies'), findsOneWidget);

    await tester.tap(find.text('about heists'));
    await _settle(tester);
    expect(find.byType(ExploreWordsSheet), findsOneWidget);
    expect(isFocused(find.text('Theme')), isTrue);
    expect(find.text('Show 200 movies'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await _settle(tester);
    expect(find.byType(ExploreWordsSheet), findsNothing);

    await tester.tap(find.byTooltip('Add a word'));
    await _settle(tester);
    expect(isFocused(find.text('What')), isTrue);
  });

  testWidgets("the list's More filters says how many of its filters are "
      'changed', (tester) async {
    _window(tester, const Size(1600, 1000));
    final tmdb = _PagedTmdbService();
    await _pumpExplore(tester, tmdb);
    await _press(tester, 'Heists');
    Finder badge(String count) => find.descendant(
      of: find.byType(FiltersButton),
      matching: find.text(count),
    );
    expect(badge('0'), findsNothing);

    await tester.tap(find.text('More filters'));
    await _settle(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await _settle(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await _settle(tester);

    expect(find.byType(ExploreMoreFiltersSheet), findsNothing);
    expect(badge('2'), findsOneWidget);
  });

  testWidgets('on a big window, the list loads pages by itself until the '
      'grid scrolls', (tester) async {
    _window(tester, const Size(2560, 1440));
    final tmdb = _PagedTmdbService();
    await _pumpExplore(tester, tmdb);
    await _press(tester, 'Netflix');

    // The first page alone is one row: it fits without a scrollbar.
    expect(tmdb.requestedPages.length, greaterThan(1));
    expect(tmdb.requestedPages, [
      for (var p = 1; p <= tmdb.requestedPages.length; p++) p,
    ]);
    final position = tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(ExploreListScreen),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position;
    expect(position.maxScrollExtent, greaterThan(0));
    // It stops once the grid scrolls: not every page.
    expect(tmdb.requestedPages.length, lessThan(10));
    expect(find.byType(ExploreResultCard), findsWidgets);
  });

  testWidgets('a list that fails to load shows the error card, and Retry '
      'loads the grid', (tester) async {
    _window(tester, const Size(1600, 1000));
    final tmdb = _OfflineTmdbService();
    await _pumpExplore(tester, tmdb);
    await _press(tester, 'Netflix');

    expect(find.byType(ErrorCard), findsOneWidget);
    expect(find.byType(ExploreResultCard), findsNothing);

    tmdb.isOnline = true;
    await tester.tap(find.text('Retry'));
    await _settle(tester);

    expect(find.byType(ErrorCard), findsNothing);
    expect(find.byType(ExploreResultCard), findsWidgets);
  });

  // Up and Down stuttered: every frame of a scroll built every card again.
  testWidgets('scrolling the list builds no card on screen again', (
    tester,
  ) async {
    _window(tester, const Size(1200, 900));
    await _pumpExplore(tester, _PagedTmdbService());
    await _press(tester, 'Netflix');
    final before = tester
        .widgetList<ExploreResultCard>(find.byType(ExploreResultCard))
        .first;

    tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(ExploreListScreen),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position
        .jumpTo(40);
    await tester.pump();

    final after = tester
        .widgetList<ExploreResultCard>(find.byType(ExploreResultCard))
        .firstWhere((card) => identical(card.result, before.result));
    expect(identical(after, before), isTrue);
  });
}
