import 'package:cinemuse_app/core/constants/tmdb_constants.dart';
import 'package:cinemuse_app/features/explore/domain/explore_filters.dart';
import 'package:cinemuse_app/features/explore/domain/explore_type.dart';
import 'package:cinemuse_app/features/explore/domain/explore_wall_pictures.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every button on the wall has a picture', () {
    expect(
      ExploreWallPictures.genresFor(ExploreType.tv).keys.toSet(),
      ExploreChoices.genreIdsFor(ExploreType.tv).toSet(),
    );
    expect(ExploreWallPictures.themes.keys.toList(), ExploreTheme.values);
    expect(
      ExploreWallPictures.countries.keys.toList(),
      ExploreChoices.countries,
    );
  });

  test('the films show twelve of their genres, all real TMDB film genres', () {
    final genres = ExploreWallPictures.genresFor(ExploreType.movie).keys;
    expect(genres, hasLength(12));
    expect(TmdbConstants.movieGenreIds, containsAll(genres));
  });

  test('every picture is a TMDB image path', () {
    final paths = [
      ...ExploreWallPictures.movieGenres.values,
      ...ExploreWallPictures.seriesGenres.values,
      ...ExploreWallPictures.themes.values,
      ...ExploreWallPictures.countries.values,
    ];
    for (final path in paths) {
      expect(path, matches(RegExp(r'^/\w+\.jpg$')));
    }
  });
}
