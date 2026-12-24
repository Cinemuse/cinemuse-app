import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:cinemuse_app/features/home/application/home_providers.dart';
import 'package:cinemuse_app/features/profile/application/title_marks_provider.dart';
import 'package:cinemuse_app/features/home/presentation/widgets/continue_watching_row.dart';
import 'package:cinemuse_app/features/home/presentation/widgets/sport_schedule_row.dart';
import 'package:cinemuse_app/features/home/presentation/widgets/hero_section.dart';
import 'package:cinemuse_app/features/home/presentation/widgets/media_row.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/core/presentation/theme/breakpoints.dart';
import 'package:flutter/material.dart';
import 'package:cinemuse_app/features/profile/presentation/widgets/list_action_feedback.dart';
import 'package:cinemuse_app/features/profile/presentation/widgets/list_delete_with_undo.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cinemuse_app/shared/widgets/error_card.dart';
import 'package:cinemuse_app/core/error/error_mappers.dart';
import 'package:cinemuse_app/core/services/system/connectivity_service.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/shared/widgets/offline_banner.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:cinemuse_app/features/profile/application/lists_providers.dart';
import 'package:cinemuse_app/features/profile/application/pinned_list_ids_provider.dart';
import 'package:cinemuse_app/features/profile/domain/user_list.dart';
import 'package:cinemuse_app/features/profile/presentation/widgets/refresh_user_data.dart';
import 'package:cinemuse_app/features/profile/presentation/widgets/list_details_sheet.dart';
import 'package:cinemuse_app/features/navigation/application/nav_providers.dart';
import 'package:cinemuse_app/features/media/application/details_provider.dart';
import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/settings/application/settings_service.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  final FocusNode _heroFocusNode = FocusNode(debugLabel: 'HomeHero');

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
                NavTab.home: () {
                  if (_scrollController.hasClients &&
                      _scrollController.offset > 0) {
                    _scrollController.animateTo(
                      0,
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutCubic,
                    );
                  }
                  _heroFocusNode.requestFocus();
                },
              },
            );
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _heroFocusNode.dispose();
    super.dispose();
  }

  void _showListDetails(BuildContext context, UserList list) {
    ListDetailsSheet.show(
      context,
      list: list,
      onUpdate: list.isSystemList
          ? null
          : (name, description) => runListAction(
              context,
              ref,
              (lists) => lists.updateList(list.id, name, description),
            ),
      onDelete: () => deleteListWithUndo(context, ref, list),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isOffline = ref.watch(
      connectivityProvider.select((c) => c.value == ConnectivityResult.none),
    );
    final showSportSchedule = ref.watch(
      settingsProvider.select((s) => s.showSportSchedule),
    );
    final isMobile = Breakpoints.isCompact(context);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: RefreshIndicator(
        color: theme.colorScheme.primary,
        backgroundColor: theme.colorScheme.surfaceContainer,
        onRefresh: () async {
          await refreshUserData(context, ref);

          if (PlatformInfo.supportsSportSchedule &&
              ref.read(settingsProvider).showSportSchedule) {
            ref.invalidate(sportScheduleProvider);
          }
          ref.invalidate(trendingProvider);
          ref.invalidate(moviesInTheatersProvider);
          ref.invalidate(newMoviesOnStreamingProvider);
          ref.invalidate(newSeriesProvider);
          ref.invalidate(topRatedRecentSeriesProvider);
          ref.read(lovedPicksProvider.notifier).pickAgain();
          ref.invalidate(lovedSuggestionsProvider);
          ref.invalidate(userListsProvider);
          // Small delay to allow animations to complete smoothly
          await Future.delayed(const Duration(milliseconds: 500));
        },
        child: SingleChildScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              if (!isOffline) ...[
                // 1. Hero Section (Top 5 Trending Carousel)
                _HomeHeroSection(focusNode: _heroFocusNode),
              ] else ...[
                // Offline Spacer to account for missing Hero height
                const SizedBox(height: 40),
                OfflineBanner(
                  onRetry: () => ref.invalidate(connectivityProvider),
                ),
              ],

              // 2. Content
              Transform.translate(
                offset: Offset(
                  0,
                  AppTheme.getHeroContentOverlap(
                    isMobile: isMobile,
                    isOffline: isOffline,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Continue Watching
                    const RepaintBoundary(child: ContinueWatchingRow()),

                    // Sports Schedule (online only, like the TMDB rows)
                    if (!isOffline &&
                        PlatformInfo.supportsSportSchedule &&
                        showSportSchedule)
                      const RepaintBoundary(child: SportScheduleRow()),

                    // Pinned Lists & Collections
                    _PinnedListsSection(onShowListDetails: _showListDetails),

                    if (!isOffline) ...[
                      const SizedBox(height: 10),
                      _TmdbRow(
                        title: (l10n) => l10n.homeTrendingNow,
                        source: trendingProvider,
                        skipFirst: true,
                      ),
                      const _LovedRow(kind: MediaKind.movie),
                      const _LovedRow(kind: MediaKind.tv),
                      const SizedBox(height: 16),
                      _TmdbRow(
                        title: (l10n) => l10n.homeMoviesInTheaters,
                        source: moviesInTheatersProvider,
                      ),
                      const SizedBox(height: 16),
                      _TmdbRow(
                        title: (l10n) => l10n.homeNewMoviesOnStreaming,
                        source: newMoviesOnStreamingProvider,
                      ),
                      const SizedBox(height: 16),
                      _TmdbRow(
                        title: (l10n) => l10n.homeNewSeries,
                        source: newSeriesProvider,
                      ),
                      const SizedBox(height: 16),
                      _TmdbRow(
                        title: (l10n) => l10n.homeTopRatedRecentSeries,
                        source: topRatedRecentSeriesProvider,
                      ),
                    ],

                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeHeroSection extends ConsumerWidget {
  final FocusNode focusNode;

  const _HomeHeroSection({required this.focusNode});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trendingAsync = ref.watch(unseenHomeTitlesProvider(trendingProvider));

    return RepaintBoundary(
      child: trendingAsync.when(
        data: (data) =>
            HeroSection(items: data.take(5).toList(), focusNode: focusNode),
        loading: () => SizedBox(
          height: HeroSection.getHeroHeight(context),
          child: const Center(child: CircularProgressIndicator()),
        ),
        error: (err, stack) {
          final mapped = ref.read(errorMapperProvider).map(err);
          return SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.6,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: ErrorCard(
                  error: mapped,
                  onRetry: () => ref.refresh(trendingProvider),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// One of Home's TMDB rows.
class _TmdbRow extends ConsumerWidget {
  final String Function(AppLocalizations l10n) title;
  final FutureProvider<List<MediaItem>> source;
  final bool skipFirst;

  const _TmdbRow({
    required this.title,
    required this.source,
    this.skipFirst = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RepaintBoundary(
      child: MediaRow(
        title: title(AppLocalizations.of(context)!),
        asyncData: ref.watch(unseenHomeTitlesProvider(source)),
        skipFirst: skipFirst,
      ),
    );
  }
}

/// "Movies like X" ([MediaKind.movie]) or "Series like X" ([MediaKind.tv]):
/// TMDB's suggestions for a loved title. Hidden with no loved title of that
/// kind, or nothing left to suggest.
class _LovedRow extends ConsumerWidget {
  final MediaKind kind;

  const _LovedRow({required this.kind});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loved = ref.watch(
      lovedPicksProvider.select(
        (p) => kind == MediaKind.movie ? p.film : p.series,
      ),
    );
    if (loved == null) return const SizedBox.shrink();
    final suggestions = ref.watch(
      unseenHomeTitlesProvider(lovedSuggestionsProvider(kind)),
    );
    if (suggestions.value?.isEmpty ?? false) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context)!;
    final language = ref.watch(settingsProvider.select((s) => s.appLanguage));
    final name = loved.getLocalizedTitle(language) ?? l10n.commonUnknown;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: RepaintBoundary(
        child: MediaRow(
          title: kind == MediaKind.movie
              ? l10n.homeMoviesLike(name)
              : l10n.homeSeriesLike(name),
          asyncData: suggestions,
        ),
      ),
    );
  }
}

class _PinnedListsSection extends ConsumerWidget {
  final void Function(BuildContext context, UserList list) onShowListDetails;

  const _PinnedListsSection({required this.onShowListDetails});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pinnedListIds = ref.watch(pinnedListIdsProvider);
    final pinnedListsAsync = ref.watch(pinnedHomeListsProvider);
    final l10n = AppLocalizations.of(context)!;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        pinnedListsAsync.when(
          data: (pinnedLists) {
            if (pinnedLists.isEmpty) return const SizedBox.shrink();

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                ...pinnedLists.map((list) {
                  final mediaItems = list.items
                      .map((item) => item.toMediaItem())
                      .toList();

                  final title = switch (list.type) {
                    ListType.watchlist => l10n.listWatchLater,
                    ListType.favorites => l10n.listFavorites,
                    _ => list.name,
                  };

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: RepaintBoundary(
                      child: MediaRow(
                        title: title,
                        asyncData: AsyncValue.data(mediaItems),
                        marksPlace: MarksPlace.ofList(list.type),
                        onHeaderTap: () => onShowListDetails(context, list),
                      ),
                    ),
                  );
                }),
              ],
            );
          },
          loading: () => const SizedBox.shrink(),
          error: (err, stack) => const SizedBox.shrink(),
        ),
        ...pinnedListIds
            .where((id) => id.startsWith(UserList.collectionIdPrefix))
            .map((id) => _PinnedCollectionRow(collectionId: id)),
      ],
    );
  }
}

class _PinnedCollectionRow extends ConsumerWidget {
  final String collectionId;
  const _PinnedCollectionRow({required this.collectionId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id =
        int.tryParse(
          collectionId.replaceFirst(UserList.collectionIdPrefix, ''),
        ) ??
        0;
    if (id == 0) return const SizedBox.shrink();

    final asyncData = ref.watch(collectionDetailsProvider(id));

    return asyncData.when(
      data: (collection) {
        if (collection == null || collection.parts.isEmpty) {
          return const SizedBox.shrink();
        }
        final l10n = AppLocalizations.of(context)!;
        final title = collection.name.isNotEmpty
            ? collection.name
            : l10n.collectionTitleFallback;

        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: RepaintBoundary(
            child: MediaRow(
              title: title,
              asyncData: AsyncValue.data(collection.parts),
              onHeaderTap: () => ListDetailsSheet.show(
                context,
                list: UserList.fromCollection(collection, name: title),
              ),
            ),
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
    );
  }
}
