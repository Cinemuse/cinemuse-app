import 'package:cinemuse_app/core/application/l10n_provider.dart';
import 'package:cinemuse_app/core/application/provider_retry.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/features/explore/application/explore_providers.dart';
import 'package:cinemuse_app/features/explore/domain/explore_filters.dart';
import 'package:cinemuse_app/features/explore/presentation/widgets/explore_more_filters_sheet.dart';
import 'package:cinemuse_app/features/media/data/tmdb_service.dart';
import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/media/domain/search_result.dart';
import 'package:cinemuse_app/features/media/domain/watch_provider.dart';
import 'package:cinemuse_app/features/settings/application/watch_region_providers.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/l10n/app_localizations_en.dart';
import 'package:cinemuse_app/shared/widgets/setting_choice.dart';
import 'package:cinemuse_app/shared/widgets/settings_widgets.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/app_font.dart';
import '../../../../helpers/focus_helpers.dart';

/// Finds 1,240 films whatever is asked.
class _CountingTmdbService extends TmdbService {
  _CountingTmdbService() : super(Dio(), 'en-US', () async => 'test-key');

  @override
  Future<List<WatchProvider>> getWatchProviders(
    String type,
    String region,
  ) async => const [];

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
  }) async => (results: <MediaItem>[], totalPages: 1, totalResults: 1240);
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

/// Opens the sheet over an empty page.
Future<void> _open(
  WidgetTester tester,
  ProviderContainer container, {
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
              onPressed: () => showExploreMoreFiltersSheet(context),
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

Future<void> _key(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await _settle(tester);
}

/// The row named [label]'s arrow ("Previous" or "Next").
Finder _arrow(String label, String tooltip) => find.descendant(
  of: find.ancestor(of: find.text(label), matching: find.byType(SettingsTile)),
  matching: find.byTooltip(tooltip),
);

void main() {
  late ProviderContainer container;

  setUpAll(loadAppFont);
  setUp(() => container = _container());
  tearDown(() => container.dispose());

  testWidgets('TV: the focus starts on Order; left and right change the '
      'value, up and down go from row to row, OK moves on and comes round', (
    tester,
  ) async {
    _window(tester, const Size(1600, 1000));
    await _open(tester, container);
    ExploreFilters values() => container.read(exploreFiltersProvider);

    expect(isFocused(find.text('Order')), isTrue);
    expect(find.text('Most popular'), findsOneWidget);
    expect(find.text('Show 1,240 movies'), findsOneWidget);
    // Up from the first row reaches the button on top (Clear is off).
    await _key(tester, LogicalKeyboardKey.arrowUp);
    expect(isFocused(find.text('Show 1,240 movies')), isTrue);
    await _key(tester, LogicalKeyboardKey.arrowDown);
    expect(isFocused(find.text('Order')), isTrue);

    await _key(tester, LogicalKeyboardKey.arrowRight);
    expect(find.text('Highest rated'), findsOneWidget);
    expect(values().order, ExploreOrder.topRated);
    await _key(tester, LogicalKeyboardKey.arrowLeft);
    // At the first value, left stays on the row.
    await _key(tester, LogicalKeyboardKey.arrowLeft);
    expect(values().order, ExploreOrder.popular);
    expect(isFocused(find.text('Order')), isTrue);

    await _key(tester, LogicalKeyboardKey.arrowDown);
    expect(isFocused(find.text('Rating at least')), isTrue);
    await _key(tester, LogicalKeyboardKey.arrowRight);
    await _key(tester, LogicalKeyboardKey.arrowRight);
    expect(find.text('6+'), findsOneWidget);
    expect(values().minRating, 6);

    await _key(tester, LogicalKeyboardKey.arrowDown);
    expect(isFocused(find.text('Length')), isTrue);
    for (final shown in ['Under 90 min', '90 min – 2 h', 'Over 2 h']) {
      await _key(tester, LogicalKeyboardKey.enter);
      expect(find.text(shown), findsOneWidget);
    }
    await _key(tester, LogicalKeyboardKey.enter);
    expect(values().length, ExploreLength.any);

    await _key(tester, LogicalKeyboardKey.arrowDown);
    expect(isFocused(find.text('Number of votes')), isTrue);
    for (var i = 0; i < 4; i++) {
      await _key(tester, LogicalKeyboardKey.arrowRight);
    }
    // At the last value, right stays on the row.
    expect(find.text('10,000+'), findsOneWidget);
    expect(isFocused(find.text('Number of votes')), isTrue);

    await _key(tester, LogicalKeyboardKey.arrowDown);
    expect(isFocused(find.text('Original language')), isTrue);
  });

  testWidgets('phone: the arrows change the value and fade at the ends', (
    tester,
  ) async {
    _window(tester, const Size(360, 800));
    await _open(tester, container);

    expect(find.text('100+'), findsOneWidget);
    await tester.tap(_arrow('Number of votes', 'Next'));
    await _settle(tester);
    expect(container.read(exploreFiltersProvider).minVotes, 1000);
    expect(find.text('1,000+'), findsOneWidget);

    await tester.tap(_arrow('Number of votes', 'Previous'));
    await _settle(tester);
    await tester.tap(_arrow('Number of votes', 'Previous'));
    await _settle(tester);
    expect(container.read(exploreFiltersProvider).minVotes, 0);
    final previous = tester.widget<IconButton>(
      find.ancestor(
        of: _arrow('Number of votes', 'Previous'),
        matching: find.byType(IconButton),
      ),
    );
    expect(previous.onPressed, isNull);
    expect(find.text('Show 1,240 movies'), findsOneWidget);
  });

  testWidgets('phone: nothing spills over in Italian', (tester) async {
    _window(tester, const Size(360, 800));
    container
        .read(exploreFiltersProvider.notifier)
        .setLength(ExploreLength.from90To120);
    await _open(tester, container, locale: const Locale('it'));
    expect(find.text('90 min – 2 ore'), findsOneWidget);
    expect(find.text('Numero di voti'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Original language opens its list: Any, the common ones, then '
      'the rest A to Z; a pick closes it', (tester) async {
    _window(tester, const Size(1600, 1000));
    await _open(tester, container);

    await tester.tap(find.text('Original language'));
    await _settle(tester);

    double top(String name) => tester.getTopLeft(find.text(name)).dy;
    final order = [
      'English', 'Italian', 'Japanese', 'Korean', 'French', 'Spanish', //
      'Chinese', 'Danish',
    ];
    for (var i = 1; i < order.length; i++) {
      expect(top(order[i]), greaterThan(top(order[i - 1])), reason: order[i]);
    }
    final row = tester.widget<SettingsChoiceTile<String?>>(
      find.byType(SettingsChoiceTile<String?>),
    );
    expect(row.choices.first.label, 'Any');
    expect(row.choices[1].label, 'English');

    await tester.tap(find.text('Korean'));
    await _settle(tester);

    expect(container.read(exploreFiltersProvider).language, 'ko');
    expect(find.text('Japanese'), findsNothing);
    expect(find.text('Korean'), findsOneWidget);
  });

  testWidgets("Clear puts More filters back and keeps the sentence's words; "
      'with nothing changed it is off', (tester) async {
    _window(tester, const Size(1600, 1000));
    final notifier = container.read(exploreFiltersProvider.notifier);
    notifier.toggleGenre(28);
    await _open(tester, container);

    TextButton clear() => tester.widget<TextButton>(
      find.ancestor(of: find.text('Clear'), matching: find.byType(TextButton)),
    );
    expect(clear().onPressed, isNull);

    notifier.setMinRating(7);
    notifier.setLanguage('ko');
    await _settle(tester);
    await tester.tap(find.text('Clear'));
    await _settle(tester);

    expect(
      container.read(exploreFiltersProvider),
      const ExploreFilters(genres: [28]),
    );
    // Rating, length and the language row.
    expect(find.text('Any'), findsNWidgets(3));
  });
}
