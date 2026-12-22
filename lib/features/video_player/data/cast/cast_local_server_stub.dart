/// Web stub: local HTTP servers are unavailable in browsers.
class CastLocalServer {
  bool get isRunning => false;
  int? get port => null;
  String? get baseUrl => null;

  Future<void> start({required String targetHost}) =>
      Future.error(UnsupportedError('CastLocalServer is not supported on Web'));

  String registerSubtitle(String content, {bool isVtt = false}) =>
      throw UnsupportedError('CastLocalServer is not supported on Web');

  Future<String> registerLocalManifestPath(String filePath) =>
      Future.error(UnsupportedError('CastLocalServer is not supported on Web'));

  void clearEntries() {}

  Future<void> stop() async {}
}
