import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:cinemuse_app/features/problem_report/presentation/problem_report_sheet.dart';
import 'package:cinemuse_app/features/video_player/application/playing_title_provider.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/player_error_view.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/l10n/app_localizations_en.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _episode = PlayerParams('70523', 'tv', season: 1, episode: 3);

/// [name] is what the player was asked to play, null when it isn't known.
Widget _wrap(Widget child, {String? name}) => ProviderScope(
  overrides: [playingTitleProvider.overrideWith((_, _) => name)],
  child: MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  ),
);

void main() {
  final l10n = AppLocalizationsEn();

  testWidgets('a YouTube error explains it and offers to open YouTube', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        PlayerErrorView(
          params: const PlayerParams('abc', 'youtube'),
          youtubeVideoId: 'abc',
          onRetry: () {},
        ),
      ),
    );

    expect(find.text(l10n.playerYoutubeBlocked), findsOneWidget);
    final openButton = find.ancestor(
      of: find.text(l10n.playerOpenOnYoutube),
      matching: find.bySubtype<ButtonStyleButton>(),
    );
    expect(openButton, findsOneWidget);
    // The main button has the focus, so a remote can press it at once.
    expect(
      Focus.of(tester.element(find.text(l10n.playerOpenOnYoutube))).hasFocus,
      isTrue,
    );
    expect(find.text(l10n.reportProblem), findsNothing);
  });

  testWidgets('another error shows its message and no YouTube button', (
    tester,
  ) async {
    var retried = false;
    await tester.pumpWidget(
      _wrap(
        PlayerErrorView(
          params: _episode,
          message: 'Boom',
          onRetry: () => retried = true,
        ),
      ),
    );

    expect(find.text('Boom'), findsOneWidget);
    expect(find.text(l10n.playerOpenOnYoutube), findsNothing);
    await tester.tap(find.text(l10n.commonRetry));
    expect(retried, isTrue);
  });

  for (final (params, name, title) in [
    (_episode, 'Dark', 'Dark, season 1, episode 3'),
    (_episode, null, 'TMDB 70523, season 1, episode 3'),
    (const PlayerParams('27205', 'movie'), 'Inception', 'Inception'),
    (const PlayerParams('http://x/key', 'livetv'), 'Rai 1', 'Rai 1'),
    (const PlayerParams('http://x/key', 'livetv'), null, null),
  ]) {
    testWidgets('Report a problem opens with "$title" and the error', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          PlayerErrorView(params: params, message: 'Boom', onRetry: () {}),
          name: name,
        ),
      );
      // Retry keeps the focus, so Enter still tries again.
      expect(
        Focus.of(tester.element(find.text(l10n.commonRetry))).hasFocus,
        isTrue,
      );

      await tester.tap(find.text(l10n.reportProblem));
      await tester.pumpAndSettle();
      final sheet = tester.widget<ProblemReportSheet>(
        find.byType(ProblemReportSheet),
      );
      expect(sheet.title, title);
      expect(sheet.error, 'Boom');
    });
  }

  testWidgets('a TV has no Report a problem', (tester) async {
    PlatformInfo.setTvForTesting(true);
    addTearDown(() => PlatformInfo.setTvForTesting(null));
    await tester.pumpWidget(
      _wrap(PlayerErrorView(params: _episode, message: 'Boom', onRetry: () {})),
    );

    expect(find.text('Boom'), findsOneWidget);
    expect(find.text(l10n.reportProblem), findsNothing);
  });
}
