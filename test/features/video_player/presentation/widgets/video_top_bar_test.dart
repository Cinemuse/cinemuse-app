import 'package:cinemuse_app/core/application/l10n_provider.dart';
import 'package:cinemuse_app/features/live_tv/application/live_tv_providers.dart';
import 'package:cinemuse_app/features/live_tv/domain/channel_model.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/video_top_bar.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/l10n/app_localizations_en.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit_video/media_kit_video.dart' as mkv;
import 'package:mocktail/mocktail.dart';

class _MockVideoController extends Mock implements mkv.VideoController {}

final _channel = Channel(lcn: 1, name: 'Rai 1', logo: '');

Future<void> _pumpLiveBar(
  WidgetTester tester, {
  int? playing,
  VoidCallback? onBackPressed,
  FocusNode? backFocusNode,
  VoidCallback? onCastPressed,
  bool isCasting = false,
  FocusNode? castFocusNode,
  VoidCallback? onMoveDown,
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
            backFocusNode: backFocusNode,
            onCastPressed: onCastPressed,
            isCasting: isCasting,
            castFocusNode: castFocusNode,
            onMoveDown: onMoveDown,
          ),
        ),
      ),
    ),
  );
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

    expect(find.byTooltip('Go Back'), findsNothing);
  });

  testWidgets(
    'back button stays visible on keys, Right reaches Cast, Left returns, '
    'Down calls onMoveDown',
    (tester) async {
      final backNode = FocusNode(debugLabel: 'BackNode');
      final castNode = FocusNode(debugLabel: 'CastNode');
      addTearDown(backNode.dispose);
      addTearDown(castNode.dispose);
      var backCalls = 0;
      var castCalls = 0;
      var downCalls = 0;

      await _pumpLiveBar(
        tester,
        onBackPressed: () => backCalls++,
        backFocusNode: backNode,
        onCastPressed: () => castCalls++,
        castFocusNode: castNode,
        onMoveDown: () => downCalls++,
      );
      final back = find.byTooltip('Go Back').hitTestable();
      expect(back, findsOneWidget);

      await tester.tap(back);
      await tester.pump();
      expect(backCalls, 1);

      await tester.tap(find.byIcon(Icons.cast_rounded));
      await tester.pump();
      expect(castCalls, 1);

      backNode.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(castNode.hasFocus, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      expect(backNode.hasFocus, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(downCalls, 1);

      castNode.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(downCalls, 2);
    },
  );
}
