import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/shared/widgets/dpad_focusable.dart';
import 'package:flutter/material.dart';

/// A pressable word in Explore's headings: the brand colour, dotted
/// underline, in the heading's own [style].
class ExploreWordButton extends StatelessWidget {
  final String text;
  final TextStyle style;
  final VoidCallback onTap;
  final FocusNode? focusNode;
  final FocusOnKeyEventCallback? onKeyEvent;
  final bool autofocus;

  /// Adds a small ▾ after the word: it opens a menu.
  final bool opensMenu;

  const ExploreWordButton({
    super.key,
    required this.text,
    required this.style,
    required this.onTap,
    this.focusNode,
    this.onKeyEvent,
    this.autofocus = false,
    this.opensMenu = false,
  });

  @override
  Widget build(BuildContext context) {
    final word = Text(
      text,
      // Inside a WidgetSpan the heading's style isn't inherited.
      style: style.copyWith(
        color: AppTheme.accent,
        decoration: TextDecoration.underline,
        decorationStyle: TextDecorationStyle.dotted,
        decorationColor: AppTheme.accent,
      ),
    );
    return DpadFocusable(
      focusNode: focusNode,
      autofocus: autofocus,
      onTap: onTap,
      onKeyEvent: onKeyEvent,
      borderRadius: AppTheme.radiusSm,
      child: opensMenu
          ? Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                word,
                Icon(
                  Icons.arrow_drop_down,
                  size: style.fontSize,
                  color: AppTheme.accent,
                ),
              ],
            )
          : word,
    );
  }
}
