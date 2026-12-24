import 'package:cinemuse_app/features/navigation/application/nav_providers.dart';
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

  static AppWebRoute forTab(int tabIndex) {
    return switch (tabIndex) {
      NavTab.explore => const ExploreWebRoute(),
      NavTab.liveTv => const LiveTvWebRoute(),
      NavTab.profile => const LibraryWebRoute(),
      _ => const HomeWebRoute(),
    };
  }

  static AppWebRoute parse(String rawPath) {
    final cleanPath = Uri.tryParse(rawPath)?.path ?? rawPath;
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

    return const HomeWebRoute();
  }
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
