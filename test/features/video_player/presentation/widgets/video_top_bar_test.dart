import 'package:cinemuse_app/core/application/l10n_provider.dart';
import 'package:cinemuse_app/features/live_tv/application/live_tv_providers.dart';
import 'package:cinemuse_app/features/live_tv/domain/channel_model.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/video_top_bar.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/l10n/app_localizations_en.dart';
import 'package:cinemuse_app/shared/widgets/app_back_button.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit_video/media_kit_video.dart' as mkv;
import 'package:mocktail/mocktail.dart';

class _MockVideoController extends Mock implements mkv.VideoController {}

final _channel = Channel(lcn: 1, name: 'Rai 1', logo: '');

/// The top bar of a live channel whose picture is [playing] pixels tall.
Future<void> _pumpLiveBar(
  WidgetTester tester, {
  int? playing,
  VoidCallback? onBackPressed,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        localizationsProvider.overrideWithValue(AppLocalizationsEn()),
        currentProgramProvider.overrideWith((ref, channel) => null),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: VideoTopBar(
            playerState: CinemaPlayerState(
              controller: _MockVideoController(),
              availableStreams: const [],
              currentStream: null,
              title: 'Rai 1',
              isLive: true,
              live: LivePlayback(
                channel: _channel,
                pictureSizes: LivePictureSizes(
                  heights: const [1080, 720],
                  playing: playing,
                ),
              ),
            ),
            params: const PlayerParams('livetv_session', 'livetv'),
            channel: _channel,
            isLive: true,
            onBackPressed: onBackPressed,
          ),
        ),
      ),
    ),
  );
}

Future<void> _moveMouse(WidgetTester tester) async {
  final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await mouse.addPointer(location: const Offset(400, 400));
  await mouse.moveBy(const Offset(100, 0));
  await mouse.removePointer();
  await tester.pump();
}

void main() {
  testWidgets('a live channel shows the picture size on screen now', (
    tester,
  ) async {
    await _pumpLiveBar(tester, playing: 720);

    expect(find.text('Rai 1'), findsOneWidget);
    expect(find.text('720p'), findsOneWidget);
  });

  testWidgets('no size before the picture arrives', (tester) async {
    await _pumpLiveBar(tester);

    expect(find.textContaining(RegExp(r'\d+p$')), findsNothing);
  });

  testWidgets('no back button when onBackPressed is null', (tester) async {
    await _pumpLiveBar(tester);

    expect(find.byType(AppBackButton), findsNothing);
  });

  testWidgets(
    'back button shows on pointer input, calls onBackPressed, and hides on keys',
    (tester) async {
      var calls = 0;
      await _pumpLiveBar(tester, onBackPressed: () => calls++);
      final back = find.byTooltip('Go Back').hitTestable();

      // Default test state is key input (hidden).
      expect(back, findsNothing);

      // Pointer movement reveals it and allows tapping.
      await _moveMouse(tester);
      expect(back, findsOneWidget);

      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(calls, 1);

      // Arrow key hides it again.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(back, findsNothing);
    },
  );
}
