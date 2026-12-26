import 'package:cinemuse_app/features/media/data/tmdb_service.dart';
import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How many well-known films, and as many series, the intro offers.
const _titlesOfEachKind = 12;

String _keyOf(MediaItem title) => '${title.mediaType.name}-${title.tmdbId}';

/// TMDB's most voted films and series, one of each in turn: the ones most
/// people know.
final _knownTitlesProvider = FutureProvider.autoDispose<List<MediaItem>>((
  ref,
) async {
  final tmdb = ref.watch(tmdbServiceProvider);
  final [films, series] = await Future.wait([
    for (final kind in [MediaKind.movie, MediaKind.tv])
      tmdb.discover(type: kind.name, page: 1, sortBy: 'vote_count.desc'),
  ]);
  return [
    for (var i = 0; i < _titlesOfEachKind; i++) ...[
      ?films.results.elementAtOrNull(i),
      ?series.results.elementAtOrNull(i),
    ],
  ];
});

/// The titles picked from the intro's search, the newest first. They stay
/// on the page when their heart is taken off again.
final introFoundTitlesProvider =
    NotifierProvider.autoDispose<IntroFoundTitlesNotifier, List<MediaItem>>(
      IntroFoundTitlesNotifier.new,
    );

class IntroFoundTitlesNotifier extends Notifier<List<MediaItem>> {
  @override
  List<MediaItem> build() => const [];

  void add(MediaItem title) {
    if (state.any((t) => _keyOf(t) == _keyOf(title))) return;
    state = [title, ...state];
  }
}

/// The posters of the intro's "titles you love" page: the ones found with
/// its search, then the well-known ones.
final introTitlesProvider = Provider.autoDispose<AsyncValue<List<MediaItem>>>((
  ref,
) {
  final found = ref.watch(introFoundTitlesProvider);
  return ref.watch(_knownTitlesProvider).whenData((known) {
    final knownKeys = known.map(_keyOf).toSet();
    return [
      for (final title in found)
        if (!knownKeys.contains(_keyOf(title))) title,
      ...known,
    ];
  });
});

/// Loads the well-known titles again after a failure.
void retryIntroTitles(WidgetRef ref) => ref.invalidate(_knownTitlesProvider);
