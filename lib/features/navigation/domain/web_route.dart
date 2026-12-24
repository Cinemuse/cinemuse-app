import 'package:cinemuse_app/features/explore/domain/explore_filters.dart';
import 'package:cinemuse_app/features/explore/domain/explore_type.dart';
import 'package:cinemuse_app/features/navigation/application/nav_providers.dart';
import 'package:cinemuse_app/features/navigation/domain/explore_list_address.dart';
import 'package:flutter/widgets.dart';

/// Clean Web routes supported for direct links and browser URL sync.
sealed class AppWebRoute {
  const AppWebRoute();

  String get path;

  RouteSettings get routeSettings => RouteSettings(name: path);

  static const settingsPath = '/settings';
  static const settingsUpdatesPath = '/settings/updates';
  static const historyPath = '/history';

  /// Plain pages of the website, next to the Web app and outside it.
  static const signUpPagePath = '/signup/';
  static const downloadPagePath = '/download/';

  static String mediaDetailsPath(String mediaId, String mediaType) {
    final normalizedType = mediaType.toLowerCase() == 'movie' ? 'movie' : 'tv';
    return '/$normalizedType/$mediaId';
  }

  static String personPath(int personId) => '/person/$personId';

  /// The player's page. A series without an episode plays the one the user is
  /// at.
  static String playerPath(
    String mediaId,
    String mediaType, {
    int? season,
    int? episode,
  }) {
    final titlePath = mediaDetailsPath(mediaId, mediaType);
    final hasEpisode =
        mediaType.toLowerCase() != 'movie' && season != null && episode != null;
    return hasEpisode ? '$titlePath/$season/$episode/play' : '$titlePath/play';
  }

  /// A YouTube trailer, under its title's page.
  static String trailerPath(
    String mediaId,
    String mediaType,
    String youtubeId,
  ) => '${mediaDetailsPath(mediaId, mediaType)}/trailer/$youtubeId';

  /// A channel's player: only its name, never its playlist or stream. Live
  /// TV's own page for a channel without a name.
  static String channelPath(String channelId) {
    if (!channelId.startsWith(_namedChannel)) return '/live';
    // A channel id's name holds no "-", so it can stand for the spaces.
    final name = channelId.substring(_namedChannel.length).replaceAll(' ', '-');
    if (name.isEmpty) return '/live';
    return '/live/${Uri.encodeComponent(name).replaceAll('%2B', '+')}';
  }

  static const _namedChannel = 'name:';

  static AppWebRoute forTab(int tabIndex) {
    return switch (tabIndex) {
      NavTab.explore => const ExploreWebRoute(),
      NavTab.liveTv => const LiveTvWebRoute(),
      NavTab.profile => const LibraryWebRoute(),
      _ => const HomeWebRoute(),
    };
  }

  static AppWebRoute parse(String rawPath) {
    final uri = Uri.tryParse(rawPath);
    final cleanPath = uri?.path ?? rawPath;
    final segments = cleanPath
        .split('/')
        .where((segment) => segment.isNotEmpty)
        .toList();

    if (segments.isEmpty) return const HomeWebRoute();

    final first = segments[0].toLowerCase();
    if (segments.length == 1) {
      return switch (first) {
        'home' || 'login' => const HomeWebRoute(),
        'explore' => const ExploreWebRoute(),
        'live' => const LiveTvWebRoute(),
        'library' => const LibraryWebRoute(),
        'settings' => const SettingsWebRoute(),
        'history' => const WatchHistoryWebRoute(),
        _ => const HomeWebRoute(),
      };
    }

    if (segments.length == 2) {
      if (first == 'settings' && segments[1].toLowerCase() == 'updates') {
        return const SettingsUpdatesWebRoute();
      }
      if (first == 'live') return _parseChannel(segments[1]);
      if (first == 'explore') {
        return ExploreListAddress.parse(segments[1], uri) ??
            const ExploreWebRoute();
      }
      final rawId = segments[1];
      final parsedId = int.tryParse(rawId);
      if (parsedId != null && parsedId > 0) {
        return switch (first) {
          'movie' => MediaDetailsWebRoute(mediaId: rawId, mediaType: 'movie'),
          'tv' ||
          'series' => MediaDetailsWebRoute(mediaId: rawId, mediaType: 'tv'),
          'person' => PersonDetailsWebRoute(personId: parsedId),
          _ => const HomeWebRoute(),
        };
      }
    }

    return _parsePlayer(segments) ?? const HomeWebRoute();
  }

  static AppWebRoute _parseChannel(String segment) {
    // Either error is a broken % in the link.
    try {
      final name = Uri.decodeComponent(segment).replaceAll('-', ' ').trim();
      if (name.isEmpty) return const LiveTvWebRoute();
      return ChannelWebRoute(channelId: '$_namedChannel${name.toLowerCase()}');
    } on ArgumentError {
      return const LiveTvWebRoute();
    } on FormatException {
      return const LiveTvWebRoute();
    }
  }

  static final _youtubeId = RegExp(r'^[\w-]{6,20}$');

  /// `/movie/<id>/play`, `/tv/<id>/play`, `/tv/<id>/<season>/<episode>/play`
  /// and `<title's page>/trailer/<YouTube id>`.
  static AppWebRoute? _parsePlayer(List<String> segments) {
    final mediaType = switch (segments[0].toLowerCase()) {
      'movie' => 'movie',
      'tv' || 'series' => 'tv',
      _ => null,
    };
    final mediaId = segments[1];
    if (mediaType == null || (int.tryParse(mediaId) ?? 0) <= 0) return null;
    final rest = segments.sublist(2);
    if (rest.length == 2 &&
        rest[0].toLowerCase() == 'trailer' &&
        _youtubeId.hasMatch(rest[1])) {
      return TrailerWebRoute(
        mediaId: mediaId,
        mediaType: mediaType,
        youtubeId: rest[1],
      );
    }
    if (rest.last.toLowerCase() != 'play') return null;
    if (rest.length == 1) {
      return PlayerWebRoute(mediaId: mediaId, mediaType: mediaType);
    }
    if (rest.length != 3 || mediaType != 'tv') return null;
    final season = int.tryParse(rest[0]);
    final episode = int.tryParse(rest[1]);
    // Season 0 is the specials.
    if (season == null || season < 0 || episode == null || episode < 1) {
      return null;
    }
    return PlayerWebRoute(
      mediaId: mediaId,
      mediaType: mediaType,
      season: season,
      episode: episode,
    );
  }
}

/// A route that opens the player, over the page [below].
sealed class PlayerPageWebRoute extends AppWebRoute {
  const PlayerPageWebRoute();

  /// Where Back goes when the player was opened from a link.
  AppWebRoute get below;
}

/// A film or an episode, playing.
final class PlayerWebRoute extends PlayerPageWebRoute {
  final String mediaId;
  final String mediaType;
  final int? season;
  final int? episode;

  const PlayerWebRoute({
    required this.mediaId,
    required this.mediaType,
    this.season,
    this.episode,
  });

  @override
  String get path => AppWebRoute.playerPath(
    mediaId,
    mediaType,
    season: season,
    episode: episode,
  );

  @override
  AppWebRoute get below =>
      MediaDetailsWebRoute(mediaId: mediaId, mediaType: mediaType);

  @override
  bool operator ==(Object other) =>
      other is PlayerWebRoute && other.path == path;

  @override
  int get hashCode => path.hashCode;
}

final class TrailerWebRoute extends PlayerPageWebRoute {
  final String mediaId;
  final String mediaType;
  final String youtubeId;

  const TrailerWebRoute({
    required this.mediaId,
    required this.mediaType,
    required this.youtubeId,
  });

  @override
  String get path => AppWebRoute.trailerPath(mediaId, mediaType, youtubeId);

  @override
  AppWebRoute get below =>
      MediaDetailsWebRoute(mediaId: mediaId, mediaType: mediaType);

  @override
  bool operator ==(Object other) =>
      other is TrailerWebRoute && other.path == path;

  @override
  int get hashCode => path.hashCode;
}

/// A Live TV channel, playing.
final class ChannelWebRoute extends PlayerPageWebRoute {
  final String channelId;

  const ChannelWebRoute({required this.channelId});

  @override
  String get path => AppWebRoute.channelPath(channelId);

  @override
  AppWebRoute get below => const LiveTvWebRoute();

  @override
  bool operator ==(Object other) =>
      other is ChannelWebRoute && other.channelId == channelId;

  @override
  int get hashCode => channelId.hashCode;
}

/// A list opened from Explore, with its choices.
final class ExploreListWebRoute extends AppWebRoute {
  final ExploreType type;
  final ExploreFilters filters;

  const ExploreListWebRoute({required this.type, required this.filters});

  @override
  String get path => ExploreListAddress.pathOf(type, filters);

  @override
  bool operator ==(Object other) =>
      other is ExploreListWebRoute &&
      other.type == type &&
      other.filters == filters;

  @override
  int get hashCode => Object.hash(type, filters);
}

final class HomeWebRoute extends AppWebRoute {
  const HomeWebRoute();

  @override
  String get path => '/';

  @override
  bool operator ==(Object other) => other is HomeWebRoute;

  @override
  int get hashCode => (HomeWebRoute).hashCode;
}

final class ExploreWebRoute extends AppWebRoute {
  const ExploreWebRoute();

  @override
  String get path => '/explore';

  @override
  bool operator ==(Object other) => other is ExploreWebRoute;

  @override
  int get hashCode => (ExploreWebRoute).hashCode;
}

final class LiveTvWebRoute extends AppWebRoute {
  const LiveTvWebRoute();

  @override
  String get path => '/live';

  @override
  bool operator ==(Object other) => other is LiveTvWebRoute;

  @override
  int get hashCode => (LiveTvWebRoute).hashCode;
}

final class LibraryWebRoute extends AppWebRoute {
  const LibraryWebRoute();

  @override
  String get path => '/library';

  @override
  bool operator ==(Object other) => other is LibraryWebRoute;

  @override
  int get hashCode => (LibraryWebRoute).hashCode;
}

final class SettingsWebRoute extends AppWebRoute {
  const SettingsWebRoute();

  @override
  String get path => AppWebRoute.settingsPath;

  @override
  bool operator ==(Object other) => other is SettingsWebRoute;

  @override
  int get hashCode => (SettingsWebRoute).hashCode;
}

/// Settings, open on Info & updates.
final class SettingsUpdatesWebRoute extends AppWebRoute {
  const SettingsUpdatesWebRoute();

  @override
  String get path => AppWebRoute.settingsUpdatesPath;

  @override
  bool operator ==(Object other) => other is SettingsUpdatesWebRoute;

  @override
  int get hashCode => (SettingsUpdatesWebRoute).hashCode;
}

final class WatchHistoryWebRoute extends AppWebRoute {
  const WatchHistoryWebRoute();

  @override
  String get path => AppWebRoute.historyPath;

  @override
  bool operator ==(Object other) => other is WatchHistoryWebRoute;

  @override
  int get hashCode => (WatchHistoryWebRoute).hashCode;
}

final class MediaDetailsWebRoute extends AppWebRoute {
  final String mediaId;
  final String mediaType;

  const MediaDetailsWebRoute({required this.mediaId, required this.mediaType});

  @override
  String get path => AppWebRoute.mediaDetailsPath(mediaId, mediaType);

  @override
  bool operator ==(Object other) =>
      other is MediaDetailsWebRoute &&
      other.mediaId == mediaId &&
      other.mediaType == mediaType;

  @override
  int get hashCode => Object.hash(mediaId, mediaType);
}

final class PersonDetailsWebRoute extends AppWebRoute {
  final int personId;

  const PersonDetailsWebRoute({required this.personId});

  @override
  String get path => AppWebRoute.personPath(personId);

  @override
  bool operator ==(Object other) =>
      other is PersonDetailsWebRoute && other.personId == personId;

  @override
  int get hashCode => personId.hashCode;
}
