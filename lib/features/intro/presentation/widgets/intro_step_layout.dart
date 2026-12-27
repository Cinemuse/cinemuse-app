import 'dart:math' as math;

import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/presentation/theme/breakpoints.dart';
import 'package:flutter/material.dart';

/// The widest the intro's content gets, in the middle of a big screen.
const _maxContentWidth = 1000.0;

/// The space at each side of the intro's content.
double introSideMargin(BuildContext context) => math.max(
  AppTheme.getResponsiveHorizontalPadding(context),
  (MediaQuery.sizeOf(context).width - _maxContentWidth) / 2,
);

class IntroSideMargins extends StatelessWidget {
  final Widget child;

  const IntroSideMargins({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: introSideMargin(context)),
    child: child,
  );
}

/// The buttons at the bottom of a page.
class IntroButtons extends StatelessWidget {
  final List<Widget> children;

  const IntroButtons({super.key, required this.children});

  @override
  Widget build(BuildContext context) => IntroSideMargins(
    child: Padding(
      // A TV may cut the picture's last 5%: 27 of its 540.
      padding: EdgeInsets.only(
        top: 12,
        bottom: Breakpoints.isCompact(context) ? 20 : 28,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        spacing: 12,
        children: children,
      ),
    ),
  );
}

/// A page's title, and the quieter line under it.
class IntroHeading extends StatelessWidget {
  final String title;
  final String? description;

  const IntroHeading({super.key, required this.title, this.description});

  @override
  Widget build(BuildContext context) {
    final description = this.description;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: DesktopTypography.sectionHeader),
        if (description != null) ...[
          const SizedBox(height: 6),
          IntroNote(description),
        ],
      ],
    );
  }
}

class IntroNote extends StatelessWidget {
  final String text;

  const IntroNote(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: DesktopTypography.bodySecondary.copyWith(color: AppTheme.textMuted),
  );
}

/// A page of a few lines, in the middle of the height; it scrolls on a
/// screen too short for it.
class IntroStepLayout extends StatelessWidget {
  final List<Widget> children;

  const IntroStepLayout({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: constraints.maxWidth,
            minHeight: constraints.maxHeight,
          ),
          child: Padding(
            // Room for the focus ring at the top and the bottom.
            padding: EdgeInsets.symmetric(
              horizontal: introSideMargin(context),
              vertical: 8,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}
