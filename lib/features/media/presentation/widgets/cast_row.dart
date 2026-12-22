import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/features/navigation/domain/web_route.dart';
import 'package:cinemuse_app/features/media/presentation/person_details_screen.dart';
import 'package:cinemuse_app/features/media/presentation/widgets/person_card.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/bento_box.dart';
import 'package:cinemuse_app/shared/widgets/carousels/carousel_vertical_separator.dart';
import 'package:cinemuse_app/shared/widgets/carousels/generic_carousel_row.dart';
import 'package:flutter/material.dart';
import 'package:cinemuse_app/features/media/domain/media_details_parts.dart';

sealed class _PeopleRowItem {
  const _PeopleRowItem();
}

class _DividerItem extends _PeopleRowItem {
  final String label;
  final bool isHighlighted;

  const _DividerItem({required this.label, this.isHighlighted = false});
}

class _PersonItem extends _PeopleRowItem {
  final int? id;
  final String? profilePath;
  final String name;
  final String subtitle;

  const _PersonItem({
    this.id,
    this.profilePath,
    required this.name,
    required this.subtitle,
  });
}

class CastRow extends StatelessWidget {
  final List<CastMember>? cast;
  final List<CrewMember>? crew;
  final List<CrewMember>? creators;

  /// A list going down (a phone) instead of a row scrolling sideways.
  final bool asList;

  const CastRow({
    super.key,
    this.cast,
    this.crew,
    this.creators,
    this.asList = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    final resolvedCast = (cast ?? const []).take(15).toList();
    final resolvedCrew = crew ?? const [];
    final resolvedCreators = creators ?? const [];

    // 1. Extract Creative Team (Directors, Creators, Lead Writers)
    final directors = resolvedCrew.where((c) => c.job == 'Director').toList();
    final writers = resolvedCrew
        .where((c) => c.department == 'Writing')
        .take(3)
        .toList();

    final creativeMembers =
        <({int id, String? profilePath, String name, String role})>[];
    final seenIds = <int>{};

    for (final creator in resolvedCreators) {
      if (seenIds.add(creator.id)) {
        creativeMembers.add((
          id: creator.id,
          profilePath: creator.profilePath,
          name: creator.name.isNotEmpty ? creator.name : l10n.commonUnknown,
          role: l10n.detailsCreator,
        ));
      }
    }

    for (final director in directors) {
      if (seenIds.add(director.id)) {
        creativeMembers.add((
          id: director.id,
          profilePath: director.profilePath,
          name: director.name.isNotEmpty ? director.name : l10n.commonUnknown,
          role: l10n.detailsDirector,
        ));
      }
    }

    for (final writer in writers) {
      if (seenIds.add(writer.id)) {
        creativeMembers.add((
          id: writer.id,
          profilePath: writer.profilePath,
          name: writer.name.isNotEmpty ? writer.name : l10n.commonUnknown,
          role: writer.job ?? l10n.detailsWriter,
        ));
      }
    }

    if (resolvedCast.isEmpty && creativeMembers.isEmpty) {
      return const SizedBox.shrink();
    }

    // 2. Build row items with vertical separators
    final items = <_PeopleRowItem>[];

    if (creativeMembers.isNotEmpty) {
      items.add(
        _DividerItem(label: l10n.detailsSectionCrew, isHighlighted: true),
      );
      for (final member in creativeMembers) {
        items.add(
          _PersonItem(
            id: member.id,
            profilePath: member.profilePath,
            name: member.name,
            subtitle: member.role,
          ),
        );
      }
    }

    if (resolvedCast.isNotEmpty) {
      if (creativeMembers.isNotEmpty) {
        items.add(
          _DividerItem(label: l10n.detailsSectionCast, isHighlighted: true),
        );
      }
      for (final member in resolvedCast) {
        items.add(
          _PersonItem(
            id: member.id,
            profilePath: member.profilePath,
            name: member.name.isNotEmpty ? member.name : l10n.commonUnknown,
            subtitle: (member.character ?? '').toString(),
          ),
        );
      }
    }

    final rowTitle = creativeMembers.isNotEmpty
        ? l10n.detailsPeople
        : l10n.detailsCast;

    void openPerson(int? id) {
      if (id == null) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          settings: RouteSettings(name: AppWebRoute.personPath(id)),
          builder: (context) => PersonDetailsScreen(personId: id),
        ),
      );
    }

    if (asList) {
      return BentoBox(
        title: rowTitle,
        icon: Icons.people,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (index, item) in items.indexed)
              switch (item) {
                _DividerItem() => Padding(
                  padding: EdgeInsets.only(
                    top: index == 0 ? 0 : 12,
                    bottom: 12,
                  ),
                  child: SeparatorPill(
                    label: item.label,
                    isHighlighted: item.isHighlighted,
                    color: item.isHighlighted ? AppTheme.accent : null,
                  ),
                ),
                _PersonItem() => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: PersonListTile(
                    profilePath: item.profilePath,
                    name: item.name,
                    character: item.subtitle,
                    onTap: () => openPerson(item.id),
                  ),
                ),
              },
          ],
        ),
      );
    }

    return GenericCarouselRow(
      title: rowTitle,
      icon: Icons.people,
      theme: CarouselTheme.bentoBox,
      itemCount: items.length,
      height: 290,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      itemBuilder: (context, index) {
        final item = items[index];

        if (item is _DividerItem) {
          return CarouselVerticalSeparator(
            label: item.label,
            isHighlighted: item.isHighlighted,
            color: item.isHighlighted ? AppTheme.accent : null,
            leadingSpacing: index == 0 ? 0 : 8,
            trailingSpacing: 16,
          );
        }

        final person = item as _PersonItem;
        return Padding(
          padding: const EdgeInsets.only(right: 16.0),
          child: PersonCard(
            profilePath: person.profilePath,
            name: person.name,
            character: person.subtitle,
            onTap: () => openPerson(person.id),
          ),
        );
      },
    );
  }
}
