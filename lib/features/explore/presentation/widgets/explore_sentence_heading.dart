import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/presentation/theme/breakpoints.dart';
import 'package:cinemuse_app/features/explore/application/explore_sentence.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/dpad_focusable.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The list's heading: the sentence of pressable words and one "+", with
/// the category's name small above it. Two lines at most on the TV and the
/// PC, three on the phone; past that it takes the smaller size. With the
/// remote, ◀ ▶ go from word to word in reading order, across lines too.
class ExploreSentenceHeading extends StatefulWidget {
  final List<ExploreSentencePiece> pieces;
  final String? categoryName;
  final ValueChanged<ExploreWord> onWordPressed;
  final VoidCallback onAddPressed;

  const ExploreSentenceHeading({
    super.key,
    required this.pieces,
    required this.onWordPressed,
    required this.onAddPressed,
    this.categoryName,
  });

  /// The big size when the sentence fits in its lines at [maxWidth], else
  /// the smaller one.
  static TextStyle fittedStyle({
    required List<String> texts,
    required double maxWidth,
    required bool isCompact,
    TextScaler textScaler = TextScaler.noScaling,
  }) {
    final (big, small, maxLines) = isCompact
        ? (
            DesktopTypography.exploreSentenceCompact,
            DesktopTypography.exploreSentenceCompactSmall,
            3,
          )
        : (
            DesktopTypography.exploreSentence,
            DesktopTypography.exploreSentenceSmall,
            2,
          );
    final plus = _plusSize(big, textScaler);
    final painter = TextPainter(
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
      text: TextSpan(
        style: big,
        children: [
          // A word never breaks inside, as on screen.
          TextSpan(text: texts.map(_unbreakable).join(' ')),
          const TextSpan(text: ' '),
          const WidgetSpan(child: SizedBox.shrink()),
        ],
      ),
    );
    painter.setPlaceholderDimensions([
      PlaceholderDimensions(
        size: Size.square(plus),
        alignment: PlaceholderAlignment.middle,
      ),
    ]);
    painter.layout(maxWidth: maxWidth);
    final lines = painter.computeLineMetrics().length;
    painter.dispose();
    return lines <= maxLines ? big : small;
  }

  static String _unbreakable(String text) => text.replaceAll(' ', ' ');

  static double _plusSize(TextStyle style, TextScaler scaler) =>
      scaler.scale(style.fontSize!) * 1.1;

  @override
  State<ExploreSentenceHeading> createState() => _ExploreSentenceHeadingState();
}

class _ExploreSentenceHeadingState extends State<ExploreSentenceHeading> {
  // One per word, then the "+": ◀ ▶ move along this list.
  final List<FocusNode> _nodes = [];

  void _fitNodes() {
    final wanted = widget.pieces.length + 1;
    while (_nodes.length < wanted) {
      _nodes.add(FocusNode(debugLabel: 'ExploreSentence${_nodes.length}'));
    }
    while (_nodes.length > wanted) {
      _nodes.removeLast().dispose();
    }
  }

  @override
  void dispose() {
    for (final node in _nodes) {
      node.dispose();
    }
    super.dispose();
  }

  KeyEventResult _onKey(int index, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final step = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowRight => 1,
      LogicalKeyboardKey.arrowLeft => -1,
      _ => 0,
    };
    final next = index + step;
    // Past the ends the arrows move the usual way, out of the heading.
    if (step == 0 || next < 0 || next >= _nodes.length) {
      return KeyEventResult.ignored;
    }
    _nodes[next].requestFocus();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    _fitNodes();
    final l10n = AppLocalizations.of(context)!;
    final isCompact = Breakpoints.isCompact(context);
    final scaler = MediaQuery.textScalerOf(context);
    final pieces = widget.pieces;

    return LayoutBuilder(
      builder: (context, constraints) {
        final style = ExploreSentenceHeading.fittedStyle(
          texts: [for (final p in pieces) p.text],
          maxWidth: constraints.maxWidth,
          isCompact: isCompact,
          textScaler: scaler,
        );
        final category = widget.categoryName;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (category != null) ...[
              Text(category, style: DesktopTypography.captionMeta),
              const SizedBox(height: 4),
            ],
            Text.rich(
              TextSpan(
                style: style,
                children: [
                  for (var i = 0; i < pieces.length; i++) ...[
                    if (i > 0) const TextSpan(text: ' '),
                    WidgetSpan(
                      alignment: PlaceholderAlignment.baseline,
                      baseline: TextBaseline.alphabetic,
                      child: _Word(
                        text: pieces[i].text,
                        style: style,
                        focusNode: _nodes[i],
                        onTap: () => widget.onWordPressed(pieces[i].word),
                        onKeyEvent: (_, event) => _onKey(i, event),
                      ),
                    ),
                  ],
                  const TextSpan(text: ' '),
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: _AddButton(
                      size: ExploreSentenceHeading._plusSize(style, scaler),
                      tooltip: l10n.exploreAddWord,
                      focusNode: _nodes.last,
                      onTap: widget.onAddPressed,
                      onKeyEvent: (_, event) => _onKey(pieces.length, event),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Word extends StatelessWidget {
  final String text;
  final TextStyle style;
  final FocusNode focusNode;
  final VoidCallback onTap;
  final FocusOnKeyEventCallback onKeyEvent;

  const _Word({
    required this.text,
    required this.style,
    required this.focusNode,
    required this.onTap,
    required this.onKeyEvent,
  });

  @override
  Widget build(BuildContext context) {
    return DpadFocusable(
      focusNode: focusNode,
      onTap: onTap,
      onKeyEvent: onKeyEvent,
      borderRadius: AppTheme.radiusSm,
      child: Text(
        text,
        // Inside a WidgetSpan the sentence's style isn't inherited.
        style: style.copyWith(
          color: AppTheme.accent,
          decoration: TextDecoration.underline,
          decorationStyle: TextDecorationStyle.dotted,
          decorationColor: AppTheme.accent,
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  final double size;
  final String tooltip;
  final FocusNode focusNode;
  final VoidCallback onTap;
  final FocusOnKeyEventCallback onKeyEvent;

  const _AddButton({
    required this.size,
    required this.tooltip,
    required this.focusNode,
    required this.onTap,
    required this.onKeyEvent,
  });

  @override
  Widget build(BuildContext context) {
    return DpadFocusable(
      focusNode: focusNode,
      onTap: onTap,
      onKeyEvent: onKeyEvent,
      tooltip: tooltip,
      borderRadius: AppTheme.radiusFull,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppTheme.accent),
        ),
        child: Icon(Icons.add, size: size * 0.7, color: AppTheme.accent),
      ),
    );
  }
}
