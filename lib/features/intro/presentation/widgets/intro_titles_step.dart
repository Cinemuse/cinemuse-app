import 'package:cinemuse_app/core/error/error_mappers.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/presentation/theme/breakpoints.dart';
import 'package:cinemuse_app/features/intro/application/intro_titles_provider.dart';
import 'package:cinemuse_app/features/intro/presentation/widgets/intro_poster.dart';
import 'package:cinemuse_app/features/intro/presentation/widgets/intro_step_layout.dart';
import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/media/domain/search_result.dart';
import 'package:cinemuse_app/features/profile/application/lists_providers.dart';
import 'package:cinemuse_app/features/profile/domain/user_list.dart';
import 'package:cinemuse_app/features/profile/presentation/widgets/list_action_feedback.dart';
import 'package:cinemuse_app/features/search/application/search_provider.dart';
import 'package:cinemuse_app/features/search/application/search_state.dart';
import 'package:cinemuse_app/features/settings/application/settings_service.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/dpad_text_box.dart';
import 'package:cinemuse_app/shared/widgets/error_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The intro's third page: posters to put in the Favorites with a press,
/// the well-known ones or a search's results.
class IntroTitlesStep extends ConsumerStatefulWidget {
  const IntroTitlesStep({super.key});

  @override
  ConsumerState<IntroTitlesStep> createState() => _IntroTitlesStepState();
}

class _IntroTitlesStepState extends ConsumerState<IntroTitlesStep> {
  final _searchText = TextEditingController();

  @override
  void dispose() {
    _searchText.dispose();
    super.dispose();
  }

  void _onTextChanged(String text) {
    final search = ref.read(searchProvider.notifier);
    text.trim().isEmpty ? search.clear() : search.onQueryChanged(text);
  }

  void _clearSearch() {
    _searchText.clear();
    ref.read(searchProvider.notifier).clear();
  }

  void _toggle(MediaItem title, {required bool isFound}) {
    if (isFound) ref.read(introFoundTitlesProvider.notifier).add(title);
    // Shows its own error; nothing here waits for it.
    runListAction(
      context,
      ref,
      (lists) => lists.toggleFavorite(title),
    ).ignore();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final search = ref.watch(searchProvider);
    // Back closes the search from outside this page.
    ref.listen(searchProvider.select((s) => s.status), (_, status) {
      if (status == SearchStatus.initial) _searchText.clear();
    });
    final margin = introSideMargin(context);
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(margin, 8, margin, 16),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IntroHeading(
                  title: l10n.introTitlesTitle,
                  description: l10n.introTitlesDesc,
                ),
                const SizedBox(height: 14),
                _SearchField(
                  controller: _searchText,
                  onChanged: _onTextChanged,
                  onSubmitted: ref.read(searchProvider.notifier).search,
                  onClear: _clearSearch,
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          // Room for the focus ring under the last row.
          padding: EdgeInsets.fromLTRB(margin, 0, margin, 8),
          sliver: search.status == SearchStatus.initial
              ? _knownTitles()
              : _results(search, l10n),
        ),
      ],
    );
  }

  Widget _knownTitles() => ref
      .watch(introTitlesProvider)
      .when(
        data: (titles) => _posters(titles, isFound: false),
        loading: () => const SliverToBoxAdapter(child: _Loading()),
        error: (error, _) => SliverToBoxAdapter(
          child: ErrorCard(
            error: ref.read(errorMapperProvider).map(error),
            onRetry: () => retryIntroTitles(ref),
          ),
        ),
      );

  Widget _results(SearchState search, AppLocalizations l10n) {
    if (search.status == SearchStatus.loading) {
      return const SliverToBoxAdapter(child: _Loading());
    }
    if (search.status == SearchStatus.error) {
      return SliverToBoxAdapter(
        child: ErrorCard(
          error: UserFriendlyError(message: search.errorMessage ?? ''),
          onRetry: () => ref.read(searchProvider.notifier).search(search.query),
        ),
      );
    }
    // Only titles can be loved.
    final titles = [
      for (final result in search.results)
        if (result is TitleResult) result.title,
    ];
    if (titles.isEmpty) {
      return SliverToBoxAdapter(
        child: IntroNote(l10n.searchNoResults(search.query)),
      );
    }
    return _posters(titles, isFound: true);
  }

  Widget _posters(List<MediaItem> titles, {required bool isFound}) {
    final l10n = AppLocalizations.of(context)!;
    final language = ref.watch(settingsProvider.select((s) => s.appLanguage));
    return SliverGrid.builder(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: Breakpoints.isCompact(context) ? 3 : 8,
        // Room for the focus ring between the posters.
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 2 / 3,
      ),
      itemCount: titles.length,
      itemBuilder: (context, i) {
        final title = titles[i];
        return Consumer(
          key: ValueKey('${title.mediaType.name}-${title.tmdbId}'),
          builder: (context, ref, _) => IntroPoster(
            title: title.getLocalizedTitle(language) ?? l10n.commonUnknown,
            posterPath: title.posterPath,
            isLoved: ref.watch(
              isInSystemListProvider((
                tmdbId: title.tmdbId,
                mediaType: title.mediaType,
                type: ListType.favorites,
              )),
            ),
            // The remote starts on the posters, not on the search.
            autofocus: i == 0 && !isFound,
            onTap: () => _toggle(title, isFound: isFound),
          ),
        );
      },
    );
  }
}

class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;

  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return DpadTextBox(
      borderRadius: AppTheme.radius12,
      builder: (context, textNode, stopTyping) => TextField(
        controller: controller,
        focusNode: textNode,
        textInputAction: TextInputAction.search,
        style: const TextStyle(color: AppTheme.textWhite),
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        onEditingComplete: stopTyping,
        decoration: InputDecoration(
          hintText: l10n.introSearchHint,
          prefixIcon: const Icon(Icons.search, color: AppTheme.textMuted),
          suffixIcon: ListenableBuilder(
            listenable: controller,
            builder: (context, _) => controller.text.isEmpty
                ? const SizedBox.shrink()
                : IconButton(
                    tooltip: l10n.commonClearSearch,
                    icon: const Icon(Icons.close, color: AppTheme.textMuted),
                    onPressed: onClear,
                  ),
          ),
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 160,
    child: Center(child: CircularProgressIndicator(color: AppTheme.accent)),
  );
}
