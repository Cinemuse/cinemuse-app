import 'package:cinemuse_app/core/application/l10n_provider.dart';
import 'package:cinemuse_app/core/application/provider_retry.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/features/explore/application/explore_providers.dart';
import 'package:cinemuse_app/features/explore/application/explore_sentence.dart';
import 'package:cinemuse_app/features/explore/domain/explore_filters.dart';
import 'package:cinemuse_app/features/explore/domain/explore_type.dart';
import 'package:cinemuse_app/features/explore/presentation/widgets/explore_wall_tiles.dart';
import 'package:cinemuse_app/features/explore/presentation/widgets/explore_words_sheet.dart';
import 'package:cinemuse_app/features/media/data/tmdb_service.dart';
import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/media/domain/search_result.dart';
import 'package:cinemuse_app/features/media/domain/watch_provider.dart';
import 'package:cinemuse_app/features/settings/application/watch_region_providers.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/l10n/app_localizations_en.dart';
import 'package:cinemuse_app/l10n/app_localizations_it.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/app_font.dart';
import '../../../../helpers/focus_helpers.dart';

/// Finds 1,240 films or 310 series, and nothing for Indian films about a
/// theme.
class _CountingTmdbService extends TmdbService {
  _CountingTmdbService() : super(Dio(), 'en-US', () async => 'test-key');

  @override
  Future<List<WatchProvider>> getWatchProviders(
    String type,
    String region,
  ) async => const [
    WatchProvider(id: 8, name: 'Netflix'),
    WatchProvider(id: 119, name: 'Prime Video'),
  ];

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
    final nothing = anyCountries.contains('IN') && anyKeywords.isNotEmpty;
    return (
      results: <MediaItem>[],
      totalPages: 1,
      totalResults: nothing ? 0 : (type == 'tv' ? 310 : 1240),
    );
  }
}

ProviderContainer _container() => ProviderContainer(
  retry: noProviderRetry,
  overrides: [
    tmdbServiceProvider.overrideWithValue(_CountingTmdbService()),
    localizationsProvider.overrideWithValue(AppLocalizationsEn()),
    watchRegionProvider.overrideWithValue('IT'),
  ],
);

void _window(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Opens the sheet at [word] over an empty page.
Future<void> _open(
  WidgetTester tester,
  ProviderContainer container,
  ExploreWord word, {
  Locale? locale,
}) async {
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.darkTheme,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showExploreWordsSheet(context, word),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await _settle(tester);
}

/// The sentence on top of the sheet: the only text there made of pieces.
Finder _sentence(String text) => find.descendant(
  of: find.byType(ExploreWordsSheet),
  matching: find.byWidgetPredicate(
    (w) => w is Text && w.textSpan?.toPlainText() == text,
  ),
);

Future<void> _key(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await _settle(tester);
}

void main() {
  late ProviderContainer container;

  setUpAll(loadAppFont);
  setUp(() => container = _container());
  tearDown(() => container.dispose());

  testWidgets('TV: opens at the word pressed; a press changes the sentence '
      'and the count, and a mix that finds nothing says so', (tester) async {
    _window(tester, const Size(1600, 1000));
    await _open(tester, container, ExploreWord.theme);

    expect(isFocused(find.text('Theme')), isTrue);
    expect(find.text('Heists'), findsOneWidget);
    // Only the word with the focus shows its buttons.
    expect(find.text('South Korea'), findsNothing);
    expect(find.text('Show 1,240 movies'), findsOneWidget);
    expect(_sentence('Movies'), findsOneWidget);

    await tester.tap(find.text('Heists'));
    await _settle(tester);

    expect(_sentence('Movies about heists'), findsOneWidget);
    // The word's own line on the left says it too.
    expect(find.text('about heists'), findsOneWidget);

    await tester.tap(find.text('Country'));
    await _settle(tester);
    await tester.tap(find.text('India'));
    await _settle(tester);

    expect(container.read(exploreFiltersProvider).countries, ['IN']);
    expect(find.text('Nothing found'), findsOneWidget);
    expect(find.textContaining('Show'), findsNothing);
    final button = tester.widget<ElevatedButton>(
      find.ancestor(
        of: find.text('Nothing found'),
        matching: find.byType(ElevatedButton),
      ),
    );
    expect(button.onPressed, isNull);
    final style = tester.widget<Text>(find.text('Nothing found')).style;
    expect(style?.color, AppTheme.warning);

    // Pressed again, a button is un-picked.
    await tester.tap(find.text('India'));
    await _settle(tester);
    expect(find.text('Show 1,240 movies'), findsOneWidget);
  });

  testWidgets('TV, the arrows: up and down go through the words, showing '
      "each one's buttons; right goes into them, left from the first "
      'column back to the word', (tester) async {
    _window(tester, const Size(1600, 1000));
    await _open(tester, container, ExploreWord.what);
    expect(isFocused(find.text('What')), isTrue);
    expect(find.text('Action'), findsOneWidget);

    await _key(tester, LogicalKeyboardKey.arrowDown);
    expect(isFocused(find.text('Country')), isTrue);
    expect(find.text('South Korea'), findsOneWidget);
    expect(find.text('Action'), findsNothing);

    await _key(tester, LogicalKeyboardKey.arrowRight);
    expect(isFocused(find.text('Italy')), isTrue);
    await _key(tester, LogicalKeyboardKey.arrowRight);
    expect(isFocused(find.text('USA')), isTrue);
    await _key(tester, LogicalKeyboardKey.arrowLeft);
    expect(isFocused(find.text('Italy')), isTrue);

    // Down a row, still the first column: left goes back to "Country",
    // not to the word level with the button.
    await _key(tester, LogicalKeyboardKey.arrowDown);
    expect(isFocused(find.text('Germany')), isTrue);
    await _key(tester, LogicalKeyboardKey.arrowLeft);
    expect(isFocused(find.text('Country')), isTrue);
    expect(find.text('South Korea'), findsOneWidget);

    await _key(tester, LogicalKeyboardKey.arrowUp);
    expect(isFocused(find.text('What')), isTrue);
  });

  testWidgets('"What" switches films and series', (tester) async {
    _window(tester, const Size(1600, 1000));
    await _open(tester, container, ExploreWord.what);
    expect(find.text('Soap'), findsNothing);

    await tester.tap(find.text('Series'));
    await _settle(tester);

    expect(container.read(exploreMediaTypeProvider), ExploreType.tv);
    expect(find.text('Soap'), findsOneWidget);
    expect(find.text('Show 310 series'), findsOneWidget);
    expect(_sentence('Series'), findsOneWidget);
  });

  testWidgets('"When": a decade, then the From list', (tester) async {
    _window(tester, const Size(1600, 1000));
    await _open(tester, container, ExploreWord.when);

    await tester.tap(find.text('90s'));
    await _settle(tester);
    expect(_sentence('Movies from the 1990s'), findsOneWidget);

    await tester.tap(find.text('From'));
    await _settle(tester);
    expect(find.text('Any'), findsWidgets);
    await tester.ensureVisible(find.text('1995'));
    await _settle(tester);
    await tester.tap(find.text('1995'));
    await _settle(tester);

    final filters = container.read(exploreFiltersProvider);
    expect((filters.fromYear, filters.toYear), (1995, 1999));
    expect(_sentence('Movies from 1995 to 1999'), findsOneWidget);
  });

  testWidgets('phone: every word in one scrolling sheet, opened at the word '
      'pressed', (tester) async {
    _window(tester, const Size(360, 800));
    await _open(tester, container, ExploreWord.when);

    for (final title in ['What', 'Country', 'Theme', 'Service', 'When']) {
      expect(find.text(title, skipOffstage: false), findsOneWidget);
    }
    final position = tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(ExploreWordsSheet),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position;
    expect(position.pixels, greaterThan(0));
    expect(tester.getRect(find.text('90s')).bottom, lessThan(800));
    expect(find.text('Show 1,240 movies'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('phone: the decades two a row, their Italian names whole, '
      'picked or not', (tester) async {
    _window(tester, const Size(360, 800));
    await _open(
      tester,
      container,
      ExploreWord.when,
      locale: const Locale('it'),
    );

    Finder tileOf(String label) => find.ancestor(
      of: find.text(label, skipOffstage: false),
      matching: find.byType(ExploreTextTile, skipOffstage: false),
    );
    final first = tester.getRect(tileOf('Prima del 1960'));
    expect(tester.getRect(tileOf("Anni '60")).top, first.top);
    expect(tester.getRect(tileOf("Anni '70")).top, greaterThan(first.bottom));
    expect(tester.getRect(tileOf("Anni '70")).left, first.left);

    for (final decade in [null, ...ExploreChoices.decades]) {
      final label = decade == null
          ? 'Prima del 1960'
          : AppLocalizationsIt().exploreDecadeName('$decade');
      bool isCut() => tester
          .renderObject<RenderParagraph>(find.text(label, skipOffstage: false))
          .didExceedMaxLines;
      expect(isCut(), isFalse, reason: label);
      container.read(exploreFiltersProvider.notifier).toggleDecade(decade);
      await _settle(tester);
      expect(isCut(), isFalse, reason: '$label, picked');
    }
  });

  testWidgets('a pick from the phone sheet updates the sentence', (
    tester,
  ) async {
    _window(tester, const Size(360, 800));
    container.read(exploreFiltersProvider.notifier).toggleService(8);
    await _open(tester, container, ExploreWord.service);

    expect(_sentence('Movies on Netflix'), findsOneWidget);
    await tester.tap(find.text('Prime Video'));
    await _settle(tester);

    expect(_sentence('Movies on Netflix or Prime Video'), findsOneWidget);
    expect(container.read(exploreFiltersProvider).services, [8, 119]);
  });

  testWidgets('every word fits on the sideways phone, the tablet, the '
      'smallest window and the TV, in Italian', (tester) async {
    container.dispose();
    container = ProviderContainer(
      retry: noProviderRetry,
      overrides: [
        tmdbServiceProvider.overrideWithValue(_CountingTmdbService()),
        localizationsProvider.overrideWithValue(AppLocalizationsIt()),
        watchRegionProvider.overrideWithValue('IT'),
      ],
    );
    for (final (size, ratio) in [
      (const Size(800, 360), 1.0),
      (const Size(800, 1280), 1.0),
      (const Size(900, 600), 1.0),
      (const Size(1920, 1080), 2.0),
    ]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = ratio;
      for (final word in ExploreWord.values) {
        await _open(tester, container, word, locale: const Locale('it'));
        expect(tester.takeException(), isNull, reason: '$size $word');
        Navigator.of(tester.element(find.byType(ExploreWordsSheet))).pop();
        await _settle(tester);
      }
    }
    addTearDown(tester.view.reset);
  });
}
