import 'package:cinemuse_app/core/data/remote_source_model.dart';
import 'package:cinemuse_app/core/data/remote_sources_repository.dart';
import 'package:cinemuse_app/core/data/server_addresses_model.dart';
import 'package:cinemuse_app/core/data/server_addresses_repository.dart';
import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/core/error/supabase_failure.dart';
import 'package:cinemuse_app/core/network/network_providers.dart';
import 'package:cinemuse_app/core/utils/app_logger.dart';
import 'package:cinemuse_app/features/media/data/media_repository.dart';
import 'package:cinemuse_app/features/media/data/tmdb_service.dart';
import 'package:cinemuse_app/features/settings/application/local_settings_service.dart';
import 'package:cinemuse_app/features/settings/application/settings_service.dart';
import 'package:cinemuse_app/features/settings/domain/user_settings.dart';
import 'package:cinemuse_app/features/streaming/anime/anime_mapping_service.dart';
import 'package:cinemuse_app/features/streaming/debrid/addon_link_check_service.dart';
import 'package:cinemuse_app/features/streaming/debrid/base_debrid_service.dart';
import 'package:cinemuse_app/features/streaming/debrid/composite_debrid_service.dart';
import 'package:cinemuse_app/features/streaming/debrid/real_debrid_service.dart';
import 'package:cinemuse_app/features/streaming/debrid/torbox_service.dart';
import 'package:cinemuse_app/features/streaming/remote/js_script_runner.dart';
import 'package:cinemuse_app/features/streaming/remote/kitsu_title_service.dart';
import 'package:cinemuse_app/features/streaming/sources/anime_torrent_source.dart';
import 'package:cinemuse_app/features/streaming/sources/base_source.dart';
import 'package:cinemuse_app/features/streaming/sources/remote_script_source.dart';
import 'package:cinemuse_app/features/streaming/sources/stremio_source.dart';
import 'package:cinemuse_app/features/streaming/unified_stream_resolver.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Builds the [UnifiedStreamResolver] from the user's enabled sources and
/// debrid services.
final unifiedStreamResolverProvider = Provider((ref) {
  // Only watch settings that affect streaming sources and ranking
  final settings = ref.watch(
    settingsProvider.select(
      (s) => (
        s.installedAddons,
        s.enableAnimeTorrents,
        s.disabledRemoteSources,
        s.enableRealDebrid,
        s.realDebridKey,
        s.enableTorBox,
        s.torBoxKey,
        s.preferredDebridProvider,
        s.smartSearchFilter,
        s.playerLanguage,
        s.splitAnimePreferences,
        s.animeAudioLanguage,
        s.enableAutoSkipProviders,
        s.subtitleLanguage,
        s.animeSubtitleLanguage,
      ),
    ),
  );

  // Create a minimal UserSettings object for the constructor to avoid watching the whole thing
  final userSettings = UserSettings(
    installedAddons: settings.$1,
    enableAnimeTorrents: settings.$2,
    disabledRemoteSources: settings.$3,
    enableRealDebrid: settings.$4,
    realDebridKey: settings.$5,
    enableTorBox: settings.$6,
    torBoxKey: settings.$7,
    preferredDebridProvider: settings.$8,
    smartSearchFilter: settings.$9,
    playerLanguage: settings.$10,
    splitAnimePreferences: settings.$11,
    animeAudioLanguage: settings.$12,
    enableAutoSkipProviders: settings.$13,
    subtitleLanguage: settings.$14,
    animeSubtitleLanguage: settings.$15,
  );

  final maxResolution = ref.watch(
    localSettingsProvider.select((s) => s.maxResolution),
  );

  final dio = ref.read(dioProvider);
  Future<ServerAddresses> loadAddresses() =>
      ref.read(serverAddressesProvider.future);
  // The built-in sources' names, shown while searching and on their streams.
  final names =
      ref.watch(serverAddressesProvider).value ?? ServerAddresses.empty;
  final remoteSources =
      ref.watch(remoteSourcesProvider).value ?? RemoteSources.empty;

  final List<BaseSource> sources = [];

  // Dynamic Stremio Addons
  for (final addon in userSettings.installedAddons) {
    if (!addon.enabled || !addon.isStreamingAddon) {
      continue;
    }
    // An add-on with its own debrid key would still use that service: its
    // switch here must turn it off too (REV-319).
    if ((addon.usesRealDebrid && !userSettings.enableRealDebrid) ||
        (addon.usesTorBox && !userSettings.enableTorBox)) {
      continue;
    }

    sources.add(
      StremioSource(
        dio,
        addon.baseUrl,
        name: addon.name,
        supportedCategories: addon.types.toSet(),
        queryParams: addon.queryParams,
      ),
    );
  }

  // Register built-in torrent feed and enabled remote stream scripts
  if (userSettings.isAnimeTorrentsActive) {
    sources.add(
      AnimeTorrentSource(
        dio,
        loadAddresses,
        name: names.name(ServerAddress.animeTorrents),
      ),
    );
  }

  final scriptRunner = JsScriptRunner(
    dio: dio,
    kitsuTitles: KitsuTitleService(dio, loadAddresses),
  );
  for (final remote in remoteSources.enabledByKind(RemoteSource.kindStream)) {
    if (userSettings.isRemoteSourceEnabled(remote.addressKey)) {
      sources.add(RemoteScriptSource(remote, scriptRunner));
    }
  }

  final debridServices = <BaseDebridService>[];
  if (userSettings.enableRealDebrid) {
    debridServices.add(RealDebridService(dio, userSettings.realDebridKey));
  }
  if (userSettings.enableTorBox) {
    debridServices.add(TorBoxService(dio, userSettings.torBoxKey));
  }

  final preferredName =
      userSettings.preferredDebridProvider.toLowerCase() == 'torbox'
      ? 'TorBox'
      : 'Real-Debrid';

  final debridService = debridServices.isNotEmpty
      ? CompositeDebridService(debridServices, preferredProvider: preferredName)
      : null;

  return UnifiedStreamResolver(
    sources: sources,
    tmdbService: ref.read(tmdbServiceProvider),
    animeMappingService: ref.read(animeMappingServiceProvider),
    mediaRepository: ref.read(mediaRepositoryProvider),
    settings: userSettings,
    maxResolution: maxResolution,
    debridService: debridService,
    linkCheck: AddonLinkCheckService(dio),
  );
});

/// The longest Play waits for the server's lists before going on with the
/// add-ons alone.
const _serverListsTimeout = Duration(seconds: 10);

/// The resolver to play with, once the built-in sources are here: read
/// earlier, it has none, and a new account has no others.
///
/// Throws the download's [AppFailure] when it leaves nothing to search.
Future<UnifiedStreamResolver> loadStreamResolver(Ref ref) async {
  final (_, failure) = await (
    _loadServerList(ref, serverAddressesProvider),
    _loadServerList(ref, remoteSourcesProvider),
  ).wait;
  final resolver = ref.read(unifiedStreamResolverProvider);
  if (failure != null && !resolver.hasSources) throw failure;
  return resolver;
}

/// Waits for [list] and returns why it failed, or `null`.
Future<AppFailure?> _loadServerList<T>(Ref ref, FutureProvider<T> list) async {
  // The resolver watching it keeps a failed download: start a new one.
  if (ref.read(list).hasError) ref.invalidate(list);
  try {
    await ref.read(list.future).timeout(_serverListsTimeout);
    return null;
  } catch (e, st) {
    // Any failure: the add-ons must still play.
    AppLogger.warn('StreamResolver', 'Server list not loaded', error: e);
    return supabaseErrorToFailure(e, st);
  }
}
