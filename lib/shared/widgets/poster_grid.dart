import 'package:cinemuse_app/core/presentation/theme/breakpoints.dart';
import 'package:cinemuse_app/shared/widgets/focus_link.dart';
import 'package:cinemuse_app/shared/widgets/sliver_width_builder.dart';
import 'package:flutter/widgets.dart';

/// A sliver grid of poster cards (`MediaCard`): three per row on a phone, as
/// many 200 px wide ones as fit elsewhere.
class PosterGrid extends StatelessWidget {
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  /// Leaves out a last row that isn't full, unless it is the only one.
  final bool onlyFullRows;

  /// Whether the cards have a line under their title, which makes them taller.
  final bool hasSubtitles;

  /// Where ▲ goes from the first row (see [FocusLink]).
  final FocusNode? above;

  const PosterGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.onlyFullRows = false,
    this.hasSubtitles = false,
    this.above,
  });

  static const double _itemWidth = 200;
  static const double _spacing = 12;
  static const double _subtitleHeight = 18;

  @override
  Widget build(BuildContext context) {
    final subtitleHeight = hasSubtitles
        ? MediaQuery.textScalerOf(context).scale(_subtitleHeight)
        : 0.0;
    return SliverWidthBuilder(
      builder: (width) {
        // As in Watch history and the lists.
        final isPhone = width < Breakpoints.compact;
        final crossAxisCount = isPhone
            ? 3
            : ((width + _spacing) / (_itemWidth + _spacing)).floor().clamp(
                2,
                12,
              );
        final cardWidth =
            (width - _spacing * (crossAxisCount - 1)) / crossAxisCount;
        final fullRows = (itemCount ~/ crossAxisCount) * crossAxisCount;
        final count = !onlyFullRows || fullRows == 0 ? itemCount : fullRows;

        return SliverGrid(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: 16,
            crossAxisSpacing: _spacing,
            mainAxisExtent:
                cardWidth / (isPhone ? 0.54 : 0.56) + subtitleHeight,
          ),
          delegate: SliverChildBuilderDelegate(
            (context, index) => FocusLink(
              up: index < crossAxisCount ? above : null,
              isRowStart: index % crossAxisCount == 0,
              isRowEnd:
                  index % crossAxisCount == crossAxisCount - 1 ||
                  index == count - 1,
              child: itemBuilder(context, index),
            ),
            childCount: count,
          ),
        );
      },
    );
  }
}
