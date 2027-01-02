import 'package:cinemuse_app/core/application/l10n_provider.dart';
import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/features/media/application/person_providers.dart';
import 'package:cinemuse_app/l10n/app_localizations_it.dart';
import 'package:cinemuse_app/features/media/application/watch_history_store.dart';
import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/media/domain/person.dart';
import 'package:cinemuse_app/features/media/domain/watch_history.dart';
import 'package:cinemuse_app/features/media/presentation/person_details_screen.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/features/media/presentation/widgets/person_filmography_list.dart';
import 'package:cinemuse_app/shared/widgets/card_title_row.dart';
import 'package:cinemuse_app/shared/widgets/media_card.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:cinemuse_app/core/application/provider_retry.dart';

// REV-214: the birthday was shown as TMDB's raw "1974-03-12" in every language.
void main() {
  setUpAll(initializeDateFormatting);

  Widget app(Locale locale) => ProviderScope(
    retry: noProviderRetry,
    overrides: [
      personDetailsProvider.overrideWith(
        (ref, id) async =>
            const PersonDetails(id: 1, name: 'Someone', birthday: '1974-03-12'),
      ),
      watchHistoryStoreProvider.overrideWith((ref) => Stream.value(const {})),
    ],
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const PersonDetailsScreen(personId: 1),
    ),
  );

  testWidgets('birthday is a date in the app language (Italian)', (
    tester,
  ) async {
    await tester.pumpWidget(app(const Locale('it')));
    await tester.pumpAndSettle();

    expect(find.text('12 mar 1974'), findsOneWidget);
    expect(find.text('1974-03-12'), findsNothing);
  });

  testWidgets('birthday is a date in the app language (English)', (
    tester,
  ) async {
    await tester.pumpWidget(app(const Locale('en')));
    await tester.pumpAndSettle();

    expect(find.text('Mar 12, 1974'), findsOneWidget);
  });

  testWidgets('a failed load says why in the app language, not the exception', (
    tester,
  ) async {
    final l10n = AppLocalizationsIt();
    await tester.pumpWidget(
      ProviderScope(
        retry: noProviderRetry,
        overrides: [
          localizationsProvider.overrideWithValue(l10n),
          personDetailsProvider.overrideWith(
            (ref, id) async =>
                throw const NetworkFailure('SocketException: host lookup'),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('it'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const PersonDetailsScreen(personId: 1),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text(l10n.detailsErrorLoading(l10n.failureNetwork)),
      findsOneWidget,
    );
    expect(find.textContaining('SocketException'), findsNothing);
  });

  testWidgets('a person with no name is "Sconosciuto" in Italian', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: noProviderRetry,
        overrides: [
          personDetailsProvider.overrideWith(
            (ref, id) async => const PersonDetails(id: 1, name: ''),
          ),
          watchHistoryStoreProvider.overrideWith(
            (ref) => Stream.value(const {}),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('it'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const PersonDetailsScreen(personId: 1),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sconosciuto'), findsWidgets);
    expect(find.text('Unknown'), findsNothing);
  });

  testWidgets('a movie and a show with the same id: two titles, each once, '
      'only the watched one seen (REV-195)', (tester) async {
    final movie = PersonCredit(
      id: 1399,
      mediaType: MediaKind.movie,
      title: 'A Movie',
      releaseDate: DateTime(2020, 1, 1),
    );
    final show = PersonCredit(
      id: 1399,
      mediaType: MediaKind.tv,
      title: 'A Show',
      releaseDate: DateTime(2011, 4, 17),
    );
    final watched = WatchHistory(
      userId: 'user-a',
      tmdbId: 1399,
      mediaType: MediaKind.tv,
      status: WatchStatus.completed,
      progressSeconds: 0,
      lastWatchedAt: DateTime.utc(2026, 10, 1),
    );
    // Tall, so the filmography is built too.
    tester.view.physicalSize = const Size(1280, 3000);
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
              cast: [movie, show],
              // Acted in and directed the movie: still one title.
              crew: [movie],
            ),
          ),
          watchHistoryStoreProvider.overrideWith(
            (ref) => Stream.value({watched.titleKey: watched}),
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

    expect(find.textContaining('(1/2)', findRichText: true), findsOneWidget);
    Finder inFilmography(String title) => find.descendant(
      of: find.byType(PersonFilmographyList),
      matching: find.text(title),
    );
    expect(inFilmography('A Movie'), findsOneWidget);
    expect(inFilmography('A Show'), findsOneWidget);
  });

  testWidgets('a film with "Oscar" in its name stays; award shows only with '
      '"Show Hidden" (REV-202)', (tester) async {
    PersonCredit credit(int id, String title, MediaKind type) => PersonCredit(
      id: id,
      mediaType: type,
      title: title,
      releaseDate: DateTime(2000 + id, 1, 1),
    );
    tester.view.physicalSize = const Size(1280, 3000);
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
              cast: [
                credit(1, 'Oscar and Lucinda', MediaKind.movie),
                credit(2, 'The Oscars', MediaKind.tv),
                credit(3, 'Golden Globe Awards', MediaKind.tv),
              ],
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
    Finder inFilmography(String title) => find.descendant(
      of: find.byType(PersonFilmographyList),
      matching: find.text(title),
    );

    expect(inFilmography('Oscar and Lucinda'), findsOneWidget);
    expect(inFilmography('The Oscars'), findsNothing);
    expect(inFilmography('Golden Globe Awards'), findsNothing);

    await tester.tap(find.text('Show Hidden'));
    await tester.pumpAndSettle();
    expect(inFilmography('Oscar and Lucinda'), findsOneWidget);
    expect(inFilmography('The Oscars'), findsOneWidget);
    expect(inFilmography('Golden Globe Awards'), findsOneWidget);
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
              cast: [
                for (var i = 1; i <= 10; i++)
                  PersonCredit(
                    id: i,
                    mediaType: MediaKind.movie,
                    title: 'Movie $i',
                    releaseDate: DateTime(2000 + i, 1, 1),
                  ),
              ],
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
