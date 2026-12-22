Future<String> writeHlsManifestToTempFile(
  String content,
  String cacheKey,
  Duration maxAge,
  String logTag,
) => Future.error(
  UnsupportedError('Temp HLS manifests are not supported on Web'),
);

Future<void> deleteStaleHlsManifests(
  dynamic dir,
  Duration maxAge,
  String logTag,
) async {}
