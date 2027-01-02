import 'package:cinemuse_app/features/media/application/watch_history_store.dart';
import 'package:cinemuse_app/features/media/data/tmdb_service.dart';
import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/media/domain/person.dart';
import 'package:cinemuse_app/features/media/domain/person_domain_service.dart';
import 'package:cinemuse_app/features/media/domain/person_filters.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A person's TMDB details. autoDispose: freed when the page closes, instead
/// of keeping every person opened for the whole session (REV-212).
final personDetailsProvider = FutureProvider.autoDispose
    .family<PersonDetails, int>(
      (ref, id) => ref.watch(tmdbServiceProvider).getPersonDetails(id),
    );

/// The person's titles by job, worked out once per person.
final personFilmographyProvider = Provider.autoDispose
    .family<PersonFilmography, int>((ref, personId) {
      final details = ref.watch(personDetailsProvider(personId)).value;
      return details == null
          ? PersonFilmography.empty
          : PersonDomainService.buildFilmography(details);
    });

/// The best-known titles of their main job.
final personKnownForProvider = Provider.autoDispose
    .family<List<PersonTitle>, int>(
      (ref, personId) => PersonDomainService.knownFor(
        ref.watch(personFilmographyProvider(personId)),
      ),
    );

class PersonFiltersNotifier extends Notifier<PersonFilters> {
  // The family key (the person's id): one notifier per person.
  PersonFiltersNotifier(this._personId);
  final int _personId;

  @override
  PersonFilters build() => const PersonFilters();

  void clear() => state = const PersonFilters();

  /// Picking the main job is no change: it is the one shown at the start.
  void setJob(PersonJob job) => state = state.withJob(
    job == ref.read(personFilmographyProvider(_personId)).mainJob ? null : job,
  );

  void setType(MediaKind? type) => state = state.withType(type);

  void setSeen(PersonSeen seen) => state = state.withSeen(seen);

  void setOrder(PersonOrder order) => state = state.withOrder(order);
}

final personFiltersProvider = NotifierProvider.autoDispose
    .family<PersonFiltersNotifier, PersonFilters, int>(
      PersonFiltersNotifier.new,
    );

/// The job whose titles are shown.
final personShownJobProvider = Provider.autoDispose.family<PersonJob, int>(
  (ref, personId) =>
      ref.watch(personFiltersProvider(personId).select((f) => f.job)) ??
      ref.watch(personFilmographyProvider(personId)).mainJob,
);

/// The titles the filters leave, in their order.
final personTitlesProvider = Provider.autoDispose
    .family<List<PersonTitle>, int>((ref, personId) {
      final filters = ref.watch(personFiltersProvider(personId));
      return PersonDomainService.applyFilters(
        ref.watch(personFilmographyProvider(personId)),
        filters,
        // A watch changes the list only when the list depends on it.
        filters.seen == PersonSeen.any ? const {} : ref.watch(_watchedKeys),
      );
    });

/// How many titles of the shown job the user has seen.
final personSeenStatsProvider = Provider.autoDispose
    .family<PersonSeenStats, int>(
      (ref, personId) => PersonDomainService.seenStats(
        ref
            .watch(personFilmographyProvider(personId))
            .titlesOf(ref.watch(personShownJobProvider(personId))),
        ref.watch(_watchedKeys),
      ),
    );

final _watchedKeys = Provider.autoDispose<Set<String>>(
  (ref) => {...?ref.watch(watchHistoryStoreProvider).value?.keys},
);
