/// Web stub: no on-disk playlist copies in browsers.
class PlaylistCopyStorage {
  PlaylistCopyStorage({dynamic directory});

  Future<String?> load(String playlistId, {required String url}) async => null;

  Future<void> save(String playlistId, String url, String text) async {}

  Future<void> delete(String playlistId) async {}
}
