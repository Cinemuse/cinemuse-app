import 'dart:async';

import 'package:cinemuse_app/core/utils/app_logger.dart';
import 'package:cinemuse_app/features/live_tv/domain/channel_model.dart';
import 'package:cinemuse_app/features/live_tv/domain/stream_link.dart';
import 'package:cinemuse_app/features/video_player/application/cast_providers.dart';
import 'package:cinemuse_app/features/video_player/domain/web_hls_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the Web live player shows: the channel, the source it is on, and
/// whether it is still opening or has given up.
class WebLiveState {
  final Channel? channel;
  final StreamLink? link;

  /// The address to play; null while it is looked up and after giving up.
  final Uri? streamUrl;

  /// Goes up at every open, so the same address can be opened again.
  final int attempt;
  final bool isOpening;
  final bool isUnavailable;

  const WebLiveState({
    this.channel,
    this.link,
    this.streamUrl,
    this.attempt = 0,
    this.isOpening = false,
    this.isUnavailable = false,
  });
}

/// One live player at a time: the small and the large one never play together.
final webLiveControllerProvider =
    NotifierProvider.autoDispose<WebLiveController, WebLiveState>(
      WebLiveController.new,
    );

/// Live TV in the browser: opens a channel's sources in the playlist's order,
/// moves on when one fails or stalls, and after a few rounds says the channel
/// is unavailable, as the native player does.
class WebLiveController extends Notifier<WebLiveState> {
  static const _logTag = 'WebLiveController';
  static const _maxFailedRounds = 3;

  /// Changing channel quickly opens only the last one.
  static const zapDelay = Duration(milliseconds: 300);
  static const stallLimit = Duration(seconds: 15);

  /// A source that played this long works: the failures are forgotten.
  static const _healthyPlayback = Duration(seconds: 30);

  Object? _request;
  final Set<StreamLink> _failed = {};
  final Set<StreamLink> _reopened = {};
  int _failedRounds = 0;
  Timer? _openTimer;
  Timer? _stallTimer;
  Timer? _healthyTimer;

  @override
  WebLiveState build() {
    // Watched, not read at each open: the lookup outlives a single read.
    ref.watch(liveLinkResolverProvider);
    ref.onDispose(_stop);
    return const WebLiveState();
  }

  void changeChannel(Channel channel) {
    final isFirst = state.channel == null;
    _forgetFailures();
    _openLater(
      channel,
      channel.links.first,
      after: isFirst ? Duration.zero : zapDelay,
    );
  }

  /// The user picked another source of the channel.
  void switchSource(StreamLink link) {
    final channel = state.channel;
    if (channel == null) return;
    _forgetFailures();
    _openLater(channel, link);
  }

  void handleSnapshot(WebPlaybackSnapshot snapshot) {
    if (state.streamUrl == null) return;
    if (snapshot.isBuffering) {
      _healthyTimer?.cancel();
      _healthyTimer = null;
      _stallTimer ??= Timer(
        stallLimit,
        () => _onFailed('stalled', canReopen: false),
      );
      return;
    }
    _stallTimer?.cancel();
    _stallTimer = null;
    if (state.isOpening) _emit(isOpening: false);
    if (snapshot.isPlaying) {
      _healthyTimer ??= Timer(_healthyPlayback, _forgetFailures);
    } else {
      _healthyTimer?.cancel();
      _healthyTimer = null;
    }
  }

  void handlePlaybackEvent(WebPlaybackEvent event) {
    // The server was sending until now, so the source gets one more try.
    if (event.type == WebPlaybackEventType.ended) {
      _onFailed('ended', canReopen: true);
    }
  }

  void handleError(Object error) => _onFailed('$error', canReopen: false);

  void _onFailed(String reason, {required bool canReopen}) {
    final channel = state.channel;
    final link = state.link;
    // Already moving on, or given up: a late error must not count again.
    if (channel == null || link == null || state.streamUrl == null) return;
    AppLogger.info(_logTag, 'Live source failed: $reason');

    if (canReopen && _reopened.add(link)) {
      _openLater(channel, link);
      return;
    }
    _failed.add(link);
    final next = channel.links.where((l) => !_failed.contains(l)).firstOrNull;
    if (next != null) {
      _openLater(channel, next);
      return;
    }
    _failedRounds++;
    if (_failedRounds >= _maxFailedRounds) {
      _stop();
      _emit(isUnavailable: true);
      return;
    }
    _failed.clear();
    _reopened.clear();
    _openLater(
      channel,
      channel.links.first,
      after: Duration(seconds: 2 * _failedRounds),
    );
  }

  void _openLater(
    Channel channel,
    StreamLink link, {
    Duration after = Duration.zero,
  }) {
    _stop();
    state = WebLiveState(
      channel: channel,
      link: link,
      attempt: state.attempt,
      isOpening: true,
    );
    if (after == Duration.zero) {
      unawaited(_open(link));
    } else {
      _openTimer = Timer(after, () => unawaited(_open(link)));
    }
  }

  Future<void> _open(StreamLink link) async {
    final request = _request = Object();
    final address = await ref
        .read(liveLinkResolverProvider)
        .resolve(link.url, link.ask);
    // Another channel was picked during the lookup, or the player closed.
    if (!ref.mounted || !identical(_request, request)) return;
    _emit(
      streamUrl: Uri.tryParse(address) ?? Uri(),
      attempt: state.attempt + 1,
      isOpening: true,
    );
  }

  void _emit({
    Uri? streamUrl,
    int? attempt,
    bool isOpening = false,
    bool isUnavailable = false,
  }) {
    state = WebLiveState(
      channel: state.channel,
      link: state.link,
      streamUrl: streamUrl ?? (isUnavailable ? null : state.streamUrl),
      attempt: attempt ?? state.attempt,
      isOpening: isOpening,
      isUnavailable: isUnavailable,
    );
  }

  void _forgetFailures() {
    _failedRounds = 0;
    _failed.clear();
    _reopened.clear();
  }

  void _stop() {
    _request = null;
    _openTimer?.cancel();
    _stallTimer?.cancel();
    _healthyTimer?.cancel();
    _openTimer = _stallTimer = _healthyTimer = null;
  }
}
