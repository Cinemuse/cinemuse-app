import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

/// Full-bleed iframe view used for privacy-enhanced YouTube trailer embeds on
/// Flutter Web.
class WebIframeView extends StatefulWidget {
  final Uri url;

  const WebIframeView({super.key, required this.url});

  @override
  State<WebIframeView> createState() => _WebIframeViewState();
}

class _WebIframeViewState extends State<WebIframeView> {
  static int _nextViewId = 0;

  late final String _viewType;
  late final web.HTMLIFrameElement _iframe;

  @override
  void initState() {
    super.initState();
    _viewType = 'cinemuse-web-embed-${_nextViewId++}';
    _iframe = web.HTMLIFrameElement()
      ..src = widget.url.toString()
      ..style.border = 'none'
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.display = 'block'
      ..allow = 'autoplay; fullscreen; encrypted-media; picture-in-picture'
      ..allowFullscreen = true
      ..referrerPolicy = 'origin';
    _iframe.setAttribute('webkitallowfullscreen', 'true');

    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId) => _iframe,
    );
  }

  @override
  void didUpdateWidget(covariant WebIframeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _iframe.src = widget.url.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(viewType: _viewType);
  }
}
