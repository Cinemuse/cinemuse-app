import 'package:cinemuse_app/core/application/l10n_provider.dart';
import 'package:cinemuse_app/features/live_tv/application/live_tv_providers.dart';
import 'package:cinemuse_app/features/media/application/details_provider.dart';
import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The name of what the player was asked to play: the title in the app's
/// language, or the channel. Null while it isn't known. The player's own
/// state has a name only once something plays.
final playingTitleProvider = Provider.autoDispose.family<String?, PlayerParams>(
  (ref, params) {
    if (params.type == 'livetv') {
      return ref.watch(selectedChannelProvider)?.name;
    }
    final id = int.tryParse(params.queryId);
    if (id == null) return null;
    final item = ref
        .watch(
          mediaItemProvider((id: id, type: MediaItem.fromString(params.type))),
        )
        .value;
    final language = ref.watch(localizationsProvider).localeName;
    return item?.getLocalizedTitle(language);
  },
);
