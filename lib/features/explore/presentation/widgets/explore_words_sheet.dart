import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/presentation/theme/breakpoints.dart';
import 'package:cinemuse_app/features/explore/application/explore_providers.dart';
import 'package:cinemuse_app/features/explore/application/explore_sentence.dart';
import 'package:cinemuse_app/features/explore/domain/explore_type.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/app_bottom_sheet.dart';
import 'package:cinemuse_app/shared/widgets/dpad_focusable.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'explore_word_choices.dart';

/// Opens the words sheet at [word].
Future<void> showExploreWordsSheet(BuildContext context, ExploreWord word) =>
    AppBottomSheet.show(
      context: context,
      heightFactor: 0.88,
      child: AppBottomSheet(child: ExploreWordsSheet(initialWord: word)),
    );

/// One sheet for the sentence's five words. On top, the sentence and
/// "Show 24 films", both changing with every press. TV and PC: the words
/// on the left, the buttons of the one with the focus on the right. Phone:
/// every word one under the other, scrolled to [initialWord]. Picks apply
/// at once; Back closes the sheet and keeps them.
class ExploreWordsSheet extends StatelessWidget {
  final ExploreWord initialWord;

  const ExploreWordsSheet({super.key, required this.initialWord});

  @override
  Widget build(BuildContext context) {
    final isCompact = Breakpoints.isCompact(context);
    const padding = EdgeInsets.symmetric(horizontal: 24);
    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(padding: padding, child: _Sentence(isCompact: true)),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppTheme.borderSubtle),
          Expanded(child: _PhoneWords(initialWord: initialWord)),
          Padding(
            padding: padding.add(const EdgeInsets.only(top: 8, bottom: 16)),
            child: const _ShowButton(),
          ),
        ],
      );
    }
    return Padding(
      padding: padding.add(const EdgeInsets.only(bottom: 24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Expanded(child: _Sentence(isCompact: false)),
              SizedBox(width: 24),
              _ShowButton(),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(child: _TvWords(initialWord: initialWord)),
        ],
      ),
    );
  }
}

/// The sentence as it is now, its words in the brand colour; not
/// pressable here.
class _Sentence extends ConsumerWidget {
  final bool isCompact;

  const _Sentence({required this.isCompact});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pieces = ref.watch(exploreSentenceProvider);
    return Text.rich(
      TextSpan(
        style: isCompact
            ? DesktopTypography.exploreSentenceCompactSmall
            : DesktopTypography.exploreSentenceCompact,
        children: [
          for (final (i, piece) in pieces.indexed) ...[
            if (i > 0) const TextSpan(text: ' '),
            TextSpan(
              text: piece.text,
              style: const TextStyle(color: AppTheme.accent),
            ),
          ],
        ],
      ),
    );
  }
}

/// Closes the sheet; says how many titles the choices find, or, in the
/// warning colour, that they find none.
class _ShowButton extends ConsumerWidget {
  const _ShowButton();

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

/// What each word says now ("about heists"), or "Any".
Map<ExploreWord, String> _wordValues(
  List<ExploreSentencePiece> pieces,
  AppLocalizations l10n,
) => {
  for (final word in ExploreWord.values)
    word: pieces.where((p) => p.word == word).map((p) => p.text).join(' '),
}.map((word, text) => MapEntry(word, text.isEmpty ? l10n.exploreAny : text));

/// TV and PC: the words on the left, like Settings; the focus on a word
/// shows its buttons on the right. ▶ goes into them, ◀ from their first
/// column comes back to the word.
class _TvWords extends ConsumerStatefulWidget {
  final ExploreWord initialWord;

  const _TvWords({required this.initialWord});

  @override
  ConsumerState<_TvWords> createState() => _TvWordsState();
}

class _TvWordsState extends ConsumerState<_TvWords> {
  late ExploreWord _word = widget.initialWord;
  final _wordNodes = {
    for (final w in ExploreWord.values)
      w: FocusNode(debugLabel: 'ExploreWordsSheet ${w.name}'),
  };
  final _buttonsNode = FocusNode(
    debugLabel: 'ExploreWordsSheet buttons',
    canRequestFocus: false,
    skipTraversal: true,
  );

  @override
  void dispose() {
    for (final node in _wordNodes.values) {
      node.dispose();
    }
    _buttonsNode.dispose();
    super.dispose();
  }

  void _show(ExploreWord word) {
    if (word != _word) setState(() => _word = word);
  }

  bool _isPress(KeyEvent event) =>
      event is KeyDownEvent || event is KeyRepeatEvent;

  KeyEventResult _onWordKey(ExploreWord word, KeyEvent event) {
    if (!_isPress(event)) return KeyEventResult.ignored;
    final i = word.index;
    final words = ExploreWord.values;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowRight:
        final first = _buttonsNode.traversalDescendants
            .where((n) => n.canRequestFocus)
            .firstOrNull;
        first?.requestFocus();
        return first == null ? KeyEventResult.ignored : KeyEventResult.handled;
      // Straight up and down the list: the arrows' own search could land
      // in the buttons beside it.
      case LogicalKeyboardKey.arrowDown when i < words.length - 1:
        _wordNodes[words[i + 1]]!.requestFocus();
        return KeyEventResult.handled;
      case LogicalKeyboardKey.arrowUp when i > 0:
        _wordNodes[words[i - 1]]!.requestFocus();
        return KeyEventResult.handled;
      default:
        return KeyEventResult.ignored;
    }
  }

  /// ◀ from a button with nothing on its left goes back to the word, not
  /// to whichever word is level with it (that would change the buttons).
  KeyEventResult _onButtonsKey(FocusNode node, KeyEvent event) {
    if (!_isPress(event) || event.logicalKey != LogicalKeyboardKey.arrowLeft) {
      return KeyEventResult.ignored;
    }
    final focused = FocusManager.instance.primaryFocus;
    if (focused == null) return KeyEventResult.ignored;
    final rect = focused.rect;
    final hasLeft = node.traversalDescendants.any(
      (n) =>
          n != focused &&
          n.canRequestFocus &&
          n.rect.right <= rect.left + 1 &&
          n.rect.bottom > rect.top &&
          n.rect.top < rect.bottom,
    );
    if (hasLeft) return KeyEventResult.ignored;
    _wordNodes[_word]!.requestFocus();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final values = _wordValues(ref.watch(exploreSentenceProvider), l10n);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 240,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final word in ExploreWord.values)
                  _WordTab(
                    name: l10n.exploreWordName(word.name),
                    value: values[word]!,
                    isSet: values[word] != l10n.exploreAny,
                    isShown: word == _word,
                    focusNode: _wordNodes[word]!,
                    autofocus: word == widget.initialWord,
                    onShow: () => _show(word),
                    onKeyEvent: (_, event) => _onWordKey(word, event),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 24),
        Expanded(
          child: Focus(
            focusNode: _buttonsNode,
            onKeyEvent: _onButtonsKey,
            child: SingleChildScrollView(
              key: ValueKey(_word),
              // Room for the buttons' focus ring and grow.
              padding: const EdgeInsets.all(8),
              child: ExploreWordChoices(word: _word, isWide: true),
            ),
          ),
        ),
      ],
    );
  }
}

/// A word on the TV's left list: its name and what it says now.
class _WordTab extends StatelessWidget {
  final String name;
  final String value;
  final bool isSet;
  final bool isShown;
  final FocusNode focusNode;
  final bool autofocus;
  final VoidCallback onShow;
  final FocusOnKeyEventCallback onKeyEvent;

  const _WordTab({
    required this.name,
    required this.value,
    required this.isSet,
    required this.isShown,
    required this.focusNode,
    required this.autofocus,
    required this.onShow,
    required this.onKeyEvent,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: DpadFocusable(
        focusNode: focusNode,
        autofocus: autofocus,
        onTap: onShow,
        onFocusChange: (focused) {
          if (focused) onShow();
        },
        onKeyEvent: onKeyEvent,
        borderRadius: AppTheme.radius12,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isShown ? AppTheme.accentSelectedBg : null,
            borderRadius: AppTheme.radius12,
            border: Border.all(
              color: isShown
                  ? AppTheme.accentSelectedBorder
                  : Colors.transparent,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: DesktopTypography.bodySecondary),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DesktopTypography.exploreTileCaption.copyWith(
                  color: isSet ? AppTheme.accent : AppTheme.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Phone: every word one under the other with its buttons, scrolled to
/// [initialWord] on opening.
class _PhoneWords extends ConsumerStatefulWidget {
  final ExploreWord initialWord;

  const _PhoneWords({required this.initialWord});

  @override
  ConsumerState<_PhoneWords> createState() => _PhoneWordsState();
}

class _PhoneWordsState extends ConsumerState<_PhoneWords> {
  final _keys = {for (final w in ExploreWord.values) w: GlobalKey()};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final section = _keys[widget.initialWord]!.currentContext;
      if (mounted && section != null) {
        Scrollable.ensureVisible(section).ignore();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final values = _wordValues(ref.watch(exploreSentenceProvider), l10n);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final word in ExploreWord.values)
            Padding(
              key: _keys[word],
              padding: const EdgeInsets.only(bottom: 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        l10n.exploreWordName(word.name),
                        style: DesktopTypography.subtitle,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          values[word]!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: DesktopTypography.exploreTileCaption.copyWith(
                            color: values[word] == l10n.exploreAny
                                ? AppTheme.textMuted
                                : AppTheme.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ExploreWordChoices(word: word, isWide: false),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
