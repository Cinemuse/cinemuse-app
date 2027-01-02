import 'package:cinemuse_app/core/application/l10n_provider.dart';
import 'package:cinemuse_app/core/application/provider_retry.dart';
import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/features/media/application/person_providers.dart';
import 'package:cinemuse_app/features/media/application/watch_history_store.dart';
import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/media/domain/person.dart';
import 'package:cinemuse_app/features/media/domain/watch_history.dart';
import 'package:cinemuse_app/features/media/presentation/person_details_screen.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/l10n/app_localizations_it.dart';
import 'package:cinemuse_app/shared/widgets/card_title_row.dart';
import 'package:cinemuse_app/shared/widgets/focus_ring.dart';
import 'package:cinemuse_app/shared/widgets/media_card.dart';
import 'package:cinemuse_app/shared/widgets/reading_sheet.dart';
import 'package:cinemuse_app/shared/widgets/setting_choice.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/focus_helpers.dart';

PersonCredit film(int id, [Map<String, dynamic> more = const {}]) =>
    PersonCredit.fromTmdbMap({
      'id': id,
      'media_type': 'movie',
      'title': 'Movie $id',
      'release_date': '${1970 + id}-01-01',
      'vote_count': 1000 - id,
      ...more,
    });

void main() {
  setUpAll(initializeDateFormatting);

  Future<void> open(
    WidgetTester tester, {
    PersonDetails person = const PersonDetails(id: 1, name: 'Someone'),
    Future<PersonDetails> Function()? load,
    Map<String, WatchHistory> history = const {},
    Locale locale = const Locale('en'),
    Size size = const Size(1280, 3000),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        retry: noProviderRetry,
        overrides: [
          personDetailsProvider.overrideWith(
            (ref, id) => load?.call() ?? Future.value(person),
          ),
          watchHistoryStoreProvider.overrideWith(
            (ref) => Stream.value(history),
          ),
          localizationsProvider.overrideWithValue(
            lookupAppLocalizations(locale),
          ),
        ],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const PersonDetailsScreen(personId: 1),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  // The birthday was shown as TMDB's raw "1974-03-12" in every language.
  testWidgets('birthday is a date in the app language', (tester) async {
    const person = PersonDetails(
      id: 1,
      name: 'Someone',
      birthday: '1930-05-31',
      deathday: '2000-05-31',
    );
    await open(tester, person: person, locale: const Locale('it'));
    expect(find.text('31 mag 1930 – 31 mag 2000 (70 anni)'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await open(tester, person: person);
    expect(find.text('May 31, 1930 – May 31, 2000 (aged 70)'), findsOneWidget);
  });

  testWidgets('a failed load says why in the app language, and Retry, which '
      'has the focus, loads the person', (tester) async {
    var loads = 0;
    await open(
      tester,
      locale: const Locale('it'),
      load: () async => loads++ == 0
          ? throw const NetworkFailure('SocketException: host lookup')
          : const PersonDetails(id: 1, name: 'Someone'),
    );
    final l10n = AppLocalizationsIt();
    expect(find.text(l10n.failureNetwork), findsOneWidget);
    expect(find.textContaining('SocketException'), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('Someone'), findsOneWidget);
  });

  testWidgets('a person with no name is "Sconosciuto" in Italian', (
    tester,
  ) async {
    await open(
      tester,
      person: const PersonDetails(id: 1, name: ''),
      locale: const Locale('it'),
    );
    expect(find.text('Sconosciuto'), findsOneWidget);
  });

  testWidgets('a movie and a show with the same id: two titles, only the '
      'watched one seen', (tester) async {
    final watched = WatchHistory(
      userId: 'user-a',
      tmdbId: 1399,
      mediaType: MediaKind.tv,
      status: WatchStatus.completed,
      progressSeconds: 0,
      lastWatchedAt: DateTime.utc(2026, 10, 1),
    );
    await open(
      tester,
      person: PersonDetails(
        id: 1,
        name: 'Someone',
        cast: [
          film(1399, {'title': 'A Movie', 'release_date': '2020-01-01'}),
          film(1399, {
            'media_type': 'tv',
            'name': 'A Show',
            'release_date': '2011-04-17',
            'character': 'The King',
          }),
        ],
      ),
      history: {watched.titleKey: watched},
    );

    expect(find.text('Seen 1 of 2 · Acting'), findsOneWidget);
    expect(find.text('Acting · 2 titles'), findsOneWidget);
    // What they did is under the poster in the filmography.
    expect(find.text('The King'), findsOneWidget);
  });

  testWidgets('the Filters sheet: the role changes the list, its heading and '
      'the bar; Clear puts them back', (tester) async {
    await open(
      tester,
      size: const Size(360, 3000),
      person: PersonDetails(
        id: 1,
        name: 'Someone',
        knownForDepartment: 'Acting',
        cast: [
          film(1, {'order': 0}),
          film(2, {'order': 0}),
          film(3, {'order': 40}),
        ],
        crew: [
          film(4, {'department': 'Directing', 'job': 'Director'}),
        ],
      ),
    );
    expect(find.text('Acting · 2 titles'), findsOneWidget);

    await tester.tap(find.text('Filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Role'));
    await tester.pumpAndSettle();
    expect(find.text('Small parts (1)'), findsOneWidget);
    await tester.tap(find.text('Directing (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show 1 title'));
    await tester.pumpAndSettle();

    expect(find.text('Directing · 1 title'), findsOneWidget);
    expect(find.text('Seen 0 of 1 · Directing'), findsOneWidget);
    expect(find.text('Movie 4'), findsOneWidget);
    expect(find.text('Director'), findsOneWidget);

    await tester.tap(find.text('Filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show 2 titles'));
    await tester.pumpAndSettle();
    expect(find.text('Acting · 2 titles'), findsOneWidget);
  });

  group('with the remote', () {
    final biography = 'A long story. ' * 80;
    PersonDetails person({String? biography}) => PersonDetails(
      id: 1,
      name: 'Someone',
      biography: biography,
      cast: [for (var i = 1; i <= 30; i++) film(i)],
    );
    Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }

    ScrollPosition page(WidgetTester tester) =>
        tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    final filters = find.text('Filters');

    Future<void> openOnTv(WidgetTester tester, {String? biography}) async {
      FocusRing.debugWatchKeys();
      await open(
        tester,
        person: person(biography: biography),
        size: const Size(960, 540),
      );
    }

    testWidgets('down from the biography reaches the links, known for, the '
        'Filters button and the filmography; up goes back to the very top', (
      tester,
    ) async {
      await openOnTv(tester, biography: biography);
      expect(isFocused(find.text('Read more')), isTrue);

      await press(tester, LogicalKeyboardKey.arrowDown);
      expect(isFocused(find.text('TMDB')), isTrue);
      await press(tester, LogicalKeyboardKey.arrowDown);
      expect(isFocused(find.text('Movie 1')), isTrue);
      await press(tester, LogicalKeyboardKey.arrowDown);
      expect(isFocused(filters), isTrue);
      for (var row = 0; row < 4; row++) {
        await press(tester, LogicalKeyboardKey.arrowDown);
        expect(isFocused(find.byType(CardTitleRow)), isTrue);
      }
      expect(page(tester).pixels, greaterThan(1500));

      for (var row = 0; row < 4; row++) {
        expect(isFocused(filters), isFalse);
        await press(tester, LogicalKeyboardKey.arrowUp);
      }
      expect(isFocused(filters), isTrue);
      for (var i = 0; i < 3; i++) {
        await press(tester, LogicalKeyboardKey.arrowUp);
      }
      expect(isFocused(find.text('Read more')), isTrue);
      expect(page(tester).pixels, 0);
    });

    testWidgets('left and right stay in their row, at every stop', (
      tester,
    ) async {
      await openOnTv(tester, biography: biography);
      double middle() =>
          tester
              .getRect(
                find.byWidget(
                  FocusManager.instance.primaryFocus!.context!.widget,
                ),
              )
              .center
              .dy +
          page(tester).pixels;
      for (var stop = 0; stop < 7; stop++) {
        final row = middle();
        for (final key in [
          LogicalKeyboardKey.arrowLeft,
          LogicalKeyboardKey.arrowRight,
        ]) {
          // More presses than the row has stops.
          for (var i = 0; i < 12; i++) {
            await press(tester, key);
          }
          expect(
            middle(),
            closeTo(row, 2),
            reason: '${key.keyLabel} left the row of stop $stop',
          );
        }
        await press(tester, LogicalKeyboardKey.arrowDown);
      }
    });

    testWidgets('OK on the biography opens it whole', (tester) async {
      await openOnTv(tester, biography: biography);
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.byType(ReadingSheet), findsOneWidget);
    });

    testWidgets('with no biography it starts on the first link, and up '
        'shows the top', (tester) async {
      await openOnTv(tester);
      expect(isFocused(find.text('TMDB')), isTrue);
      for (var i = 0; i < 4; i++) {
        await press(tester, LogicalKeyboardKey.arrowDown);
      }
      for (var i = 0; i < 4; i++) {
        await press(tester, LogicalKeyboardKey.arrowUp);
      }
      expect(isFocused(find.text('TMDB')), isTrue);
      expect(page(tester).pixels, 0);
    });

    testWidgets('the sheet starts on Role; right changes a value at once', (
      tester,
    ) async {
      await openOnTv(tester, biography: biography);
      for (var i = 0; i < 3; i++) {
        await press(tester, LogicalKeyboardKey.arrowDown);
      }
      await press(tester, LogicalKeyboardKey.enter);
      expect(isFocused(find.text('Role')), isTrue);

      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.arrowRight);
      await press(tester, LogicalKeyboardKey.arrowRight);
      expect(find.text('Nothing found'), findsOneWidget);
      await press(tester, LogicalKeyboardKey.arrowLeft);
      expect(find.text('Show 30 titles'), findsOneWidget);
      expect(find.byType(SettingsArrowTile<MediaKind?>), findsOneWidget);
    });

    testWidgets('every stop shows the ring', (tester) async {
      await openOnTv(tester, biography: biography);
      expect(await stopsWithoutRing(tester, max: 25), isEmpty);
    });
  });

  testWidgets('a hovered "Known for" poster grows without being cut, also '
      'when the row is wider than the window', (tester) async {
    // Ten posters don't fit in this width: a list only clips when it scrolls.
    tester.view.physicalSize = const Size(1000, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        retry: noProviderRetry,
        overrides: [
          personDetailsProvider.overrideWith(
            (ref, id) async => PersonDetails(
              id: 1,
              name: 'Someone',
              cast: [for (var i = 1; i <= 10; i++) film(i)],
            ),
          ),
          watchHistoryStoreProvider.overrideWith(
            (ref) => Stream.value(const {}),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const PersonDetailsScreen(personId: 1),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final card = find.byType(MediaCard).first;
    final resting = tester.getRect(card);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(resting.center);
    await tester.pumpAndSettle();

    final titleRow = tester.renderObject<RenderBox>(
      find.descendant(of: card, matching: find.byType(CardTitleRow)),
    );
    final grown = MatrixUtils.transformRect(
      titleRow.getTransformTo(null),
      Offset.zero & titleRow.size,
    );
    expect(grown.width, greaterThan(resting.width));

    final cardArea = Rect.fromCenter(
      center: resting.center,
      width: resting.width * 1.05,
      height: resting.height * 1.05,
    );
    RenderObject child = tester.renderObject(card);
    for (var parent = child.parent; parent != null; parent = parent.parent) {
      final clip = parent.describeApproximatePaintClip(child);
      if (clip != null) {
        final onScreen = MatrixUtils.transformRect(
          parent.getTransformTo(null),
          clip,
        );
        expect(
          onScreen.expandToInclude(cardArea),
          onScreen,
          reason: '$parent cuts the poster',
        );
      }
      child = parent;
    }
  });
}
