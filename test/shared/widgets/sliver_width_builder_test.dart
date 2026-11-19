import 'package:cinemuse_app/shared/widgets/sliver_width_builder.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<double> widths;
  late ScrollController controller;

  setUp(() {
    widths = [];
    controller = ScrollController();
  });
  tearDown(() => controller.dispose());

  // A grid of 100-wide cells over a tall page, as the poster grids are.
  Widget page() => Directionality(
    textDirection: TextDirection.ltr,
    child: CustomScrollView(
      controller: controller,
      slivers: [
        SliverWidthBuilder(
          builder: (width) {
            widths.add(width);
            return SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: width ~/ 100,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) => Text('$index'),
                childCount: 200,
              ),
            );
          },
        ),
      ],
    ),
  );

  void window(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  int columns(WidgetTester tester) {
    final top = tester.getTopLeft(find.text('0')).dy;
    return [
      for (var i = 0; i < 20; i++)
        if (tester.getTopLeft(find.text('$i')).dy == top) i,
    ].length;
  }

  testWidgets('scrolling builds the grid once', (tester) async {
    window(tester, const Size(800, 600));
    await tester.pumpWidget(page());

    controller.jumpTo(150);
    await tester.pump();
    controller.jumpTo(40);
    await tester.pump();

    expect(widths, [800]);
  });

  testWidgets('a new window width builds it again, with its columns', (
    tester,
  ) async {
    window(tester, const Size(800, 600));
    await tester.pumpWidget(page());
    expect(columns(tester), 8);

    window(tester, const Size(500, 600));
    await tester.pump();

    expect(widths, [800, 500]);
    expect(columns(tester), 5);
  });

  testWidgets('a rebuilt parent (new data) builds it again', (tester) async {
    window(tester, const Size(800, 600));
    await tester.pumpWidget(page());

    await tester.pumpWidget(page());

    expect(widths, [800, 800]);
  });
}
