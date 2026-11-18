import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/features/explore/application/explore_providers.dart';
import 'package:cinemuse_app/features/explore/domain/explore_type.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Closes Explore's words or More filters sheet; says how many titles the
/// choices find, or, in the warning colour, that they find none.
class ExploreShowButton extends ConsumerWidget {
  const ExploreShowButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final results = ref.watch(exploreResultsProvider);
    final isTv = ref.watch(exploreMediaTypeProvider) == ExploreType.tv;
    // While a change loads, the last count stays until the new one comes.
    final count = results.hasError ? null : results.value?.totalCount;
    if (count == 0) {
      return ElevatedButton(
        onPressed: null,
        child: Text(
          l10n.exploreNothingFound,
          style: const TextStyle(color: AppTheme.warning),
        ),
      );
    }
    return ElevatedButton(
      onPressed: () => Navigator.of(context).pop(),
      child: Text(
        count == null
            ? l10n.exploreShow
            : isTv
            ? l10n.exploreShowSeries(count)
            : l10n.exploreShowMovies(count),
      ),
    );
  }
}
