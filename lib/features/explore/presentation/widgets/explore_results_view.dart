import 'package:cinemuse_app/core/error/error_mappers.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/presentation/theme/breakpoints.dart';
import 'package:cinemuse_app/features/explore/application/explore_providers.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/error_card.dart';
import 'package:cinemuse_app/shared/widgets/sliver_width_builder.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'explore_result_card.dart';

/// Explore's side margin: wide screens centre the content at 1600.
double exploreSidePadding(BuildContext context) {
  const maxContentWidth = 1600.0;
  final screenWidth = MediaQuery.sizeOf(context).width;
  return screenWidth > maxContentWidth
      ? (screenWidth - maxContentWidth) / 2 + 24
      : AppTheme.getResponsiveHorizontalPadding(context);
}

/// [header] over Explore's grid (the list's titles, or the People tab's
/// people), loaded page by page as it scrolls, with pull to refresh.
class ExploreResultsView extends ConsumerStatefulWidget {
  final Widget header;

  /// Owned by the caller (the tab scrolls it back to the top).
  final ScrollController controller;

  const ExploreResultsView({
    super.key,
    required this.header,
    required this.controller,
  });

  @override
  ConsumerState<ExploreResultsView> createState() => _ExploreResultsViewState();
}

class _ExploreResultsViewState extends ConsumerState<ExploreResultsView> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(ExploreResultsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onScroll);
      widget.controller.addListener(_onScroll);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll() {
    final controller = widget.controller;
    if (!controller.hasClients) return;
    if (controller.position.pixels >=
        controller.position.maxScrollExtent - 200) {
      ref.read(exploreResultsProvider.notifier).fetchNextPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    final resultsAsync = ref.watch(exploreResultsProvider);
    // A new page may still not fill the screen (big display): check after
    // layout whether the next one is needed, since no scroll event comes.
    ref.listen(exploreResultsProvider, (previous, next) {
      final items = next.value?.items;
      if (items != null && !identical(items, previous?.value?.items)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _onScroll();
        });
      }
    });

    final horizontalPadding = exploreSidePadding(context);

    return RefreshIndicator(
      color: AppTheme.accent,
      backgroundColor: AppTheme.secondary,
      onRefresh: () async {
        ref.invalidate(exploreResultsProvider);
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        controller: widget.controller,
        slivers: [
          SliverToBoxAdapter(
            child: RepaintBoundary(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  20,
                  horizontalPadding,
                  24,
                ),
                child: widget.header,
              ),
            ),
          ),
          resultsAsync.when(
            data: (results) => results.items.isEmpty
                ? _CenteredFill(
                    horizontalPadding: horizontalPadding,
                    child: const _NoResults(),
                  )
                : SliverPadding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    sliver: _ResultsGrid(results: results),
                  ),
            loading: () => _CenteredFill(
              horizontalPadding: horizontalPadding,
              child: const CircularProgressIndicator(color: AppTheme.accent),
            ),
            error: (err, stack) => _CenteredFill(
              horizontalPadding: horizontalPadding,
              child: ErrorCard(
                error: ref.watch(errorMapperProvider).map(err),
                onRetry: () => ref.invalidate(exploreResultsProvider),
                autofocus: true,
              ),
            ),
          ),
          if (resultsAsync.value?.isLoadingMore ?? false)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  24,
                  horizontalPadding,
                  24,
                ),
                child: const Center(
                  child: CircularProgressIndicator(color: AppTheme.accent),
                ),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }
}

/// Fills the space under the header with [child] in the middle.
class _CenteredFill extends StatelessWidget {
  final double horizontalPadding;
  final Widget child;

  const _CenteredFill({required this.horizontalPadding, required this.child});

  @override
  Widget build(BuildContext context) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          child: child,
        ),
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  const _NoResults();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          l10n.searchNoResultsTitle,
          style: const TextStyle(
            color: AppTheme.textWhite,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.searchTryAdjusting,
          style: const TextStyle(color: AppTheme.textMuted),
        ),
      ],
    );
  }
}

class _ResultsGrid extends StatelessWidget {
  final ExploreResults results;

  const _ResultsGrid({required this.results});

  @override
  Widget build(BuildContext context) {
    final items = results.items;

    return SliverWidthBuilder(
      builder: (width) {
        const double itemWidth = 200;
        const double spacing = 12;

        // Three per row on a phone, as in Watch history and the lists.
        final isPhone = width < Breakpoints.compact;
        final crossAxisCount = isPhone
            ? 3
            : ((width + spacing) / (itemWidth + spacing)).floor().clamp(2, 12);

        // Only full rows while a next page can fill the last one; the last
        // page shows everything.
        final fullRows = (items.length ~/ crossAxisCount) * crossAxisCount;
        final displayCount = !results.hasMore || fullRows == 0
            ? items.length
            : fullRows;

        return SliverGrid(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: 16,
            crossAxisSpacing: spacing,
            childAspectRatio: isPhone ? 0.54 : 0.56,
          ),
          delegate: SliverChildBuilderDelegate(
            (context, index) => ExploreResultCard(result: items[index]),
            childCount: displayCount,
          ),
        );
      },
    );
  }
}
