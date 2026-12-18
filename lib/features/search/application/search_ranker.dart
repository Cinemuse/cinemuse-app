import 'dart:math' as math;

import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/media/domain/search_result.dart';

const _leadingArticles = [
  'the ',
  'a ',
  'an ',
  'il ',
  'lo ',
  'la ',
  'i ',
  'gli ',
  'le ',
  'l ',
  'un ',
  'una ',
  'uno ',
];

const _latinFoldMap = {
  'à': 'a',
  'á': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'å': 'a',
  'ā': 'a',
  'ă': 'a',
  'è': 'e',
  'é': 'e',
  'ê': 'e',
  'ë': 'e',
  'ē': 'e',
  'ì': 'i',
  'í': 'i',
  'î': 'i',
  'ï': 'i',
  'ī': 'i',
  'ò': 'o',
  'ó': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ø': 'o',
  'ō': 'o',
  'ù': 'u',
  'ú': 'u',
  'û': 'u',
  'ü': 'u',
  'ū': 'u',
  'ç': 'c',
  'ć': 'c',
  'č': 'c',
  'ñ': 'n',
  'ń': 'n',
  'ý': 'y',
  'ÿ': 'y',
  'ß': 'ss',
  'æ': 'ae',
  'œ': 'oe',
  'ł': 'l',
  'ś': 's',
  'š': 's',
  'ź': 'z',
  'ż': 'z',
  'ž': 'z',
  'ð': 'd',
  'đ': 'd',
};

final _combiningMarks = RegExp(r'[\u0300-\u036f]');
final _nonWordChars = RegExp(r'[^a-z0-9\u3040-\u30ff\u4e00-\u9fff]+');
final _multiSpace = RegExp(r'\s+');

/// Ranks a pool of TMDB multi-search [results] for [query] without mutating it.
///
/// Combines visible title/name match quality, balanced prominence across movies,
/// series, and people, completeness penalties, and a gentle tie-breaker for
/// TMDB's original position.
List<SearchResult> rankSearchResults(
  List<SearchResult> results,
  String query, {
  int? currentYear,
}) {
  if (results.length <= 1) return List<SearchResult>.of(results);

  final qNorm = _normalize(query);
  final year = currentYear ?? DateTime.now().year;

  final scored = [
    for (var i = 0; i < results.length; i++)
      (
        index: i,
        item: results[i],
        score: _scoreResult(results[i], qNorm, rawRank: i + 1, year: year),
      ),
  ];

  scored.sort((a, b) {
    final cmp = b.score.compareTo(a.score);
    return cmp != 0 ? cmp : a.index.compareTo(b.index);
  });

  return [for (final entry in scored) entry.item];
}

String _normalize(String? value) {
  if (value == null) return '';
  final lowered = value.trim().toLowerCase().replaceAll(_combiningMarks, '');
  if (lowered.isEmpty) return '';

  final buf = StringBuffer();
  for (var i = 0; i < lowered.length; i++) {
    final ch = lowered[i];
    buf.write(_latinFoldMap[ch] ?? ch);
  }

  return buf
      .toString()
      .replaceAll(_nonWordChars, ' ')
      .replaceAll(_multiSpace, ' ')
      .trim();
}

String _stripArticle(String s) {
  for (final article in _leadingArticles) {
    if (s.startsWith(article) && s.length > article.length) {
      return s.substring(article.length);
    }
  }
  return s;
}

List<String> _candidateNames(SearchResult result) {
  final raw = switch (result) {
    TitleResult(:final title, :final originalTitle) => [
      title.titleIt,
      title.titleEn,
      title.tmdbTitle,
      originalTitle,
    ],
    PersonResult(:final person, :final originalName) => [
      person.name,
      originalName,
    ],
  };

  final seen = <String>{};
  final candidates = <String>[];
  for (final name in raw) {
    final norm = _normalize(name);
    if (norm.isNotEmpty && seen.add(norm)) {
      candidates.add(norm);
    }
  }
  return candidates;
}

double _textMatchScore(SearchResult result, String qNorm) {
  if (qNorm.isEmpty) return 0.0;

  final qWords = qNorm.split(' ');
  final qHasArticle = _stripArticle(qNorm) != qNorm;
  var best = 0.0;

  for (final c in _candidateNames(result)) {
    final cNoArt = _stripArticle(c);
    final cWords = c.split(' ');

    final double score;
    if (c == qNorm) {
      score = 10.0;
    } else if (!qHasArticle && qNorm.length >= 3 && cNoArt == qNorm) {
      score = 9.0;
    } else if (c.startsWith('$qNorm ') ||
        (!qHasArticle && qNorm.length >= 3 && cNoArt.startsWith('$qNorm '))) {
      score = 7.5;
    } else if (qNorm.length >= 2 &&
        (c.startsWith(qNorm) ||
            (!qHasArticle && qNorm.length >= 3 && cNoArt.startsWith(qNorm)))) {
      score = 7.0;
    } else if (qWords.every(cWords.contains)) {
      score = 5.5;
    } else if (qNorm.length >= 2 &&
        qWords.every((qw) => cWords.any((cw) => cw.startsWith(qw)))) {
      score = 5.0;
    } else if (qNorm.length >= 2 && c.contains(qNorm)) {
      score = 2.5;
    } else {
      score = 0.0;
    }

    if (score > best) best = score;
  }

  return best;
}

double _scoreResult(
  SearchResult item,
  String qNorm, {
  required int rawRank,
  required int year,
}) {
  final match = _textMatchScore(item, qNorm);
  double prominence;
  final double lowSignalPenalty;
  final bool hasImage;

  switch (item) {
    case PersonResult(:final person, :final popularity, :final knownForVotes):
      final pop = math.max(0.0, popularity);
      // People's TMDB popularity scale is much smaller than movies/series, and
      // they have no vote_count; gate known-for votes so extras aren't inflated.
      final popGate = math.min(1.0, pop / 2.0);
      prominence =
          math.log(1 + pop * 3.5) * 2.1 +
          math.log(1 + math.max(0, knownForVotes)) * 0.25 * popGate;
      lowSignalPenalty = pop < 0.8 ? -2.0 : 0.0;
      hasImage = person.profilePath != null && person.profilePath!.isNotEmpty;

    case TitleResult(:final title, :final popularity, :final voteCount):
      final pop = math.max(0.0, popularity);
      final vc = math.max(0, voteCount);
      final releaseYear = title.releaseDate?.year;
      final isRecentOrUpcoming =
          (releaseYear == null && pop >= 5.0) ||
          (releaseYear != null && releaseYear >= year - 1);

      // Dampen TMDB popularity for older low-vote titles (especially TV shows)
      // so obscure shows don't outrank famous films.
      final double effPop;
      if (title.mediaType == MediaKind.tv && !isRecentOrUpcoming) {
        effPop = math.min(pop, 2.0 + vc * 0.15);
      } else if (!isRecentOrUpcoming && vc < 50) {
        effPop = math.min(pop, 2.0 + vc * 0.25);
      } else {
        effPop = pop;
      }

      final popWeight = isRecentOrUpcoming ? 1.6 : 0.9;
      prominence = math.log(1 + vc) * 1.05 + math.log(1 + effPop) * popWeight;
      lowSignalPenalty = (vc == 0 && pop < 5.0) ? -2.0 : 0.0;
      hasImage = title.posterPath != null && title.posterPath!.isNotEmpty;
  }

  // Hidden alias/translation matches (no visible title match): preserve top-5
  // TMDB picks (e.g. "F1" -> "Formula 1: Drive to Survive"), push down noise.
  final double matchPart;
  if (match == 0.0) {
    matchPart = rawRank <= 5 ? 0.0 : -3.5;
    prominence *= rawRank <= 5 ? 0.85 : 0.6;
  } else {
    matchPart = match;
  }

  final rankBonus = 1.8 / (1.0 + 0.12 * (rawRank - 1));
  final imagePenalty = hasImage ? 0.0 : -3.5;

  return matchPart + prominence + rankBonus + imagePenalty + lowSignalPenalty;
}
