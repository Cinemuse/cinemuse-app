import 'package:cinemuse_app/core/constants/tmdb_constants.dart';
import 'package:cinemuse_app/core/constants/tmdb_image_helper.dart';
import 'package:cinemuse_app/core/error/error_mappers.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/presentation/theme/breakpoints.dart';
import 'package:cinemuse_app/features/explore/application/explore_providers.dart';
import 'package:cinemuse_app/features/explore/domain/explore_filters.dart';
import 'package:cinemuse_app/features/explore/domain/explore_wall_pictures.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/error_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'explore_wall_tiles.dart';

/// Explore's opening screen under its heading: groups of buttons, each
/// starting a new list with only its choice (every film on Netflix, every
/// heist film…). [onOpenList] then opens the list.
class ExploreWall extends ConsumerWidget {
  final VoidCallback onOpenList;

  const ExploreWall({super.key, required this.onOpenList});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final type = ref.watch(exploreMediaTypeProvider);
    final services = ref.watch(exploreServicesProvider);
    final filters = ref.read(exploreFiltersProvider.notifier);

    void start(ExploreFilters choices) {
      filters.start(choices);
      onOpenList();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isWide = width >= Breakpoints.medium;
        final pictureColumns = width >= Breakpoints.large
            ? 6
            : (isWide ? 4 : 2);
        final gap = isWide ? 12.0 : 8.0;

        Widget pictures(List<ExplorePictureTile> tiles) =>
            _TileGrid(columns: pictureColumns, gap: gap, children: tiles);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Section(
              title: l10n.exploreWallServices,
              child: services.when(
                data: (list) => _TileGrid(
                  columns: isWide ? 10 : 5,
                  gap: gap,
                  children: [
                    for (final s in list)
                      ExploreServiceTile(
                        name: s.name,
                        logoUrl: TmdbImageHelper.logoUrl(s.logoPath),
                        onTap: () => start(ExploreFilters(services: [s.id])),
                      ),
                  ],
                ),
                loading: () => const SizedBox(
                  height: 80,
                  child: Center(
                    child: CircularProgressIndicator(color: AppTheme.accent),
                  ),
                ),
                error: (err, _) => ErrorCard(
                  error: ref.watch(errorMapperProvider).map(err),
                  onRetry: () => ref.invalidate(exploreServicesProvider),
                ),
              ),
            ),
            _Section(
              title: l10n.exploreWallCategories,
              child: Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final c in ExploreCategory.values)
                    ExploreTextTile(
                      label: l10n.exploreCategoryName(c.name),
                      onTap: () {
                        filters.openCategory(c);
                        onOpenList();
                      },
                    ),
                ],
              ),
            ),
            _Section(
              title: l10n.exploreWallGenres,
              child: pictures([
                for (final MapEntry(key: id, value: picture)
                    in ExploreWallPictures.genresFor(type).entries)
                  ExplorePictureTile(
                    label: l10n.genreName(id),
                    picturePath: picture,
                    onTap: () => start(ExploreFilters(genres: [id])),
                  ),
              ]),
            ),
            _Section(
              title: l10n.exploreWallThemes,
              child: pictures([
                for (final MapEntry(key: theme, value: picture)
                    in ExploreWallPictures.themes.entries)
                  ExplorePictureTile(
                    label: l10n.exploreThemeName(theme.name),
                    picturePath: picture,
                    onTap: () => start(ExploreFilters(themes: [theme])),
                  ),
              ]),
            ),
            _Section(
              title: l10n.exploreWallDecades,
              child: _TileGrid(
                columns: isWide ? 8 : 4,
                gap: gap,
                children: [
                  for (final decade in [...ExploreChoices.decades, null])
                    ExploreTextTile(
                      label: decade == null
                          ? l10n.exploreBeforeYearName(
                              '${ExploreChoices.olderUpTo + 1}',
                            )
                          : l10n.exploreDecadeName('$decade'),
                      onTap: () => start(ExploreChoices.forDecade(decade)),
                    ),
                ],
              ),
            ),
            _Section(
              title: l10n.exploreWallCountries,
              child: pictures([
                for (final MapEntry(key: code, value: picture)
                    in ExploreWallPictures.countries.entries)
                  ExplorePictureTile(
                    label: l10n.exploreCountryName(code),
                    corner: code,
                    picturePath: picture,
                    onTap: () => start(ExploreFilters(countries: [code])),
                  ),
              ]),
            ),
          ],
        );
      },
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final Widget child;

  const _Section({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: DesktopTypography.subtitle),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// Rows of [columns] equal buttons; the last row keeps the same widths.
class _TileGrid extends StatelessWidget {
  final int columns;
  final double gap;
  final List<Widget> children;

  const _TileGrid({
    required this.columns,
    required this.gap,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var start = 0; start < children.length; start += columns) ...[
          if (start > 0) SizedBox(height: gap),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = start; i < start + columns; i++) ...[
                if (i > start) SizedBox(width: gap),
                Expanded(
                  child: i < children.length
                      ? children[i]
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}
