import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/services/system/connectivity_service.dart';
import 'package:cinemuse_app/features/explore/application/explore_providers.dart';
import 'package:cinemuse_app/features/explore/domain/explore_filters.dart';
import 'package:cinemuse_app/features/explore/domain/explore_type.dart';
import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/media/presentation/media_details_screen.dart';
import 'package:cinemuse_app/features/navigation/application/nav_providers.dart';
import 'package:cinemuse_app/features/navigation/application/web_address_sync.dart';
import 'package:cinemuse_app/features/navigation/domain/web_route.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/filters_button.dart';
import 'package:cinemuse_app/shared/widgets/heading_button.dart';
import 'package:cinemuse_app/shared/widgets/offline_placeholder.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../widgets/explore_results_view.dart';
import '../widgets/explore_type_heading.dart';
import '../widgets/explore_wall.dart';
import 'explore_list_screen.dart';

/// The Explore tab: the heading "Explore films ▾", then the wall of
/// buttons (films and series) or the popular people's grid.
class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  final ScrollController _scrollController = ScrollController();
  final FocusNode _headingFocusNode = FocusNode(debugLabel: 'ExploreHeading');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref
            .read(pageContentFocusActionsProvider.notifier)
            .update(
              (map) => {
                ...map,
                NavTab.explore: () {
                  if (_scrollController.hasClients &&
                      _scrollController.offset > 0) {
                    _scrollController.animateTo(
                      0,
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutCubic,
                    );
                  }
                  _headingFocusNode.requestFocus();
                },
              },
            );
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _headingFocusNode.dispose();
    super.dispose();
  }

  void _openList({bool showMoreFilters = false}) {
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            settings: RouteSettings(
              name: ref.read(webAddressSyncProvider).exploreListPath,
            ),
            builder: (_) =>
                ExploreListScreen(showMoreFiltersOnOpen: showMoreFilters),
          ),
        )
        .ignore();
  }

  Future<void> _openSurprise(MediaKind kind) async {
    final title = await ref.read(exploreSurpriseProvider.notifier).pick(kind);
    // Not over a list or a menu opened meanwhile.
    if (title == null ||
        !mounted ||
        !(ModalRoute.of(context)?.isCurrent ?? false)) {
      return;
    }
    final id = title.tmdbId.toString();
    final type = title.mediaType.name;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: AppWebRoute.mediaDetailsPath(id, type)),
        builder: (_) => MediaDetailsScreen(mediaId: id, mediaType: type),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final connectivity = ref.watch(connectivityProvider);
    if (connectivity.value == ConnectivityResult.none) {
      return OfflinePlaceholder(
        onRetry: () => ref.invalidate(connectivityProvider),
      );
    }

    final type = ref.watch(exploreMediaTypeProvider);
    if (type == ExploreType.person) {
      return Scaffold(
        backgroundColor: AppTheme.primary,
        body: ExploreResultsView(
          controller: _scrollController,
          header: ExploreTypeHeading(wordFocusNode: _headingFocusNode),
        ),
      );
    }

    final l10n = AppLocalizations.of(context)!;
    final kind = type == ExploreType.tv ? MediaKind.tv : MediaKind.movie;
    final sidePadding = exploreSidePadding(context);
    return Scaffold(
      backgroundColor: AppTheme.primary,
      body: SingleChildScrollView(
        controller: _scrollController,
        padding: EdgeInsets.fromLTRB(sidePadding, 20, sidePadding, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExploreTypeHeading(
              wordFocusNode: _headingFocusNode,
              trailing: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  // Its own Consumer: the spinner must not redraw the wall.
                  Consumer(
                    builder: (_, ref, _) => HeadingButton(
                      icon: Icons.casino_outlined,
                      label: l10n.exploreSurpriseMe,
                      isBusy: ref.watch(exploreSurpriseProvider),
                      onTap: () => _openSurprise(kind).ignore(),
                    ),
                  ),
                  FiltersButton(
                    label: l10n.exploreMoreFilters,
                    onTap: () {
                      ref
                          .read(exploreFiltersProvider.notifier)
                          .start(const ExploreFilters());
                      _openList(showMoreFilters: true);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            ExploreWall(onOpenList: _openList),
          ],
        ),
      ),
    );
  }
}
