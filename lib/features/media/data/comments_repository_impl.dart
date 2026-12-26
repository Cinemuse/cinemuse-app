import 'dart:developer' as developer;
import 'package:cinemuse_app/features/media/data/letterboxd_service.dart';
import 'package:cinemuse_app/features/media/data/series_reviews_service.dart';
import 'package:cinemuse_app/features/media/domain/comment.dart';
import 'package:cinemuse_app/features/media/domain/comments_repository.dart';
import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/media/data/review_json_fields.dart';

/// Implementation of [CommentsRepository] routing requests to appropriate providers.
class CommentsRepositoryImpl implements CommentsRepository {
  final SeriesReviewsService _seriesReviewsService;
  final LetterboxdService _letterboxdService;

  CommentsRepositoryImpl(this._seriesReviewsService, this._letterboxdService);

  @override
  Future<List<Comment>> fetchComments(
    CommentsRequest request, {
    int page = 1,
  }) async {
    if (request is EpisodeCommentsRequest) {
      return _safeFetch(() => _fetchSeriesEpisodeReviews(request, page: page));
    } else if (request is MediaReviewsRequest) {
      return _fetchMediaReviews(request, page: page);
    }
    return [];
  }

  Future<List<Comment>> _fetchMediaReviews(
    MediaReviewsRequest request, {
    int page = 1,
  }) async {
    return switch (request.mediaType) {
      MediaKind.tv => _safeFetch(
        () => _fetchSeriesShowReviews(request.tmdbId, page: page),
      ),
      MediaKind.movie => _safeFetch(
        () => _letterboxdService.fetchMovieReviews(
          tmdbId: request.tmdbId,
          imdbId: request.imdbId,
          title: request.title,
          year: request.year,
          page: page,
        ),
      ),
      _ => const [],
    };
  }

  Future<List<Comment>> _fetchSeriesEpisodeReviews(
    EpisodeCommentsRequest request, {
    int page = 1,
  }) async {
    final data = await _seriesReviewsService.fetchEpisodeReviews(
      showId: request.tmdbShowId,
      seasonNumber: request.seasonNumber,
      episodeNumber: request.episodeNumber,
      seasonId: request.seasonId,
      page: page,
    );

    final rawReviews =
        (data['reviews'] ?? data['items']) as List<dynamic>? ?? [];

    return rawReviews
        .whereType<Map<String, dynamic>>()
        .map(_mapSeriesReviewToComment)
        .toList();
  }

  Future<List<Comment>> _fetchSeriesShowReviews(
    int showId, {
    int page = 1,
  }) async {
    final data = await _seriesReviewsService.fetchShowReviews(
      showId: showId,
      page: page,
    );
    final rawReviews =
        (data['reviews'] ?? data['items']) as List<dynamic>? ?? [];

    return rawReviews
        .whereType<Map<String, dynamic>>()
        .map(_mapSeriesReviewToComment)
        .toList();
  }

  @override
  Future<List<Comment>> fetchReplies(
    String commentId, {
    CommentSource source = CommentSource.seriesReviews,
  }) async {
    if (source == CommentSource.seriesReviews) {
      final rawReplies = await _seriesReviewsService.fetchReviewComments(
        commentId,
      );
      return rawReplies.map(_mapSeriesReplyToComment).toList();
    }
    return [];
  }

  Future<List<Comment>> _safeFetch(
    Future<List<Comment>> Function() fetcher,
  ) async {
    try {
      return await fetcher();
    } catch (e, stack) {
      developer.log(
        'Comments provider fetch failure',
        name: 'CommentsRepositoryImpl',
        error: e,
        stackTrace: stack,
      );
      return const [];
    }
  }

  Comment _mapSeriesReviewToComment(Map<String, dynamic> json) {
    return Comment(
      id: json['id']?.toString() ?? '',
      author: _seriesReviewAuthor(json),
      text: (json['reviewText']?.toString() ?? '').trim(),
      rating: _parseRating(json['rating']),
      createdAt: jsonDate(
        json['dateAdded']?.toString() ?? json['backdate']?.toString(),
      ),
      likeCount: jsonInt(json['likeCount'] ?? json['numLikes']),
      replyCount: jsonInt(json['numComments']),
      isSpoiler: json['containsSpoiler'] == true,
      source: CommentSource.seriesReviews,
    );
  }

  Comment _mapSeriesReplyToComment(Map<String, dynamic> json) {
    return Comment(
      id: json['id']?.toString() ?? '',
      author: _seriesReviewAuthor(json),
      text: (json['commentText']?.toString() ?? '').trim(),
      createdAt: jsonDate(json['dateAdded']?.toString()),
      likeCount: jsonInt(json['numLikes']),
      isSpoiler: false,
      source: CommentSource.seriesReviews,
    );
  }

  static CommentAuthor _seriesReviewAuthor(Map<String, dynamic> json) {
    final authorName = json['author']?.toString() ?? 'User';
    return CommentAuthor(
      id: authorName,
      username: authorName,
      avatarUrl: _cleanUrl(json['authorImageUrl']?.toString()),
    );
  }

  static double? _parseRating(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static String? _cleanUrl(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return value.trim();
  }
}
