import 'package:cinemuse_app/core/constants/tmdb_constants.dart';
import 'package:cinemuse_app/features/explore/application/explore_providers.dart';
import 'package:cinemuse_app/features/explore/domain/explore_filters.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/filters_sheet.dart';
import 'package:cinemuse_app/shared/widgets/setting_choice.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'explore_show_button.dart';

/// Opens More filters.
Future<void> showExploreMoreFiltersSheet(BuildContext context) =>
    FiltersSheet.show(context, const ExploreMoreFiltersSheet());

/// What the sentence can't say: order, rating, length and votes, each a
/// value between two arrows (◀ ▶ on the remote, a tap on the phone), and
/// the original language, a row that opens its list like Settings. Every
/// change applies at once; Back closes the sheet and keeps them.
class ExploreMoreFiltersSheet extends ConsumerStatefulWidget {
  const ExploreMoreFiltersSheet({super.key});

  @override
  ConsumerState<ExploreMoreFiltersSheet> createState() =>
      _ExploreMoreFiltersSheetState();
}

class _ExploreMoreFiltersSheetState
    extends ConsumerState<ExploreMoreFiltersSheet> {
  final _firstRow = FocusNode(debugLabel: 'ExploreMoreFiltersSheet order');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _firstRow.requestFocus();
    });
  }

  @override
  void dispose() {
    _firstRow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final filters = ref.watch(exploreFiltersProvider);
    final notifier = ref.read(exploreFiltersProvider.notifier);
    final languages = ref.watch(exploreLanguagesProvider);

    return FiltersSheet(
      title: l10n.exploreMoreFilters,
      onClear: filters.moreFiltersSet == 0 ? null : notifier.clearMoreFilters,
      showButton: const ExploreShowButton(),
      children: [
        SettingsArrowTile<ExploreOrder>(
          focusNode: _firstRow,
          label: l10n.exploreOrderRow,
          value: filters.order,
          choices: [
            for (final order in ExploreOrder.values)
              SettingsChoice(order, l10n.exploreOrder(order.name)),
          ],
          onChanged: notifier.setOrder,
        ),
        SettingsArrowTile<int>(
          label: l10n.exploreMinRatingRow,
          value: filters.minRating,
          choices: _atLeast(ExploreFilters.ratingSteps, l10n),
          onChanged: notifier.setMinRating,
        ),
        SettingsArrowTile<ExploreLength>(
          label: l10n.exploreLengthRow,
          value: filters.length,
          choices: [
            for (final length in ExploreLength.values)
              SettingsChoice(length, l10n.exploreLength(length.name)),
          ],
          onChanged: notifier.setLength,
        ),
        SettingsArrowTile<int>(
          label: l10n.exploreMinVotesRow,
          value: filters.minVotes,
          choices: _atLeast(ExploreFilters.voteSteps, l10n),
          onChanged: notifier.setMinVotes,
        ),
        SettingsChoiceTile<String?>(
          label: l10n.exploreLanguageRow,
          value: filters.language,
          choices: [
            SettingsChoice(null, l10n.exploreAny),
            for (final code in languages)
              SettingsChoice(code, l10n.languageName(code)),
          ],
          onChanged: notifier.setLanguage,
          showDivider: false,
        ),
      ],
    );
  }

  /// "Any", then "7+", "1,000+"…
  static List<SettingsChoice<int>> _atLeast(
    List<int> steps,
    AppLocalizations l10n,
  ) => [
    for (final step in steps)
      SettingsChoice(
        step,
        step == 0 ? l10n.exploreAny : l10n.exploreAtLeast(step),
      ),
  ];
}
