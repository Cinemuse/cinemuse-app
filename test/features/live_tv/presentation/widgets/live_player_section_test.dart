import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit_video/media_kit_video.dart' as mkv;
import 'package:mocktail/mocktail.dart';
import 'package:cinemuse_app/features/live_tv/domain/channel_model.dart';
import 'package:cinemuse_app/features/live_tv/presentation/widgets/live_player_section.dart';
import 'package:cinemuse_app/features/video_player/domain/cast_models.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/core/application/provider_retry.dart';

class _MockVideoController extends Mock implements mkv.VideoController {}

void main() {
  for (final (locale, title, hint) in [
    (
      const Locale('en'),
      'Stream unavailable',
      'This channel may be offline or not available in your country.',
    ),
    (
      const Locale('it'),
      'Stream non disponibile',
      'Questo canale potrebbe essere offline o non disponibile nel tuo paese.',
    ),
  ]) {
    testWidgets('a failed channel says "$title" with a hint, no spinner '
        '(REV-139)', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          retry: noProviderRetry,
          child: MaterialApp(
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: LivePlayerSection(
                channel: const Channel(lcn: 1, name: 'Rai 1', logo: ''),
                // Failed before any stream was picked.
                playerState: AsyncData(
                  CinemaPlayerState(
                    controller: _MockVideoController(),
                    availableStreams: const [],
                    currentStream: null,
                    title: 'Rai 1',
                    error: 'Failed to open http://example.com/live.m3u8',
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text(title), findsOneWidget);
      expect(find.text(hint), findsOneWidget);
      expect(find.textContaining('Failed to open'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  }

  testWidgets('casting shows the Cast state instead of a video widget', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: noProviderRetry,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: LivePlayerSection(
              channel: const Channel(lcn: 1, name: 'Rai 1', logo: ''),
              playerState: AsyncData(
                CinemaPlayerState(
                  controller: _MockVideoController(),
                  availableStreams: const [],
                  currentStream: null,
                  title: 'Rai 1',
                  isLive: true,
                  cast: const CastPlayback(
                    device: CastDeviceInfo(
                      id: 'dev-1',
                      name: 'Bedroom TV',
                      host: '192.168.1.17',
                    ),
                    isPlaying: true,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Casting to Bedroom TV'), findsOneWidget);
    expect(find.byIcon(Icons.cast_connected_rounded), findsOneWidget);
    expect(find.byType(mkv.Video), findsNothing);
  });

  testWidgets('suspended hides video and placeholder while expanded', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: noProviderRetry,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: LivePlayerSection(
              channel: const Channel(lcn: 1, name: 'Rai 1', logo: ''),
              playerState: null,
              isSuspended: true,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(mkv.Video), findsNothing);
    expect(find.text('Select a channel to start watching'), findsNothing);
  });
}
