import 'dart:async';

import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/features/live_tv/application/live_tv_providers.dart';
import 'package:cinemuse_app/features/live_tv/domain/channel_model.dart';
import 'package:cinemuse_app/features/live_tv/presentation/widgets/live_unavailable_message.dart';
import 'package:cinemuse_app/features/video_player/application/web_live_controller.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/features/video_player/domain/web_hls_models.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/player_sheet.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/settings/live_source_list.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/web_hls_video_view.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/web_player_controls.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Builds the live video (injectable in tests).
typedef WebLiveViewBuilder =
    Widget Function(
      WebLiveState state,
      ValueChanged<WebHlsController> onControllerReady,
      ValueChanged<WebPlaybackSnapshot> onSnapshotChanged,
      ValueChanged<WebPlaybackEvent> onPlaybackEvent,
      ValueChanged<AppFailure> onError,
    );

/// Live TV in the browser: plays [channel] and follows it when it changes.
/// The large player, and with [onExpand] the small one over the channel list.
class WebLivePlayer extends ConsumerStatefulWidget {
  final Channel channel;

  /// Leaves the large player.
  final VoidCallback? onBack;

  /// Opens the large player; makes this the small one.
  final VoidCallback? onExpand;

  /// What a typed channel number does.
  final ValueChanged<Channel> onChannelNumberFound;
  @visibleForTesting
  final WebLiveViewBuilder? viewBuilder;

  const WebLivePlayer({
    super.key,
    required this.channel,
    this.onBack,
    this.onExpand,
    required this.onChannelNumberFound,
    this.viewBuilder,
  });

  @override
  ConsumerState<WebLivePlayer> createState() => _WebLivePlayerState();
}

class _WebLivePlayerState extends ConsumerState<WebLivePlayer> {
  static const _params = PlayerParams('livetv_session', 'livetv');

  final _snapshot = ValueNotifier<WebPlaybackSnapshot>(
    WebPlaybackSnapshot.empty,
  );
  WebHlsController? _video;

  @override
  void initState() {
    super.initState();
    _tuneAfterBuild();
  }

  @override
  void didUpdateWidget(WebLivePlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.channel.uniqueId != widget.channel.uniqueId) {
      _tuneAfterBuild();
    }
  }

  @override
  void dispose() {
    _snapshot.dispose();
    super.dispose();
  }

  /// Providers can't change while the widgets are being built.
  void _tuneAfterBuild() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final channel = widget.channel;
      // Recents are a convenience: playback does not wait for the save.
      unawaited(
        ref.read(recentChannelIdsProvider.notifier).push(channel.uniqueId),
      );
      ref.read(webLiveControllerProvider.notifier).changeChannel(channel);
    });
  }

  void _onVideoReady(WebHlsController video) {
    _video = video;
    // The view reports its controls while it is being built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  void _onSnapshot(WebPlaybackSnapshot snapshot) {
    // The view also reports while it is being built or updated.
    scheduleMicrotask(() {
      if (!mounted) return;
      _snapshot.value = snapshot;
      ref.read(webLiveControllerProvider.notifier).handleSnapshot(snapshot);
    });
  }

  Future<void> _openSources() {
    final live = ref.read(webLiveControllerProvider);
    return showPlayerSheet(
      context,
      SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: LiveSourceList(
          links: widget.channel.links,
          active: live.link,
          onPick: (link) {
            ref.read(webLiveControllerProvider.notifier).switchSource(link);
            Navigator.of(context).pop();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final live = ref.watch(webLiveControllerProvider);
    final notifier = ref.read(webLiveControllerProvider.notifier);
    final view =
        widget.viewBuilder?.call(
          live,
          _onVideoReady,
          _onSnapshot,
          notifier.handlePlaybackEvent,
          notifier.handleError,
        ) ??
        WebHlsVideoView(
          manifestUrl: live.streamUrl,
          isLive: true,
          attempt: live.attempt,
          onControllerReady: _onVideoReady,
          onSnapshotChanged: _onSnapshot,
          onPlaybackEvent: notifier.handlePlaybackEvent,
          onError: notifier.handleError,
        );

    return Stack(
      fit: StackFit.expand,
      children: [
        view,
        if (live.isUnavailable)
          LiveUnavailableMessage(raisedBy: widget.onExpand == null ? 40 : 0),
        WebPlayerControls(
          params: _params,
          title: widget.channel.name,
          snapshotListenable: _snapshot,
          controller: _video,
          onBack: widget.onBack,
          live: WebLiveControls(
            channel: widget.channel,
            // Also in the moment before the controller hears of a new channel.
            isOpening:
                live.isOpening ||
                live.channel?.uniqueId != widget.channel.uniqueId,
            isUnavailable: live.isUnavailable,
            onChannelNumberFound: widget.onChannelNumberFound,
            onSourcePressed: _openSources,
            onExpand: widget.onExpand,
          ),
        ),
      ],
    );
  }
}
