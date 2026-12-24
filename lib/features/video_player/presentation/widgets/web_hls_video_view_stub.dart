import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/features/video_player/domain/web_hls_models.dart';
import 'package:flutter/material.dart';

/// Non-web stub for [WebHlsVideoView]; never used at runtime on native platforms.
class WebHlsVideoView extends StatelessWidget {
  /// Null keeps the player with nothing to play: iPhones allow sound only on
  /// a video element the user already started, so it outlives a channel.
  final Uri? manifestUrl;

  /// Live TV: the browser picks the quality, and any broken connection is
  /// reported at once, so the channel's next source is tried.
  final bool isLive;

  /// A new number opens [manifestUrl] again, even when it is the same.
  final int attempt;
  final int startPositionSeconds;
  final String preferredAudioLang;
  final bool showSubtitles;
  final String preferredSubtitleLang;
  final ValueChanged<WebHlsController>? onControllerReady;
  final ValueChanged<WebPlaybackSnapshot>? onSnapshotChanged;
  final ValueChanged<WebPlaybackEvent>? onPlaybackEvent;
  final VoidCallback? onPageHide;
  final ValueChanged<AppFailure>? onError;

  const WebHlsVideoView({
    super.key,
    required this.manifestUrl,
    this.isLive = false,
    this.attempt = 0,
    this.startPositionSeconds = 0,
    this.preferredAudioLang = '',
    this.showSubtitles = true,
    this.preferredSubtitleLang = '',
    this.onControllerReady,
    this.onSnapshotChanged,
    this.onPlaybackEvent,
    this.onPageHide,
    this.onError,
  });

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(key: ValueKey('web_hls_stub'), color: Colors.black);
  }
}
