import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/features/home/presentation/widgets/hero/hero_action_buttons.dart';
import 'package:cinemuse_app/features/home/presentation/widgets/hero/hero_controls_row.dart';
import 'package:cinemuse_app/features/home/presentation/widgets/hero/hero_indicator_dot.dart';
import 'package:cinemuse_app/features/home/presentation/widgets/hero_section.dart';
import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/app_font.dart';
import '../../../../helpers/cursor_helpers.dart';
import '../../../../helpers/offline_lists.dart';
import 'package:cinemuse_app/core/application/provider_retry.dart';

void main() {
  setUpAll(loadAppFont);

  // REV-246: the dots under the hero showed the arrow cursor.
  testWidgets('the hero dots: the hand', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        retry: noProviderRetry,
        overrides: offlineListsOverrides(),
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: HeroSection(
              items: [
                for (var id = 1; id <= 3; id++)
                  MediaItem(
                    tmdbId: id,
                    mediaType: MediaKind.movie,
                    titleEn: 'Movie $id',
                    titleIt: 'Movie $id',
                    updatedAt: DateTime.utc(2026),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    final dots = find.byType(HeroIndicatorDot);
    expect(dots, findsNWidgets(3));
    for (var i = 0; i < 3; i++) {
      await expectHandOver(tester, dots.at(i));
    }
    // Stops the hero's auto-advance timer.
    await tester.pumpWidget(const SizedBox());
  });

  for (final language in ['en', 'it']) {
    for (final textScale in [1.0, 1.3]) {
      testWidgets(
        'phone: the dots and the pause button never cover the buttons '
        '($language, text x$textScale)',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = textScale;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

          for (final width in [
            320.0,
            360.0,
            393.0,
            412.0,
            429.0,
            430.0,
            599.0,
          ]) {
            tester.view.physicalSize = Size(width, 740);
            await tester.pumpWidget(
              ProviderScope(
                key: ValueKey(width),
                retry: noProviderRetry,
                overrides: offlineListsOverrides(),
                child: MaterialApp(
                  theme: AppTheme.darkTheme,
                  locale: Locale(language),
                  localizationsDelegates:
                      AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  home: Scaffold(
                    body: HeroSection(
                      items: [
                        for (var id = 1; id <= 5; id++)
                          MediaItem(
                            tmdbId: id,
                            mediaType: MediaKind.movie,
                            titleEn: 'A long movie title that takes two lines',
                            titleIt:
                                'Un titolo lungo che va su due righe intere',
                            updatedAt: DateTime.utc(2026),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
            await tester.pump(const Duration(seconds: 1));

            final controls = tester.getRect(find.byType(HeroControlsRow));
            final buttons = find.byType(HeroActionButtons);
            for (final button in [
              find.byType(ElevatedButton),
              find.descendant(of: buttons, matching: find.byType(Tooltip)),
            ]) {
              expect(
                controls.overlaps(tester.getRect(button)),
                isFalse,
                reason: 'at $width',
              );
            }
            final hero = tester.getRect(find.byType(HeroSection));
            expect(controls.left, greaterThanOrEqualTo(hero.left));
            expect(controls.right, lessThanOrEqualTo(hero.right));
          }
          // Stops the hero's auto-advance timer.
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }
}
