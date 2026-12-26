import 'package:cinemuse_app/core/application/l10n_provider.dart';
import 'package:cinemuse_app/features/live_tv/application/live_tv_providers.dart';
import 'package:cinemuse_app/features/live_tv/domain/channel_model.dart';
import 'package:cinemuse_app/features/media/application/details_provider.dart';
import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/video_player/application/playing_title_provider.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/l10n/app_localizations_it.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _NoChannel extends SelectedChannelNotifier {
  @override
  Channel? build() => null;
}

void main() {
  Future<String?> titleOf(PlayerParams params, {MediaItem? item}) async {
    final container = ProviderContainer.test(
      overrides: [
        localizationsProvider.overrideWithValue(AppLocalizationsIt()),
        selectedChannelProvider.overrideWith(_NoChannel.new),
        mediaItemProvider.overrideWith((ref, args) async {
          expect(args, (id: 70523, type: MediaKind.tv));
          return item;
        }),
      ],
    );
    final title = container.listen(playingTitleProvider(params), (_, _) {});
    await container.pump();
    await Future<void>.delayed(Duration.zero);
    return title.read();
  }

  test('a series has its name in the app\'s language', () async {
    final item = MediaItem(
      tmdbId: 70523,
      mediaType: MediaKind.tv,
      titleIt: 'Scuro',
      titleEn: 'Dark',
      updatedAt: DateTime.utc(2026),
    );

    expect(
      await titleOf(const PlayerParams('70523', 'tv'), item: item),
      'Scuro',
    );
  });

  test('no name when the title or the channel isn\'t known', () async {
    expect(await titleOf(const PlayerParams('70523', 'tv')), isNull);
    expect(await titleOf(const PlayerParams('http://x', 'livetv')), isNull);
  });
}
