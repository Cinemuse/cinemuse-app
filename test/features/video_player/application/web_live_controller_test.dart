import 'package:cinemuse_app/core/application/provider_retry.dart';
import 'package:cinemuse_app/features/live_tv/data/live_link_resolver.dart';
import 'package:cinemuse_app/features/live_tv/domain/channel_model.dart';
import 'package:cinemuse_app/features/live_tv/domain/stream_link.dart';
import 'package:cinemuse_app/features/video_player/application/cast_providers.dart';
import 'package:cinemuse_app/features/video_player/application/web_live_controller.dart';
import 'package:cinemuse_app/features/video_player/domain/web_hls_models.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers every lookup with the link itself, and remembers what was asked.
class _Resolver extends LiveLinkResolver {
  final asked = <String>[];

  @override
  Future<String> resolve(String url, String? ask) async {
    asked.add(url);
    return url;
  }
}

const _playing = WebPlaybackSnapshot(isPlaying: true);
const _buffering = WebPlaybackSnapshot(isPlaying: true, isBuffering: true);

void main() {
  Channel channel(String name, List<String> sources) => Channel(
    lcn: 1,
    name: name,
    logo: '',
    links: [
      for (final source in sources)
        StreamLink(url: 'https://tv.example/$source'),
    ],
  );

  void run(
    void Function(FakeAsync time, WebLiveController player, _Resolver resolver)
    body,
  ) => fakeAsync((time) {
    final resolver = _Resolver();
    final container = ProviderContainer(
      retry: noProviderRetry,
      overrides: [liveLinkResolverProvider.overrideWithValue(resolver)],
    );
    container.listen(webLiveControllerProvider, (_, _) {});
    body(time, container.read(webLiveControllerProvider.notifier), resolver);
    container.dispose();
    time.flushMicrotasks();
  });

  String? playingUrl(WebLiveController player) =>
      player.state.streamUrl?.pathSegments.last;

  test('opens the first source, and is open once the picture moves', () {
    run((time, player, _) {
      player.changeChannel(channel('Rai 1', ['a', 'b']));
      time.flushMicrotasks();

      expect(playingUrl(player), 'a');
      expect(player.state.isOpening, isTrue);

      player.handleSnapshot(_playing);
      expect(player.state.isOpening, isFalse);
    });
  });

  test('quick channel changes open only the last one', () {
    run((time, player, resolver) {
      player.changeChannel(channel('One', ['a']));
      time.flushMicrotasks();
      player.changeChannel(channel('Two', ['b']));
      time.elapse(const Duration(milliseconds: 100));
      player.changeChannel(channel('Three', ['c']));
      expect(player.state.channel?.name, 'Three');
      expect(player.state.streamUrl, isNull, reason: 'the old one stops');
      time.elapse(WebLiveController.zapDelay);

      expect(playingUrl(player), 'c');
      expect(resolver.asked, isNot(contains('https://tv.example/b')));
    });
  });

  test('a source that fails gives way to the next', () {
    run((time, player, _) {
      player.changeChannel(channel('Rai 1', ['a', 'b']));
      time.flushMicrotasks();
      player.handleError('refused');
      time.flushMicrotasks();

      expect(playingUrl(player), 'b');
    });
  });

  test('a source that stops loading gives way to the next', () {
    run((time, player, _) {
      player.changeChannel(channel('Rai 1', ['a', 'b']));
      time.flushMicrotasks();
      player.handleSnapshot(_playing);
      player.handleSnapshot(_buffering);
      time.elapse(const Duration(seconds: 14));
      expect(playingUrl(player), 'a');
      time.elapse(const Duration(seconds: 1));

      expect(playingUrl(player), 'b');
    });
  });

  test('a short loading, or a pause, keeps the source', () {
    run((time, player, _) {
      player.changeChannel(channel('Rai 1', ['a', 'b']));
      time.flushMicrotasks();
      player.handleSnapshot(_buffering);
      time.elapse(const Duration(seconds: 10));
      player.handleSnapshot(const WebPlaybackSnapshot());
      time.elapse(const Duration(minutes: 10));

      expect(playingUrl(player), 'a');
    });
  });

  test('a stream that ends is opened again once, then the next', () {
    run((time, player, _) {
      const ended = WebPlaybackEvent(
        type: WebPlaybackEventType.ended,
        positionSeconds: 0,
        durationSeconds: 0,
      );
      player.changeChannel(channel('Rai 1', ['a', 'b']));
      time.flushMicrotasks();
      final firstAttempt = player.state.attempt;
      player.handlePlaybackEvent(ended);
      time.flushMicrotasks();
      expect(playingUrl(player), 'a');
      expect(player.state.attempt, greaterThan(firstAttempt));

      player.handlePlaybackEvent(ended);
      time.flushMicrotasks();
      expect(playingUrl(player), 'b');
    });
  });

  test('a dead channel is tried three times, then unavailable', () {
    run((time, player, resolver) {
      player.changeChannel(channel('Dead', ['a', 'b']));
      time.flushMicrotasks();
      for (var i = 0; i < 6; i++) {
        player.handleError('refused');
        time.elapse(const Duration(seconds: 5));
      }

      expect(resolver.asked, hasLength(6));
      expect(player.state.isUnavailable, isTrue);
      expect(player.state.streamUrl, isNull);
      time.elapse(const Duration(minutes: 5));
      expect(resolver.asked, hasLength(6), reason: 'it gave up');

      player.changeChannel(channel('Rai 1', ['c']));
      time.elapse(WebLiveController.zapDelay);
      expect(playingUrl(player), 'c');
      expect(player.state.isUnavailable, isFalse);
    });
  });

  test('failures long apart never add up to unavailable', () {
    run((time, player, _) {
      player.changeChannel(channel('Rai 1', ['a']));
      time.flushMicrotasks();
      for (var i = 0; i < 5; i++) {
        player.handleSnapshot(_playing);
        time.elapse(const Duration(seconds: 31));
        player.handleError('dropped');
        time.elapse(const Duration(seconds: 5));
      }

      expect(player.state.isUnavailable, isFalse);
      expect(playingUrl(player), 'a');
    });
  });

  test('the source the user picks is opened', () {
    run((time, player, _) {
      final rai = channel('Rai 1', ['a', 'b', 'c']);
      player.changeChannel(rai);
      time.flushMicrotasks();
      player.switchSource(rai.links[2]);
      time.flushMicrotasks();

      expect(playingUrl(player), 'c');
      expect(player.state.link, same(rai.links[2]));
    });
  });
}
