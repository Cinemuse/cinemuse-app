import 'package:cinemuse_app/core/error/error_mappers.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/features/media/application/person_providers.dart';
import 'package:cinemuse_app/features/media/domain/person.dart';
import 'package:cinemuse_app/features/media/presentation/widgets/media_list_row.dart';
import 'package:cinemuse_app/features/media/presentation/widgets/person_filmography.dart';
import 'package:cinemuse_app/features/media/presentation/widgets/person_header.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/app_back_button.dart';
import 'package:cinemuse_app/shared/widgets/error_view_state.dart';
import 'package:cinemuse_app/shared/widgets/focus_link.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A person's page: who they are, what they are known for, and their
/// filmography.
class PersonDetailsScreen extends ConsumerWidget {
  final int personId;

  const PersonDetailsScreen({super.key, required this.personId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppTheme.primary,
      body: ref
          .watch(personDetailsProvider(personId))
          .when(
            data: (details) =>
                _PersonPage(personId: personId, details: details),
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppTheme.accent),
            ),
            error: (error, _) => ErrorViewState(
              error: ref.watch(errorMapperProvider).map(error),
              onRetry: () => ref.invalidate(personDetailsProvider(personId)),
            ),
          ),
    );
  }
}

class _PersonPage extends ConsumerStatefulWidget {
  final int personId;
  final PersonDetails details;

  const _PersonPage({required this.personId, required this.details});

  @override
  ConsumerState<_PersonPage> createState() => _PersonPageState();
}

class _PersonPageState extends ConsumerState<_PersonPage> {
  final _filtersFocus = FocusNode(debugLabel: 'Person filters');

  @override
  void dispose() {
    _filtersFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final personId = widget.personId;
    final sidePadding = AppTheme.getResponsiveHorizontalPadding(context);
    final knownFor = ref.watch(personKnownForProvider(personId));

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(sidePadding, 24, sidePadding, 32),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppBackButton(onTap: () => Navigator.of(context).pop()),
                const SizedBox(height: 16),
                PersonHeader(details: widget.details),
              ],
            ),
          ),
        ),
        if (knownFor.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: FocusLink(
              down: _filtersFocus,
              child: MediaListRow(
                title: AppLocalizations.of(context)!.personKnownFor,
                items: [for (final t in knownFor) t.title],
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(sidePadding, 24, sidePadding, 16),
            sliver: SliverToBoxAdapter(
              child: PersonFilmographyHeading(
                personId: personId,
                filtersFocus: _filtersFocus,
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: sidePadding),
            sliver: PersonFilmographyGrid(
              personId: personId,
              filtersFocus: _filtersFocus,
            ),
          ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 100)),
      ],
    );
  }
}
