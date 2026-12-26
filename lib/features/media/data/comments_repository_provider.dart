import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cinemuse_app/core/data/server_addresses_repository.dart';
import 'package:cinemuse_app/core/network/network_providers.dart';
import 'package:cinemuse_app/features/media/data/letterboxd_service.dart';
import 'package:cinemuse_app/features/media/data/series_reviews_service.dart';
import 'package:cinemuse_app/features/media/data/comments_repository_impl.dart';
import 'package:cinemuse_app/features/media/domain/comments_repository.dart';

/// Provider for [SeriesReviewsService].
final seriesReviewsServiceProvider = Provider<SeriesReviewsService>((ref) {
  final dio = ref.watch(dioProvider);
  return SeriesReviewsService(
    dio,
    () => ref.read(serverAddressesProvider.future),
  );
});

/// Provider for [LetterboxdService].
final letterboxdServiceProvider = Provider<LetterboxdService>((ref) {
  final dio = ref.watch(dioProvider);
  return LetterboxdService(dio);
});

/// Provider for the active [CommentsRepository] implementation.
final commentsRepositoryProvider = Provider<CommentsRepository>((ref) {
  final seriesReviewsService = ref.watch(seriesReviewsServiceProvider);
  final letterboxdService = ref.watch(letterboxdServiceProvider);

  return CommentsRepositoryImpl(seriesReviewsService, letterboxdService);
});
