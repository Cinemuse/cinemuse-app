import 'package:cinemuse_app/features/video_player/domain/web_embed_models.dart';
import 'package:flutter/material.dart';

/// Non-web stub for [WebIframeView]; never used at runtime on native platforms.
class WebIframeView extends StatelessWidget {
  final Uri url;
  final ValueChanged<WebEmbedEvent>? onEmbedEvent;
  final VoidCallback? onPageHide;

  const WebIframeView({
    super.key,
    required this.url,
    this.onEmbedEvent,
    this.onPageHide,
  });

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      key: ValueKey('web_iframe_stub'),
      color: Colors.black,
    );
  }
}
