import 'package:cinemuse_app/features/explore/application/explore_providers.dart';
import 'package:cinemuse_app/features/explore/domain/explore_filters.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'filter_range_slider.dart';

/// The years slider; an end left at its limit is no limit.
class RangeFiltersSection extends ConsumerWidget {
  const RangeFiltersSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final filters = ref.watch(exploreFiltersProvider);
    const first = ExploreChoices.firstYear;
    final last = ExploreChoices.lastYear;

    return FilterRangeSlider(
      min: first.toDouble(),
      max: last.toDouble(),
      values: RangeValues(
        (filters.fromYear ?? first).toDouble(),
        (filters.toYear ?? last).toDouble(),
      ),
      onChanged: (v) {
        final from = v.start.round();
        final to = v.end.round();
        ref
            .read(exploreFiltersProvider.notifier)
            .setYears(from == first ? null : from, to == last ? null : to);
      },
      label: l10n.searchYearRange,
      formatValue: (v) => '${v.start.round()} - ${v.end.round()}',
      icon: Icons.calendar_today_outlined,
    );
  }
}
