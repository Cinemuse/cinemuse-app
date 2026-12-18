import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/media/domain/person.dart';

/// One page of a TMDB list, with TMDB's page count so callers know when to
/// stop loading more, and its count of every result (Explore's "Show 24
/// films").
typedef TmdbPage<T> = ({List<T> results, int totalPages, int totalResults});

/// One result of a list that mixes titles and people (the search, Explore).
sealed class SearchResult {
  final double popularity;

  const SearchResult({this.popularity = 0.0});

  /// Reads one result of TMDB's mixed search, where each says its kind.
  factory SearchResult.fromTmdbMap(Map<String, dynamic> map) {
    final popularity = (map['popularity'] as num?)?.toDouble() ?? 0.0;
    if (map['media_type'] == 'person') {
      final rawKnownFor = map['known_for'] as List?;
      var knownForVotes = 0;
      if (rawKnownFor != null) {
        for (final entry in rawKnownFor) {
          if (entry is Map) {
            knownForVotes += (entry['vote_count'] as num?)?.toInt() ?? 0;
          }
        }
      }
      return PersonResult(
        PersonSummary.fromTmdbMap(map),
        popularity: popularity,
        knownForVotes: knownForVotes,
        originalName: map['original_name'] as String?,
      );
    }
    return TitleResult(
      MediaItem.fromTmdbMap(map),
      popularity: popularity,
      voteCount: (map['vote_count'] as num?)?.toInt() ?? 0,
      originalTitle: (map['original_title'] ?? map['original_name']) as String?,
    );
  }

  /// Tells results apart: TMDB's movie, series and person ids overlap.
  String get key;
}

final class TitleResult extends SearchResult {
  final MediaItem title;
  final int voteCount;
  final String? originalTitle;

  const TitleResult(
    this.title, {
    super.popularity,
    this.voteCount = 0,
    this.originalTitle,
  });

  @override
  String get key => '${title.mediaType.name}:${title.tmdbId}';
}

final class PersonResult extends SearchResult {
  final PersonSummary person;
  final int knownForVotes;
  final String? originalName;

  const PersonResult(
    this.person, {
    super.popularity,
    this.knownForVotes = 0,
    this.originalName,
  });

  @override
  String get key => 'person:${person.id}';
}
