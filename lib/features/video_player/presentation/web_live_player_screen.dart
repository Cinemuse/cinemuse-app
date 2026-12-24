import 'package:cinemuse_app/features/live_tv/application/live_tv_providers.dart';
import 'package:cinemuse_app/features/live_tv/domain/channel_model.dart';
import 'package:cinemuse_app/features/navigation/application/web_address_sync.dart';
import 'package:cinemuse_app/features/navigation/domain/web_route.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/web_live_player.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The large Live TV player in the browser.
class WebLivePlayerScreen extends ConsumerStatefulWidget {
  /// The channel it opens on; then it follows the selected one.
  final Channel channel;
  @visibleForTesting
  final WebLiveViewBuilder? viewBuilder;

  const WebLivePlayerScreen({
    super.key,
    required this.channel,
    this.viewBuilder,
  });

  @override
  ConsumerState<WebLivePlayerScreen> createState() =>
      _WebLivePlayerScreenState();
}

class _WebLivePlayerScreenState extends ConsumerState<WebLivePlayerScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(selectedChannelProvider.notifier).select(widget.channel);
      ref.read(liveTvChannelOverlayProvider.notifier).set(false);
      ref.read(liveTvOverlayScrollOffsetProvider.notifier).set(null);
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(selectedChannelProvider, (_, channel) {
      if (channel == null) return;
      ref
          .read(webAddressSyncProvider)
          .playerShows(AppWebRoute.channelPath(channel.uniqueId));
    });
    return Scaffold(
      backgroundColor: Colors.black,
      body: WebLivePlayer(
        channel: ref.watch(selectedChannelProvider) ?? widget.channel,
        onBack: () => Navigator.of(context).maybePop(),
        onChannelNumberFound: ref.read(selectedChannelProvider.notifier).select,
        viewBuilder: widget.viewBuilder,
      ),
    );
  }
}
