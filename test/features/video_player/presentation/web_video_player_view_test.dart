import 'package:cinemuse_app/core/application/provider_retry.dart';
import 'package:cinemuse_app/core/data/server_addresses_model.dart';
import 'package:cinemuse_app/core/data/server_addresses_repository.dart';
import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:cinemuse_app/features/auth/application/auth_service.dart';
import 'package:cinemuse_app/features/media/data/media_repository.dart';
import 'package:cinemuse_app/features/media/data/tmdb_service.dart';
import 'package:cinemuse_app/features/media/data/watch_history_repository.dart';
import 'package:cinemuse_app/features/media/data/watch_progress_repository.dart';
import 'package:cinemuse_app/features/media/domain/episode_item.dart';
import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/video_player/presentation/video_player_screen.dart';
import 'package:cinemuse_app/features/video_player/presentation/web_video_player_view.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/l10n/app_localizations_en.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockTmdbService extends Mock implements TmdbService {}

class _MockWatchHistoryRepository extends Mock
    implements WatchHistoryRepository {}

class _MockWatchProgressRepository extends Mock
    implements WatchProgressRepository {}

class _MockMediaRepository extends Mock implements MediaRepository {}

class _SignedOutAuthService extends AuthService {
  @override
  AsyncValue<User?> build() => const AsyncValue.data(null);
}

void main() {
  final sampleSeries = MediaItem.fromTmdbDetails({
    'id': 1399,
    'name': 'Sample Show',
    'seasons': [
      {'season_number': 1, 'episode_count': 2, 'air_date': '2020-01-01'},
    ],
  }, MediaKind.tv);

  setUpAll(() {
    registerFallbackValue(sampleSeries);
  });

  setUp(() => PlatformInfo.setWebForTesting(true));
  tearDown(() => PlatformInfo.setWebForTesting(null));

  testWidgets('VideoPlayerScreen branches to WebVideoPlayerView on Web', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: noProviderRetry,
        overrides: [authProvider.overrideWith(_SignedOutAuthService.new)],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: VideoPlayerScreen(
            queryId: 'dQw4w9WgXcQ',
            type: 'youtube',
            episodeTitle: 'Trailer',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(WebVideoPlayerView), findsOneWidget);
    expect(find.byType(PointerInterceptor), findsOneWidget);
    expect(find.text('Trailer'), findsOneWidget);
    expect(find.text(AppLocalizationsEn().playerOpenOnYoutube), findsOneWidget);
  });

  testWidgets('shows Next Episode button for series on Web', (tester) async {
    final tmdb = _MockTmdbService();
    final historyRepo = _MockWatchHistoryRepository();
    final progressRepo = _MockWatchProgressRepository();
    final mediaRepo = _MockMediaRepository();
    when(() => mediaRepo.saveMediaItem(any())).thenAnswer((_) async {});
    when(
      () => tmdb.getMediaDetails('1399', 'tv'),
    ).thenAnswer((_) async => sampleSeries);
    when(() => tmdb.getSeasonEpisodes(1399, 1)).thenAnswer(
      (_) async => EpisodeItem.listFromTmdbSeason({
        'episodes': [
          {'episode_number': 1, 'name': 'Pilot'},
          {'episode_number': 2, 'name': 'Second'},
        ],
      }, 1),
    );

    Uri? loadedUrl;
    await tester.pumpWidget(
      ProviderScope(
        retry: noProviderRetry,
        overrides: [
          authProvider.overrideWith(_SignedOutAuthService.new),
          tmdbServiceProvider.overrideWithValue(tmdb),
          watchHistoryRepositoryProvider.overrideWithValue(historyRepo),
          watchProgressRepositoryProvider.overrideWithValue(progressRepo),
          mediaRepositoryProvider.overrideWithValue(mediaRepo),
          serverAddressesProvider.overrideWith(
            (ref) async => ServerAddresses.fromRows([
              {
                'key': ServerAddress.movieSite.key,
                'address': 'https://embed.example',
                'display_name': 'Embed',
              },
            ]),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: WebVideoPlayerView(
            queryId: '1399',
            type: 'tv',
            season: 1,
            episode: 1,
            episodeTitle: 'Pilot',
            iframeBuilder: (_, url, _, _) {
              loadedUrl = url;
              return const ColoredBox(
                key: ValueKey('fake_iframe'),
                color: Colors.black,
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(loadedUrl?.path, '/tv/1399/1/1');
    expect(find.byKey(const ValueKey('fake_iframe')), findsOneWidget);
    expect(find.text('Sample Show'), findsOneWidget);
    expect(find.text('S1 E1 • Pilot'), findsOneWidget);
    expect(find.text(AppLocalizationsEn().playerNextEpisode), findsOneWidget);
  });
}
