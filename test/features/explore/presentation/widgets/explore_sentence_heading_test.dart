import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/features/explore/application/explore_sentence.dart';
import 'package:cinemuse_app/features/explore/presentation/widgets/explore_sentence_heading.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/app_font.dart';
import '../../../../helpers/focus_helpers.dart';

const _pieces = <ExploreSentencePiece>[
  (word: ExploreWord.country, text: 'Korean'),
  (word: ExploreWord.what, text: 'thrillers'),
  (word: ExploreWord.theme, text: 'about revenge'),
  (word: ExploreWord.service, text: 'on Netflix'),
  (word: ExploreWord.when, text: 'from the 2000s'),
];

Future<void> _pump(
  WidgetTester tester, {
  double width = 1000,
  String? categoryName,
  ValueChanged<ExploreWord>? onWord,
  VoidCallback? onAdd,
}) => tester.pumpWidget(
  MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: width,
          child: ExploreSentenceHeading(
            pieces: _pieces,
            categoryName: categoryName,
            onWordPressed: onWord ?? (_) {},
            onAddPressed: onAdd ?? () {},
          ),
        ),
      ),
    ),
  ),
);

void main() {
  setUpAll(loadAppFont);

  group('size', () {
    final texts = [for (final p in _pieces) p.text];

    test('a sentence that fits keeps the big size', () {
      expect(
        ExploreSentenceHeading.fittedStyle(
          texts: texts,
          maxWidth: 1400,
          isCompact: false,
        ),
        DesktopTypography.exploreSentence,
      );
    });

    test('past two lines on the TV it takes the smaller size', () {
      // At 360 the big size needs three lines.
      expect(
        ExploreSentenceHeading.fittedStyle(
          texts: texts,
          maxWidth: 360,
          isCompact: false,
        ),
        DesktopTypography.exploreSentenceSmall,
      );
    });

    test('the phone allows three lines before the smaller size', () {
      expect(
        ExploreSentenceHeading.fittedStyle(
          texts: texts,
          maxWidth: 380,
          isCompact: true,
        ),
        DesktopTypography.exploreSentenceCompact,
      );
      expect(
        ExploreSentenceHeading.fittedStyle(
          texts: texts,
          maxWidth: 170,
          isCompact: true,
        ),
        DesktopTypography.exploreSentenceCompactSmall,
      );
    });
  });

  testWidgets('each word says which word was pressed; the + adds one', (
    tester,
  ) async {
    final pressed = <ExploreWord>[];
    var added = 0;
    await _pump(tester, onWord: pressed.add, onAdd: () => added++);

    await tester.tap(find.text('about revenge'));
    await tester.tap(find.text('Korean'));
    await tester.tap(find.byTooltip('Add a word'));

    expect(pressed, [ExploreWord.theme, ExploreWord.country]);
    expect(added, 1);
  });

  testWidgets('the category name shows above the sentence', (tester) async {
    await _pump(tester, categoryName: 'Top rated');
    expect(find.text('Top rated'), findsOneWidget);
    expect(
      tester.getBottomLeft(find.text('Top rated')).dy,
      lessThanOrEqualTo(tester.getTopLeft(find.text('Korean')).dy),
    );
  });

  testWidgets('right and left go word by word in reading order, across '
      'lines, then to the +', (tester) async {
    // Narrow: the sentence takes several lines.
    await _pump(tester, width: 320);
    expect(
      tester.getTopLeft(find.text('from the 2000s')).dy,
      greaterThan(tester.getTopLeft(find.text('Korean')).dy),
    );

    await tabTo(tester, find.text('Korean'));
    for (final next in [
      'thrillers',
      'about revenge',
      'on Netflix',
      'from the 2000s',
    ]) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(isFocused(find.text(next)), isTrue, reason: next);
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(isFocused(find.byIcon(Icons.add)), isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(isFocused(find.text('from the 2000s')), isTrue);
  });

  testWidgets('a long sentence fits on a phone without overflowing', (
    tester,
  ) async {
    await _pump(tester, width: 240);
    expect(tester.takeException(), isNull);
    expect(find.text('from the 2000s'), findsOneWidget);
  });
}
