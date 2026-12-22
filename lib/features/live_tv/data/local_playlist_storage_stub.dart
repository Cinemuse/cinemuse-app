/// Web stub: local playlist files are unavailable in browsers.
class LocalPlaylistStorage {
  LocalPlaylistStorage._();

  static Future<String> copyPlaylistPath(String sourcePath) => Future.error(
    UnsupportedError('Local playlists are not supported on Web'),
  );

  static Future<void> deletePlaylistFile(String filenameOrLegacyPath) async {}

  static Future<String> resolveToAbsolutePath(
    String filenameOrLegacyPath,
  ) async => filenameOrLegacyPath;
}
