import 'package:cinemuse_app/features/media/domain/search_result.dart';
import 'package:cinemuse_app/features/media/presentation/person_details_screen.dart';
import 'package:cinemuse_app/features/media/presentation/widgets/title_card.dart';
import 'package:cinemuse_app/features/navigation/domain/web_route.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/media_card.dart';
import 'package:flutter/material.dart';

/// One Explore result: a movie, a TV show or a person.
class ExploreResultCard extends StatelessWidget {
  final SearchResult result;

  const ExploreResultCard({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final unknown = AppLocalizations.of(context)!.commonUnknown;

    switch (result) {
      case PersonResult(:final person):
        // No list actions: a person is not a title, so the card must not
        // offer "Add to watchlist" (it would save the TV show with this ID).
        return MediaCard(
          title: person.name ?? unknown,
          posterPath: person.profilePath,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              settings: RouteSettings(name: AppWebRoute.personPath(person.id)),
              builder: (_) => PersonDetailsScreen(personId: person.id),
            ),
          ),
        );
      case TitleResult(:final title):
        return TitleCard(title: title);
    }
  }
}
