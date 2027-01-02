import 'package:cinemuse_app/features/media/application/person_providers.dart';
import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/media/domain/person_filters.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/filters_sheet.dart';
import 'package:cinemuse_app/shared/widgets/setting_choice.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The filmography's filters: the role (a row that opens its list), then
/// type, seen and order, each a value between two arrows. Every change
/// applies at once; Back closes the sheet and keeps them.
class PersonFiltersSheet extends ConsumerStatefulWidget {
  final int personId;

  const PersonFiltersSheet({super.key, required this.personId});

  static Future<void> show(BuildContext context, int personId) =>
      FiltersSheet.show(context, PersonFiltersSheet(personId: personId));

  @override
  ConsumerState<PersonFiltersSheet> createState() => _PersonFiltersSheetState();
}

class _PersonFiltersSheetState extends ConsumerState<PersonFiltersSheet> {
  final _firstRow = FocusNode(debugLabel: 'PersonFiltersSheet role');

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
    final id = widget.personId;
    final filters = ref.watch(personFiltersProvider(id));
    final notifier = ref.read(personFiltersProvider(id).notifier);
    final filmography = ref.watch(personFilmographyProvider(id));
    final count = ref.watch(personTitlesProvider(id)).length;

    return FiltersSheet(
      title: l10n.watchHistoryFiltersTitle,
      onClear: filters.changedCount == 0 ? null : notifier.clear,
      showButton: FiltersShowButton(
        label: l10n.personShowTitles(count),
        isEmpty: count == 0,
      ),
      children: [
        SettingsChoiceTile<PersonJob>(
          focusNode: _firstRow,
          label: l10n.personJobRow,
          value: ref.watch(personShownJobProvider(id)),
          choices: [
            for (final MapEntry(key: job, value: titles)
                in filmography.byJob.entries)
              SettingsChoice(
                job,
                l10n.personJobWithCount(
                  l10n.personJob(job.name),
                  titles.length,
                ),
              ),
          ],
          onChanged: notifier.setJob,
        ),
        SettingsArrowTile<MediaKind?>(
          label: l10n.personTypeRow,
          value: filters.type,
          choices: [
            SettingsChoice(null, l10n.watchHistoryAll),
            SettingsChoice(MediaKind.movie, l10n.searchMovies),
            SettingsChoice(MediaKind.tv, l10n.searchSeries),
          ],
          onChanged: notifier.setType,
        ),
        SettingsArrowTile<PersonSeen>(
          label: l10n.personSeenRow,
          value: filters.seen,
          choices: [
            for (final seen in PersonSeen.values)
              SettingsChoice(seen, l10n.personSeenFilter(seen.name)),
          ],
          onChanged: notifier.setSeen,
        ),
        SettingsArrowTile<PersonOrder>(
          label: l10n.exploreOrderRow,
          value: filters.order,
          choices: [
            for (final order in PersonOrder.values)
              SettingsChoice(order, l10n.personOrder(order.name)),
          ],
          onChanged: notifier.setOrder,
        ),
      ],
    );
  }
}
