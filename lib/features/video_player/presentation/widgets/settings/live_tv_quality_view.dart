import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/features/video_player/application/player_provider.dart';
import 'live_picture_size_section.dart';
import 'live_source_list.dart';

class LiveTvQualityView extends ConsumerWidget {
  final CinemaPlayerState state;
  final PlayerParams params;

  const LiveTvQualityView({
    super.key,
    required this.state,
    required this.params,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final links = state.live.channel?.links ?? [];

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        // First, so its autofocus wins over the sources'.
        LivePictureSizeSection(state: state, params: params),
        if (links.isNotEmpty)
          LiveSourceList(
            links: links,
            active: state.live.link,
            // The stream reloads: the panel closes, the keys go back to
            // the player.
            onPick: (link) {
              ref
                  .read(playerControllerProvider(params).notifier)
                  .switchLiveSource(link);
              Navigator.of(context).pop();
            },
          ),
        const SizedBox(height: 24),
      ],
    );
  }
}
