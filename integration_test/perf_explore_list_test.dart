/// Explore list vs Home rows: arrow-key moves between cards.
///
/// Run with:
/// ```
/// flutter drive --no-dds --driver=test_driver/perf_driver.dart \
///   --target=integration_test/perf_explore_list_test.dart \
///   --profile -d windows --dart-define-from-file=dev_login.json
/// ```
///
/// `--dart-define=KEY_GAP_MS=<ms>` sets the time between presses (150 by
/// default); `--dart-define=PROFILE_BUILDS=true` puts every widget build in
/// the timeline, to count them (the frame times are then not real).
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:window_manager/window_manager.dart';

import 'package:cinemuse_app/features/explore/presentation/pages/explore_list_screen.dart';
import 'package:cinemuse_app/features/explore/presentation/widgets/explore_result_card.dart';
import 'package:cinemuse_app/features/navigation/application/nav_providers.dart';
import 'package:cinemuse_app/shared/widgets/carousels/poster_carousel_row.dart';
import 'package:cinemuse_app/shared/widgets/media_card.dart';

import 'app_test_helpers.dart';

const _gap = Duration(
  milliseconds: int.fromEnvironment('KEY_GAP_MS', defaultValue: 150),
);
const _profileBuilds = bool.fromEnvironment('PROFILE_BUILDS');

final _physicalKeys = {
  LogicalKeyboardKey.arrowDown: PhysicalKeyboardKey.arrowDown,
  LogicalKeyboardKey.arrowUp: PhysicalKeyboardKey.arrowUp,
  LogicalKeyboardKey.arrowLeft: PhysicalKeyboardKey.arrowLeft,
  LogicalKeyboardKey.arrowRight: PhysicalKeyboardKey.arrowRight,
};

Future<void> _press(WidgetTester tester, LogicalKeyboardKey key) => tester
    .sendKeyEvent(key, platform: 'windows', physicalKey: _physicalKeys[key]);

Future<void> _hold(
  WidgetTester tester,
  LogicalKeyboardKey key,
  int times,
) async {
  for (var i = 0; i < times; i++) {
    await _press(tester, key);
    await Future<void>.delayed(_gap);
  }
  await Future<void>.delayed(const Duration(milliseconds: 600));
}

void _focusFirst(WidgetTester tester, Finder card) {
  final focus = tester.widget<Focus>(
    find.descendant(of: card, matching: find.byType(Focus)).first,
  );
  focus.focusNode!.requestFocus();
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const suffix = _profileBuilds ? '_builds' : '';

  testWidgets('Home rows vs Explore list, arrow keys', (tester) async {
    // As the app's own start does: no system title bar. The test doesn't run
    // that start, so it does it here, then maximises the window.
    await windowManager.ensureInitialized();
    await windowManager.setTitleBarStyle(TitleBarStyle.hidden);
    await windowManager.maximize();
    // Without this wait the app could be drawn at the old window size.
    await tester.pump(const Duration(seconds: 1));
    final container = await pumpAppAndLogin(tester);
    await waitForHomeData(tester);
    await tester.pump(const Duration(seconds: 3));
    expect(
      tester.binding.renderViews.first.size,
      tester.view.physicalSize / tester.view.devicePixelRatio,
      reason: 'the app is drawn at the size of the window',
    );

    // Home: the first row's first card.
    _focusFirst(
      tester,
      find
          .descendant(
            of: find.byType(PosterCarouselRow).first,
            matching: find.byType(MediaCard),
          )
          .first,
    );
    await tester.pump(const Duration(milliseconds: 300));
    await _press(tester, LogicalKeyboardKey.arrowLeft); // ring on
    await tester.pump(const Duration(seconds: 1));

    binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
    debugProfileBuildsEnabled = _profileBuilds;
    await binding.traceAction(
      () => _hold(tester, LogicalKeyboardKey.arrowRight, 12),
      reportKey: 'home_right$suffix',
    );
    await binding.traceAction(
      () => _hold(tester, LogicalKeyboardKey.arrowDown, 6),
      reportKey: 'home_down$suffix',
    );
    debugProfileBuildsEnabled = false;
    binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fadePointers;

    // Explore's list, with the filters as they are (popular films).
    container.read(navIndexProvider.notifier).set(NavTab.explore);
    await tester.pump(const Duration(seconds: 1));
    container
        .read(shellNavigatorKeyProvider)
        .currentState!
        .push(
          MaterialPageRoute<void>(builder: (_) => const ExploreListScreen()),
        )
        .ignore();
    await pumpUntil(
      tester,
      () => find.byType(ExploreResultCard).evaluate().length >= 6,
      what: 'Explore results',
    );
    await tester.pump(const Duration(seconds: 3));

    _focusFirst(tester, find.byType(ExploreResultCard).first);
    await tester.pump(const Duration(milliseconds: 300));
    await _press(tester, LogicalKeyboardKey.arrowLeft);
    await tester.pump(const Duration(seconds: 1));

    binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
    debugProfileBuildsEnabled = _profileBuilds;
    await binding.traceAction(
      () => _hold(tester, LogicalKeyboardKey.arrowRight, 5),
      reportKey: 'explore_right$suffix',
    );
    await binding.traceAction(
      () => _hold(tester, LogicalKeyboardKey.arrowDown, 8),
      reportKey: 'explore_down$suffix',
    );
    await binding.traceAction(
      () => _hold(tester, LogicalKeyboardKey.arrowUp, 8),
      reportKey: 'explore_up$suffix',
    );
    debugProfileBuildsEnabled = false;
  });
}
