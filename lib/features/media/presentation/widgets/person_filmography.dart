import 'dart:async';

import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/features/media/application/person_providers.dart';
import 'package:cinemuse_app/features/media/domain/person_domain_service.dart';
import 'package:cinemuse_app/features/media/presentation/widgets/person_filters_sheet.dart';
import 'package:cinemuse_app/features/media/presentation/widgets/title_card.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/filters_button.dart';
import 'package:cinemuse_app/shared/widgets/focus_link.dart';
import 'package:cinemuse_app/shared/widgets/poster_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "Filmography", which titles are shown and how many, and the Filters
/// button.
class PersonFilmographyHeading extends ConsumerWidget {
  final int personId;

  /// The Filters button's focus.
  final FocusNode filtersFocus;

  const PersonFilmographyHeading({
    super.key,
    required this.personId,
    required this.filtersFocus,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final job = ref.watch(personShownJobProvider(personId));
    final count = ref.watch(personTitlesProvider(personId)).length;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.personFilmography,
                style: DesktopTypography.sectionHeader,
              ),
              Text(
                '${l10n.personJob(job.name)} · ${l10n.personTitleCount(count)}',
                style: DesktopTypography.captionMeta,
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        FocusLink(
          isRowStart: true,
          isRowEnd: true,
          child: FiltersButton(
            focusNode: filtersFocus,
            label: l10n.watchHistoryFiltersTitle,
            count: ref.watch(
              personFiltersProvider(personId).select((f) => f.changedCount),
            ),
            onTap: () => unawaited(PersonFiltersSheet.show(context, personId)),
          ),
        ),
      ],
    );
  }
}

/// The filmography's posters, each with what the person did in it. A sliver.
class PersonFilmographyGrid extends ConsumerWidget {
  final int personId;

  /// The Filters button's focus, where ▲ goes from the first row.
  final FocusNode filtersFocus;

  const PersonFilmographyGrid({
    super.key,
    required this.personId,
    required this.filtersFocus,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final titles = ref.watch(personTitlesProvider(personId));
    if (titles.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Text(
            l10n.searchNoResultsTitle,
            textAlign: TextAlign.center,
            style: DesktopTypography.bodySecondary,
          ),
        ),
      );
    }
    return PosterGrid(
      hasSubtitles: true,
      above: filtersFocus,
      itemCount: titles.length,
      itemBuilder: (context, index) => TitleCard(
        title: titles[index].title,
        subtitle: _whatTheyDid(titles[index], l10n),
      ),
    );
  }

  static String _whatTheyDid(PersonTitle title, AppLocalizations l10n) => {
    ...title.characters,
    for (final job in title.jobs)
      switch (l10n.personCredit(job.replaceAll(RegExp('[^A-Za-z]'), ''))) {
        '' => job,
        final translated => translated,
      },
  }.join(', ');
}
