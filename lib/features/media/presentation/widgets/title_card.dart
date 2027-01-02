import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/media/presentation/media_details_screen.dart';
import 'package:cinemuse_app/features/navigation/domain/web_route.dart';
import 'package:cinemuse_app/features/profile/application/title_marks_provider.dart';
import 'package:cinemuse_app/features/profile/presentation/widgets/title_list_actions.dart';
import 'package:cinemuse_app/features/settings/application/settings_service.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/media_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A film's or a series' poster in a grid, with the user's marks; opens its
/// page.
class TitleCard extends ConsumerWidget {
  final MediaItem title;

  /// See [MediaCard.subtitle].
  final String? subtitle;

  const TitleCard({super.key, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLanguage = ref.watch(
      settingsProvider.select((s) => s.appLanguage),
    );
    final id = title.tmdbId.toString();
    final type = title.mediaType.name;
    return MediaCard(
      title:
          title.getLocalizedTitle(appLanguage) ??
          AppLocalizations.of(context)!.commonUnknown,
      subtitle: subtitle,
      posterPath: title.posterPath,
      releaseDate: title.releaseDate?.year.toString(),
      rating: title.voteAverage,
      marks: ref.watch(
        titleMarksProvider((
          tmdbId: title.tmdbId,
          mediaType: title.mediaType,
          place: MarksPlace.anywhere,
        )),
      ),
      listActions: TitleListActions(context, ref, title),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          settings: RouteSettings(name: AppWebRoute.mediaDetailsPath(id, type)),
          builder: (_) => MediaDetailsScreen(mediaId: id, mediaType: type),
        ),
      ),
    );
  }
}
