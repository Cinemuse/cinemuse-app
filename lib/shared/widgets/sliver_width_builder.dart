import 'package:flutter/widgets.dart';

/// A sliver built from the width it gets, like [SliverLayoutBuilder], but
/// built again only when that width changes or this widget is rebuilt.
///
/// A sliver's constraints hold the scroll position, so [SliverLayoutBuilder]
/// builds on every frame of a scroll: a grid built there is a new grid each
/// frame, and every card on screen is built again from scratch.
class SliverWidthBuilder extends StatefulWidget {
  /// Builds the sliver for a [width]. It gets no context on purpose: what it
  /// reads comes from the parent's, so a change there rebuilds this widget.
  final Widget Function(double width) builder;

  const SliverWidthBuilder({super.key, required this.builder});

  @override
  State<SliverWidthBuilder> createState() => _SliverWidthBuilderState();
}

class _SliverWidthBuilderState extends State<SliverWidthBuilder> {
  double? _width;
  Widget? _sliver;

  @override
  void didUpdateWidget(SliverWidthBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sliver = null;
  }

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.crossAxisExtent;
      // The same widget as last time: Flutter keeps the built cards as they
      // are.
      if (_sliver == null || width != _width) {
        _width = width;
        _sliver = widget.builder(width);
      }
      return _sliver!;
    },
  );
}
