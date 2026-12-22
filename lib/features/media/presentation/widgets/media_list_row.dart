import 'package:flutter/material.dart';
import 'package:cinemuse_app/features/navigation/domain/web_route.dart';
import 'package:cinemuse_app/features/profile/application/title_marks_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cinemuse_app/features/profile/presentation/widgets/title_list_actions.dart';
import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/shared/widgets/carousels/poster_carousel_row.dart';
import 'package:cinemuse_app/shared/widgets/media_card.dart';
import 'package:cinemuse_app/features/media/presentation/media_details_screen.dart';
import 'package:cinemuse_app/features/video_player/presentation/video_player_screen.dart';
import 'package:cinemuse_app/features/settings/application/settings_service.dart';
import 'package:cinemuse_app/shared/widgets/carousels/generic_carousel_row.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';

class MediaListRow extends ConsumerWidget {
  final String title;
  final List<MediaItem> items;
  final EdgeInsets? padding;
  final IconData? icon;
  final CarouselTheme theme;

  const MediaListRow({
    super.key,
    required this.title,
    required this.items,
    this.padding,
    this.icon,
    this.theme = CarouselTheme.homeRow,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    final appLanguage = ref.watch(settingsProvider).appLanguage;
    final l10n = AppLocalizations.of(context)!;

    final cards = items.map((item) {
      return MediaCard(
        title: item.getLocalizedTitle(appLanguage) ?? l10n.commonUnknown,
        posterPath: item.posterPath,
        releaseDate: item.releaseDate?.year.toString(),
        rating: item.voteAverage,
        listActions: TitleListActions(context, ref, item),
        marks: ref.watch(
          titleMarksProvider((
            tmdbId: item.tmdbId,
            mediaType: item.mediaType,
            place: MarksPlace.anywhere,
          )),
        ),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              settings: RouteSettings(
                name: AppWebRoute.mediaDetailsPath(
                  item.tmdbId.toString(),
                  item.mediaType.name,
                ),
              ),
              builder: (_) => MediaDetailsScreen(
                mediaId: item.tmdbId.toString(),
                mediaType: item.mediaType.name,
              ),
            ),
          );
        },
        onPlay: () {
          Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute(
              builder: (_) => VideoPlayerScreen(
                queryId: item.tmdbId.toString(),
                type: item.mediaType.name,
              ),
            ),
          );
        },
      );
    }).toList();

    return PosterCarouselRow(
      title: title,
      icon: icon,
      theme: theme,
      items: cards,
      padding: padding,
    );
  }
}
