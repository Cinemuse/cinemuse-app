import 'package:cinemuse_app/features/media/domain/media_details_parts.dart';
import 'package:cinemuse_app/features/media/domain/media_item.dart';

/// One credit of a person: a role they played, or a job they did.
class PersonCredit {
  final MediaItem title;

  /// The role played; null for a job behind the camera.
  final String? character;

  /// The job, e.g. "Director", and its department, e.g. "Directing"; null for
  /// a role.
  final String? job;
  final String? department;

  /// Their place in a film's cast, from 0; null for a series.
  final int? castOrder;

  /// The episodes of a series they are in; null for a film.
  final int? episodeCount;
  final int voteCount;
  final List<int> genreIds;

  const PersonCredit({
    required this.title,
    this.character,
    this.job,
    this.department,
    this.castOrder,
    this.episodeCount,
    this.voteCount = 0,
    this.genreIds = const [],
  });

  factory PersonCredit.fromTmdbMap(Map<String, dynamic> map) => PersonCredit(
    title: MediaItem.fromTmdbMap(map),
    character: _textOrNull(map['character']),
    job: _textOrNull(map['job']),
    department: _textOrNull(map['department']),
    castOrder: (map['order'] as num?)?.toInt(),
    episodeCount: (map['episode_count'] as num?)?.toInt(),
    voteCount: (map['vote_count'] as num?)?.toInt() ?? 0,
    genreIds: [
      for (final id in map['genre_ids'] as List? ?? const [])
        if (id is num) id.toInt(),
    ],
  );
}

String? _textOrNull(Object? value) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? null : text;
}

/// A person in a TMDB list of people: a search result or one of Explore's
/// popular people.
class PersonSummary {
  final int id;
  final String? name;
  final String? profilePath;

  /// What they are mostly known for, e.g. "Acting" or "Directing".
  final String? knownForDepartment;

  const PersonSummary({
    required this.id,
    this.name,
    this.profilePath,
    this.knownForDepartment,
  });

  factory PersonSummary.fromTmdbMap(Map<String, dynamic> map) {
    return PersonSummary(
      id: (map['id'] as num?)?.toInt() ?? 0,
      name: map['name'] as String?,
      profilePath: map['profile_path'] as String?,
      knownForDepartment: map['known_for_department'] as String?,
    );
  }
}

/// A person's biography and everything they took part in.
class PersonDetails {
  final int id;
  final String name;
  final String? profilePath;

  /// In the app's language, or in English when TMDB has no other.
  final String? biography;

  /// "1974-03-12"; not always a whole date.
  final String? birthday;
  final String? deathday;
  final String? placeOfBirth;
  final String? homepage;

  /// What they are mostly known for, e.g. "Acting" or "Directing".
  final String? knownForDepartment;
  final List<PersonCredit> cast;
  final List<PersonCredit> crew;
  final ExternalIds? externalIds;

  const PersonDetails({
    required this.id,
    required this.name,
    this.profilePath,
    this.biography,
    this.birthday,
    this.deathday,
    this.placeOfBirth,
    this.homepage,
    this.knownForDepartment,
    this.cast = const [],
    this.crew = const [],
    this.externalIds,
  });

  factory PersonDetails.fromTmdbMap(Map<String, dynamic> map) {
    List<PersonCredit> credits(String list) => [
      for (final c in map['combined_credits']?[list] as List? ?? const [])
        // A credit without its number can't be opened.
        if (c is Map && c['id'] is num)
          PersonCredit.fromTmdbMap(Map<String, dynamic>.from(c)),
    ];

    final english = _englishData(map);
    final name = _textOrNull(map['name']) ?? '';
    // With no translated name TMDB sends the original one, which can be in
    // letters the reader doesn't know (봉준호, Bong Joon Ho).
    final isReadable = name.contains(
      RegExp(r'\p{Script=Latin}', unicode: true),
    );
    final rawExt = map['external_ids'];

    return PersonDetails(
      id: (map['id'] as num?)?.toInt() ?? 0,
      name: isReadable ? name : _textOrNull(english?['name']) ?? name,
      profilePath: map['profile_path'] as String?,
      biography:
          _textOrNull(map['biography']) ?? _textOrNull(english?['biography']),
      birthday: _textOrNull(map['birthday']),
      deathday: _textOrNull(map['deathday']),
      placeOfBirth: _textOrNull(map['place_of_birth']),
      homepage: _textOrNull(map['homepage']),
      knownForDepartment: _textOrNull(map['known_for_department']),
      cast: credits('cast'),
      crew: credits('crew'),
      externalIds: rawExt is Map
          ? ExternalIds.fromTmdbMap(Map<String, dynamic>.from(rawExt))
          : null,
    );
  }

  /// Their age on [today], or when they died; null without a whole birthday.
  int? ageOn(DateTime today) {
    final born = DateTime.tryParse(birthday ?? '');
    final end = deathday == null ? today : DateTime.tryParse(deathday!);
    if (born == null || end == null) return null;
    final hadBirthday =
        end.month > born.month ||
        (end.month == born.month && end.day >= born.day);
    return end.year - born.year - (hadBirthday ? 0 : 1);
  }

  static Map<dynamic, dynamic>? _englishData(Map<String, dynamic> map) {
    final translations =
        map['translations']?['translations'] as List? ?? const [];
    for (final t in translations) {
      if (t is Map && t['iso_639_1'] == 'en' && t['data'] is Map) {
        return t['data'] as Map;
      }
    }
    return null;
  }
}
