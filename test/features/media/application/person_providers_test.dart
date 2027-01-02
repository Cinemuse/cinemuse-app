import 'dart:async';

import 'package:cinemuse_app/features/media/application/person_providers.dart';
import 'package:cinemuse_app/features/media/application/watch_history_store.dart';
import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/media/domain/person.dart';
import 'package:cinemuse_app/features/media/domain/person_filters.dart';
import 'package:cinemuse_app/features/media/domain/watch_history.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cinemuse_app/core/application/provider_retry.dart';

// REV-212: the person page's data now lives in autoDispose providers.
void main() {
  PersonCredit credit(int id, String department) => PersonCredit.fromTmdbMap({
    'id': id,
    'media_type': 'movie',
    'title': 'Film $id',
    'release_date': '1999-01-01',
    'department': department,
  });
  final person = PersonDetails(
    id: 7,
    name: 'Someone',
    knownForDepartment: 'Directing',
    crew: [
      credit(603, 'Directing'),
      credit(604, 'Directing'),
      credit(1, 'Writing'),
    ],
  );

  late StreamController<Map<String, WatchHistory>> history;
  late int detailLoads;
  late ProviderContainer container;

  setUp(() {
    history = StreamController<Map<String, WatchHistory>>.broadcast();
    detailLoads = 0;
    container = ProviderContainer(
      retry: noProviderRetry,
      overrides: [
        personDetailsProvider.overrideWith((ref, id) async {
          detailLoads++;
          return person;
        }),
        watchHistoryStoreProvider.overrideWith((ref) => history.stream),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await history.close();
  });

  test('the seen bar follows the job and the history, not the other '
      'filters', () async {
    final stats = container.listen(personSeenStatsProvider(7), (_, _) {});
    final titles = container.listen(personTitlesProvider(7), (_, _) {});
    final filters = container.listen(personFiltersProvider(7), (_, _) {});
    await container.read(personDetailsProvider(7).future);
    final notifier = container.read(personFiltersProvider(7).notifier);

    expect(stats.read().totalReleased, 2);
    expect(stats.read().watchedCount, 0);

    history.add({
      'movie-603': WatchHistory(
        userId: 'u',
        tmdbId: 603,
        mediaType: MediaKind.movie,
        lastWatchedAt: DateTime.utc(2026),
      ),
    });
    await pumpEventQueue();
    expect(stats.read().watchedCount, 1);

    notifier.setSeen(PersonSeen.seen);
    expect(titles.read(), hasLength(1));
    expect(stats.read().totalReleased, 2);

    notifier.setJob(PersonJob.writing);
    expect(stats.read().totalReleased, 1);
    expect(filters.read().changedCount, 2);

    // Back on the main job is how it started, not a change.
    notifier.setJob(PersonJob.directing);
    expect(filters.read().changedCount, 1);

    notifier.clear();
    expect(titles.read(), hasLength(2));
    expect(detailLoads, 1);
  });

  test('the details are freed when nothing reads them', () async {
    final sub = container.listen(personDetailsProvider(7), (_, _) {});
    await container.read(personDetailsProvider(7).future);
    expect(container.exists(personDetailsProvider(7)), isTrue);

    sub.close();
    await pumpEventQueue();

    expect(container.exists(personDetailsProvider(7)), isFalse);
  });
}
