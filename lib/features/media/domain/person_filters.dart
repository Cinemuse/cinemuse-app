import 'package:cinemuse_app/features/media/domain/media_item.dart';

/// What a person did in a title: TMDB's departments, with acting split into
/// main roles, small parts and appearances, and what isn't out yet apart.
enum PersonJob {
  /// All the others, except [upcoming] and [appearances].
  everything,

  /// Not out yet, whatever the job: with a date, or only announced.
  upcoming,
  acting,
  smallParts,

  /// Documentaries they are in or narrate, talk shows, award shows, films
  /// where they play themselves.
  appearances,
  directing,
  writing,
  creating,
  production,
  editing,
  camera,
  sound,
  art,
  visualEffects,
  lighting,
  costume,
  crew;

  /// Whether it is a part of acting or of the whole, not a job of its own.
  bool get isPartial => switch (this) {
    everything || upcoming || smallParts || appearances => true,
    _ => false,
  };

  static PersonJob ofDepartment(String? department) => switch (department) {
    'Acting' => acting,
    'Directing' => directing,
    'Writing' => writing,
    'Creator' => creating,
    'Production' => production,
    'Editing' => editing,
    'Camera' => camera,
    'Sound' => sound,
    'Art' => art,
    'Visual Effects' => visualEffects,
    'Lighting' => lighting,
    'Costume & Make-Up' => costume,
    _ => crew,
  };
}

enum PersonSeen { any, seen, notSeen }

enum PersonOrder { newest, oldest, popular, topRated }

/// The filmography's filters on a person's page.
class PersonFilters {
  /// Null is the person's main job.
  final PersonJob? job;

  /// Null is films and series.
  final MediaKind? type;
  final PersonSeen seen;
  final PersonOrder order;

  const PersonFilters({
    this.job,
    this.type,
    this.seen = PersonSeen.any,
    this.order = PersonOrder.newest,
  });

  PersonFilters withJob(PersonJob? job) =>
      PersonFilters(job: job, type: type, seen: seen, order: order);

  PersonFilters withType(MediaKind? type) =>
      PersonFilters(job: job, type: type, seen: seen, order: order);

  PersonFilters withSeen(PersonSeen seen) =>
      PersonFilters(job: job, type: type, seen: seen, order: order);

  PersonFilters withOrder(PersonOrder order) =>
      PersonFilters(job: job, type: type, seen: seen, order: order);

  /// How many are changed, for the Filters button's badge.
  int get changedCount => [
    job != null,
    type != null,
    seen != PersonSeen.any,
    order != PersonOrder.newest,
  ].where((isChanged) => isChanged).length;
}
