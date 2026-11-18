import 'dart:async';

import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/next_episode_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/focus_helpers.dart';
import 'package:cinemuse_app/features/media/domain/series_domain_service.dart';
import 'package:cinemuse_app/core/application/provider_retry.dart';

class _MockPlayer extends Mock implements Player {}

class _MockPlayerStream extends Mock implements PlayerStream {}

class _MockPlayerState extends Mock implements PlayerState {}

class _MockVideoController extends Mock implements VideoController {}

/// A 45-minute episode at 10:00, whose position [position] moves.
VideoController _episodeAt10Minutes(StreamController<Duration> position) {
  final player = _MockPlayer();
  final stream = _MockPlayerStream();
  final state = _MockPlayerState();
  final controller = _MockVideoController();
  when(() => player.stream).thenReturn(stream);
  when(() => player.state).thenReturn(state);
  when(() => stream.position).thenAnswer((_) => position.stream);
  when(() => state.position).thenReturn(const Duration(minutes: 10));
  when(() => state.duration).thenReturn(const Duration(minutes: 45));
  when(() => controller.player).thenReturn(player);
  return controller;
}

// REV-289: the big "Next episode" button takes the focus when it slides in
// (Enter plays the next episode) and can't be focused while hidden.
void main() {
  testWidgets('slides in while a panel is open over the player: the focus '
      'stays in the panel, Enter does not play the next episode', (
    tester,
  ) async {
    final position = StreamController<Duration>();
    addTearDown(position.close);
    final controller = _episodeAt10Minutes(position);
    final navigator = GlobalKey<NavigatorState>();
    var nextPlayed = 0;

    await tester.pumpWidget(
      ProviderScope(
        retry: noProviderRetry,
        child: MaterialApp(
          navigatorKey: navigator,
          home: Scaffold(
            body: Stack(
              children: [
                NextEpisodeOverlay(
                  playerState: CinemaPlayerState(
                    controller: controller,
                    availableStreams: const [],
                    currentStream: null,
                    title: 'Show',
                    nextEpisode: NextEpisodeInfo(season: 1, episode: 2),
                  ),
                  onNextEpisode: () => nextPlayed++,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final panelFocus = FocusNode(debugLabel: 'Panel row');
    addTearDown(panelFocus.dispose);
    unawaited(
      showModalBottomSheet<void>(
        context: navigator.currentContext!,
        builder: (_) => Focus(
          focusNode: panelFocus,
          autofocus: true,
          child: const Text('Subtitles'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(panelFocus.hasFocus, isTrue);

    position.add(const Duration(minutes: 44, seconds: 50));
    await tester.pumpAndSettle();

    expect(panelFocus.hasFocus, isTrue);
    expect(isFocused(find.text('NEXT EPISODE')), isFalse);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(nextPlayed, 0);
  });

  testWidgets('hidden: not focusable; slides in: focused, Enter plays it', (
    tester,
  ) async {
    final position = StreamController<Duration>();
    addTearDown(position.close);
    final controller = _episodeAt10Minutes(position);
    var nextPlayed = 0;

    await tester.pumpWidget(
      ProviderScope(
        retry: noProviderRetry,
        child: MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                const Align(
                  alignment: Alignment.topLeft,
                  child: TextButton(onPressed: null, child: Text('Other')),
                ),
                NextEpisodeOverlay(
                  playerState: CinemaPlayerState(
                    controller: controller,
                    availableStreams: const [],
                    currentStream: null,
                    title: 'Show',
                    nextEpisode: NextEpisodeInfo(season: 1, episode: 2),
                  ),
                  onNextEpisode: () => nextPlayed++,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final button = find.text('NEXT EPISODE');

    for (var i = 0; i < 4; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(isFocused(button), isFalse, reason: 'hidden, Tab $i');
    }

    position.add(const Duration(minutes: 44, seconds: 50));
    await tester.pumpAndSettle();
    expect(isFocused(button), isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(nextPlayed, 1);
  });
}
