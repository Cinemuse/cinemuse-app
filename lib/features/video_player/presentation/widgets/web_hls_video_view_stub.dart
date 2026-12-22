import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/features/video_player/domain/web_hls_models.dart';
import 'package:flutter/material.dart';

/// Non-web stub for [WebHlsVideoView]; never used at runtime on native platforms.
class WebHlsVideoView extends StatelessWidget {
  final Uri manifestUrl;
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
