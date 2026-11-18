import 'dart:math' as math;

import 'package:cinemuse_app/core/constants/tmdb_constants.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/presentation/theme/breakpoints.dart';
import 'package:cinemuse_app/features/explore/application/explore_providers.dart';
import 'package:cinemuse_app/features/explore/domain/explore_filters.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/app_bottom_sheet.dart';
import 'package:cinemuse_app/shared/widgets/setting_choice.dart';
import 'package:cinemuse_app/shared/widgets/settings_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'explore_show_button.dart';

/// Opens More filters.
Future<void> showExploreMoreFiltersSheet(BuildContext context) =>
    AppBottomSheet.show(
      context: context,
      // Four short rows: a full TV width would set them far apart.
      constraints: const BoxConstraints(maxWidth: 720),
      child: const AppBottomSheet(child: ExploreMoreFiltersSheet()),
    );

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
    final isCompact = Breakpoints.isCompact(context);
    final filters = ref.watch(exploreFiltersProvider);
    final notifier = ref.read(exploreFiltersProvider.notifier);
    final languages = ref.watch(exploreLanguagesProvider);

    final clear = TextButton(
      onPressed: filters.moreFiltersSet == 0 ? null : notifier.clearMoreFilters,
      child: Text(l10n.exploreClearMoreFilters),
    );
    final rows = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ArrowRow<ExploreOrder>(
          focusNode: _firstRow,
          label: l10n.exploreOrderRow,
          value: filters.order,
          choices: [
            for (final order in ExploreOrder.values)
              SettingsChoice(order, l10n.exploreOrder(order.name)),
          ],
          onChanged: notifier.setOrder,
        ),
        _ArrowRow<int>(
          label: l10n.exploreMinRatingRow,
          value: filters.minRating,
          choices: _atLeast(ExploreFilters.ratingSteps, l10n),
          onChanged: notifier.setMinRating,
        ),
        _ArrowRow<ExploreLength>(
          label: l10n.exploreLengthRow,
          value: filters.length,
          choices: [
            for (final length in ExploreLength.values)
              SettingsChoice(length, l10n.exploreLength(length.name)),
          ],
          onChanged: notifier.setLength,
        ),
        _ArrowRow<int>(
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
    final title = Text(
      l10n.exploreMoreFilters,
      style: DesktopTypography.subtitle,
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        isCompact ? 8 : 24,
        0,
        isCompact ? 8 : 24,
        isCompact ? 16 : 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(child: title),
                clear,
                if (!isCompact) ...[
                  const SizedBox(width: 16),
                  const ExploreShowButton(),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Flexible(child: SingleChildScrollView(child: rows)),
          if (isCompact)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: ExploreShowButton(),
            ),
        ],
      ),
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

/// A Settings row whose value sits between two arrows. The row takes the
/// focus: ◀ ▶ change the value, OK moves to the next one and after the
/// last back to the first. The arrows are for touch and the mouse, so the
/// remote's ▲ ▼ go from row to row, not onto them.
class _ArrowRow<T> extends StatelessWidget {
  final String label;
  final T value;
  final List<SettingsChoice<T>> choices;
  final ValueChanged<T> onChanged;
  final FocusNode? focusNode;

  const _ArrowRow({
    required this.label,
    required this.value,
    required this.choices,
    required this.onChanged,
    this.focusNode,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isCompact = Breakpoints.isCompact(context);
    // A value that isn't one of the steps shows as the first.
    final index = math.max(0, choices.indexWhere((c) => c.value == value));
    final hasPrevious = index > 0;
    final hasNext = index < choices.length - 1;

    KeyEventResult onKey(FocusNode node, KeyEvent event) {
      if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
        return KeyEventResult.ignored;
      }
      // Handled at the ends too: the arrows' own search would leave the row.
      switch (event.logicalKey) {
        case LogicalKeyboardKey.arrowLeft:
          if (hasPrevious) onChanged(choices[index - 1].value);
          return KeyEventResult.handled;
        case LogicalKeyboardKey.arrowRight:
          if (hasNext) onChanged(choices[index + 1].value);
          return KeyEventResult.handled;
        default:
          return KeyEventResult.ignored;
      }
    }

    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: onKey,
      child: SettingsTile(
        label: label,
        focusNode: focusNode,
        onTap: () => onChanged(choices[(index + 1) % choices.length].value),
        trailing: ExcludeFocus(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Arrow(
                icon: Icons.chevron_left,
                tooltip: l10n.explorePreviousValue,
                onPressed: hasPrevious
                    ? () => onChanged(choices[index - 1].value)
                    : null,
              ),
              SizedBox(
                width: isCompact ? 112 : 150,
                child: Text(
                  choices[index].label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: DesktopTypography.settingsValue,
                ),
              ),
              _Arrow(
                icon: Icons.chevron_right,
                tooltip: l10n.exploreNextValue,
                onPressed: hasNext
                    ? () => onChanged(choices[index + 1].value)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One of a row's two round arrows; faded at the end of the list.
class _Arrow extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  const _Arrow({required this.icon, required this.tooltip, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon),
      tooltip: tooltip,
      onPressed: onPressed,
      color: AppTheme.textWhite,
      visualDensity: VisualDensity.compact,
      style: IconButton.styleFrom(
        side: const BorderSide(color: AppTheme.border),
      ),
    );
  }
}
