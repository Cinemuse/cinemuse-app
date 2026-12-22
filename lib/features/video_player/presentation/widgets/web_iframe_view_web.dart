import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:cinemuse_app/features/video_player/domain/web_embed_models.dart';
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

/// Full-bleed cross-origin iframe embed for Flutter Web.
///
/// Intentionally omits the `sandbox` attribute and uses `referrerPolicy =
/// 'origin'` because the embedded player blocks sandboxed frames and empty
/// referrers.
class WebIframeView extends StatefulWidget {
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
  State<WebIframeView> createState() => _WebIframeViewState();
}

class _WebIframeViewState extends State<WebIframeView> {
  static int _nextViewId = 0;

  late final String _viewType;
  late final web.HTMLIFrameElement _iframe;
  late final JSFunction _messageListener;
  late final JSFunction _pageHideListener;
  late final JSFunction _visibilityListener;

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

    _messageListener = _handleMessage.toJS;
    _pageHideListener = _handlePageHide.toJS;
    _visibilityListener = _handleVisibilityChange.toJS;

    web.window.addEventListener('message', _messageListener);
    web.window.addEventListener('pagehide', _pageHideListener);
    web.document.addEventListener('visibilitychange', _visibilityListener);
  }

  @override
  void didUpdateWidget(covariant WebIframeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _iframe.src = widget.url.toString();
    }
  }

  void _handleMessage(web.Event event) {
    final onEmbedEvent = widget.onEmbedEvent;
    if (onEmbedEvent == null || !event.isA<web.MessageEvent>()) return;
    final messageEvent = event as web.MessageEvent;

    final iframeWindow = _iframe.contentWindow;
    final source = messageEvent.source;
    final sameSource =
        iframeWindow != null && source != null && source == iframeWindow;
    final sameOrigin = messageEvent.origin == widget.url.origin;
    if (!sameSource && !sameOrigin) return;

    final parsed = parseWebEmbedMessage(messageEvent.data.dartify());
    if (parsed != null) {
      onEmbedEvent(parsed);
    }
  }

  void _handlePageHide(web.Event _) {
    widget.onPageHide?.call();
  }

  void _handleVisibilityChange(web.Event _) {
    if (web.document.visibilityState == 'hidden') {
      widget.onPageHide?.call();
    }
  }

  @override
  void dispose() {
    web.window.removeEventListener('message', _messageListener);
    web.window.removeEventListener('pagehide', _pageHideListener);
    web.document.removeEventListener('visibilitychange', _visibilityListener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(viewType: _viewType);
  }
}
