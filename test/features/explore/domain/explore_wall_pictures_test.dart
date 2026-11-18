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

  test('the films show every film genre', () {
    expect(
      ExploreWallPictures.genresFor(ExploreType.movie).keys.toSet(),
      TmdbConstants.movieGenreIds.toSet(),
    );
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
