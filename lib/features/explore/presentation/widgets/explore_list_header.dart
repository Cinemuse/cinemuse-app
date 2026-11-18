import 'package:cinemuse_app/core/presentation/theme/breakpoints.dart';
import 'package:cinemuse_app/features/explore/application/explore_providers.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/app_back_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'active_filters_list.dart';
import 'explore_filters_button.dart';
import 'explore_more_filters_sheet.dart';
import 'explore_sentence_heading.dart';
import 'explore_words_sheet.dart';

/// The top of Explore's list: Back, the heading sentence (its first word
/// takes the focus), the More filters button (at the right, or under the
/// sentence on a phone) and the active filter chips.
class ExploreListHeader extends ConsumerWidget {
  const ExploreListHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filters = ref.watch(exploreFiltersProvider);
    final filtersNotifier = ref.read(exploreFiltersProvider.notifier);
    final isCompact = Breakpoints.isCompact(context);
    final filterButton = ExploreFiltersButton(
      count: filters.moreFiltersSet,
      onTap: () => showExploreMoreFiltersSheet(context),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppBackButton(onTap: () => Navigator.of(context).pop()),
            const SizedBox(width: 16),
            const Expanded(child: _SentenceHeading()),
            if (!isCompact) ...[const SizedBox(width: 16), filterButton],
          ],
        ),
        if (isCompact) ...[const SizedBox(height: 12), filterButton],
        const SizedBox(height: 16),
        ActiveFiltersList(
          filters: filters,
          onChanged: filtersNotifier.set,
          onClear: filtersNotifier.clear,
        ),
      ],
    );
  }
}

/// The sentence written from the current choices; a word, or the "+",
/// opens the words sheet.
class _SentenceHeading extends ConsumerWidget {
  const _SentenceHeading();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final category = ref.watch(
      exploreFiltersProvider.select((f) => f.category),
    );
    return ExploreSentenceHeading(
      autofocus: true,
      pieces: ref.watch(exploreSentenceProvider),
      categoryName: category == null
          ? null
          : l10n.exploreCategoryName(category.name),
      onWordPressed: (word) => showExploreWordsSheet(context, word),
      onAddPressed: () => showExploreWordsSheet(
        context,
        exploreWordToAdd(ref.read(exploreFiltersProvider)),
      ),
    );
  }
}
