import 'package:flutter/material.dart';

/// Non-web stub for [WebIframeView]; never used at runtime on native platforms.
class WebIframeView extends StatelessWidget {
  final Uri url;

  const WebIframeView({super.key, required this.url});

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      key: ValueKey('web_iframe_stub'),
      color: Colors.black,
    );
  }
}
