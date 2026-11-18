import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/presentation/theme/breakpoints.dart';
import 'package:cinemuse_app/features/explore/application/explore_providers.dart';
import 'package:cinemuse_app/features/explore/domain/explore_type.dart';
import 'package:cinemuse_app/features/navigation/application/nav_providers.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/menu/app_menu.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'explore_word_button.dart';

/// Explore's opening heading, "Explore films ▾": the word opens a menu of
/// films, series and people. [trailing] (the Filters button) sits at the
/// right, or under the heading on a phone. Up from the word goes to the
/// navbar.
class ExploreTypeHeading extends ConsumerWidget {
  /// The word's focus, so the navbar can move the focus here.
  final FocusNode wordFocusNode;
  final Widget? trailing;

  const ExploreTypeHeading({
    super.key,
    required this.wordFocusNode,
    this.trailing,
  });

  KeyEventResult _onKey(WidgetRef ref, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey != LogicalKeyboardKey.arrowUp) {
      return KeyEventResult.ignored;
    }
    final focusNavbar = ref.read(topNavbarFocusActionProvider);
    if (focusNavbar == null) return KeyEventResult.ignored;
    focusNavbar();
    return KeyEventResult.handled;
  }

  void _openMenu(BuildContext context, BuildContext anchor, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final notifier = ref.read(exploreMediaTypeProvider.notifier);
    AppMenu.show(
      context: context,
      anchorContext: anchor,
      options: [
        for (final (type, label, icon) in [
          (ExploreType.movie, l10n.searchMovies, Icons.movie_outlined),
          (ExploreType.tv, l10n.searchSeries, Icons.tv_outlined),
          (ExploreType.person, l10n.searchPersons, Icons.person_outline),
        ])
          AppMenuOption(
            icon: icon,
            label: label,
            onTap: () => notifier.select(type),
          ),
      ],
    ).ignore();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final type = ref.watch(exploreMediaTypeProvider);
    final isCompact = Breakpoints.isCompact(context);
    final style = isCompact
        ? DesktopTypography.exploreSentenceCompact
        : DesktopTypography.exploreSentence;

    final heading = Text.rich(
      TextSpan(
        style: style,
        children: [
          TextSpan(text: '${l10n.exploreHeadingLead} '),
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: Builder(
              builder: (anchor) => ExploreWordButton(
                text: l10n.exploreTypeWord(type.name),
                style: style,
                opensMenu: true,
                focusNode: wordFocusNode,
                onKeyEvent: (_, event) => _onKey(ref, event),
                onTap: () => _openMenu(context, anchor, ref),
              ),
            ),
          ),
        ],
      ),
    );

    final trailing = this.trailing;
    if (trailing == null) return heading;
    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [heading, const SizedBox(height: 12), trailing],
      );
    }
    return Row(
      children: [
        Expanded(child: heading),
        const SizedBox(width: 16),
        trailing,
      ],
    );
  }
}
