import 'package:cinemuse_app/core/constants/tmdb_constants.dart';
import 'package:cinemuse_app/core/constants/tmdb_image_helper.dart';
import 'package:cinemuse_app/core/error/error_mappers.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/features/explore/application/explore_providers.dart';
import 'package:cinemuse_app/features/explore/application/explore_sentence.dart';
import 'package:cinemuse_app/features/explore/domain/explore_filters.dart';
import 'package:cinemuse_app/features/explore/domain/explore_type.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/error_card.dart';
import 'package:cinemuse_app/shared/widgets/setting_choice.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'explore_wall_tiles.dart';

/// One word's buttons in the words sheet; a press picks or un-picks at
/// once. [isWide] is the TV and PC layout, with more buttons a row.
class ExploreWordChoices extends ConsumerWidget {
  final ExploreWord word;
  final bool isWide;

  const ExploreWordChoices({
    super.key,
    required this.word,
    required this.isWide,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final filters = ref.watch(exploreFiltersProvider);
    final notifier = ref.read(exploreFiltersProvider.notifier);

    ExploreTileGrid grid(int wide, int narrow, List<Widget> tiles) =>
        ExploreTileGrid(
          columns: isWide ? wide : narrow,
          // Room for the focus ring between the buttons.
          gap: isWide ? 12 : 8,
          children: tiles,
        );

    return switch (word) {
      ExploreWord.what => _What(grid: grid),
      ExploreWord.country => grid(4, 2, [
        for (final code in ExploreChoices.countries)
          ExploreTextTile(
            grows: false,
            label: l10n.exploreCountryName(code),
            isPicked: filters.countries.contains(code),
            onTap: () => notifier.toggleCountry(code),
          ),
      ]),
      ExploreWord.theme => grid(3, 2, [
        for (final theme in ExploreTheme.values)
          ExploreTextTile(
            grows: false,
            label: l10n.exploreThemeName(theme.name),
            isPicked: filters.themes.contains(theme),
            onTap: () => notifier.toggleTheme(theme),
          ),
      ]),
      ExploreWord.service =>
        ref
            .watch(exploreServicesProvider)
            .when(
              data: (services) => grid(5, 5, [
                for (final s in services)
                  ExploreServiceTile(
                    name: s.name,
                    logoUrl: TmdbImageHelper.logoUrl(s.logoPath),
                    isPicked: filters.services.contains(s.id),
                    grows: false,
                    onTap: () => notifier.toggleService(s.id),
                  ),
              ]),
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
      ExploreWord.when => _When(grid: grid),
    };
  }
}

typedef _Grid = ExploreTileGrid Function(int wide, int narrow, List<Widget>);

/// Films or series, then the genres they have.
class _What extends ConsumerWidget {
  final _Grid grid;

  const _What({required this.grid});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final type = ref.watch(exploreMediaTypeProvider);
    final genres = ref.watch(exploreFiltersProvider.select((f) => f.genres));
    final notifier = ref.read(exploreFiltersProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        grid(2, 2, [
          for (final (t, label) in [
            (ExploreType.movie, l10n.searchMovies),
            (ExploreType.tv, l10n.searchSeries),
          ])
            ExploreTextTile(
              grows: false,
              label: label,
              isPicked: type == t,
              onTap: () =>
                  ref.read(exploreMediaTypeProvider.notifier).select(t),
            ),
        ]),
        const SizedBox(height: 16),
        grid(4, 2, [
          for (final id in ExploreChoices.genreIdsFor(type))
            ExploreTextTile(
              grows: false,
              label: l10n.genreName(id),
              isPicked: genres.contains(id),
              onTap: () => notifier.toggleGenre(id),
            ),
        ]),
      ],
    );
  }
}

/// The decades, then From and To, each a row that opens its list of
/// years.
class _When extends ConsumerWidget {
  final _Grid grid;

  const _When({required this.grid});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final filters = ref.watch(exploreFiltersProvider);
    final notifier = ref.read(exploreFiltersProvider.notifier);
    final years = [
      SettingsChoice<int?>(null, l10n.exploreAny),
      for (final y in ExploreChoices.years) SettingsChoice<int?>(y, '$y'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        grid(4, 4, [
          for (final decade in [null, ...ExploreChoices.decades])
            ExploreTextTile(
              grows: false,
              label: decade == null
                  ? l10n.exploreBeforeYearName(
                      '${ExploreChoices.olderUpTo + 1}',
                    )
                  : l10n.exploreDecadeName('$decade'),
              isPicked: filters.isDecade(decade),
              onTap: () => notifier.toggleDecade(decade),
            ),
        ]),
        const SizedBox(height: 12),
        SettingsChoiceTile<int?>(
          label: l10n.exploreFromYearRow,
          value: filters.fromYear,
          choices: years,
          onChanged: notifier.setFromYear,
        ),
        SettingsChoiceTile<int?>(
          label: l10n.exploreToYearRow,
          value: filters.toYear,
          choices: years,
          onChanged: notifier.setToYear,
          showDivider: false,
        ),
      ],
    );
  }
}
