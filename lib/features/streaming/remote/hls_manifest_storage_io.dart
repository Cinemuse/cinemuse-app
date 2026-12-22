import 'dart:io';

import 'package:cinemuse_app/core/utils/app_logger.dart';
import 'package:path_provider/path_provider.dart';

Future<String> writeHlsManifestToTempFile(
  String content,
  String cacheKey,
  Duration maxAge,
  String logTag,
) async {
  Directory tempDir;
  try {
    tempDir = await getTemporaryDirectory();
  } catch (e) {
    AppLogger.debug(logTag, 'No app temp folder, using system temp: $e');
    tempDir = Directory.systemTemp;
  }
  final dir = Directory('${tempDir.path}/movie_playlists');
  await dir.create(recursive: true);
  await deleteStaleHlsManifests(dir, maxAge, logTag);
  final file = File('${dir.path}/movie_${cacheKey.hashCode.abs()}.m3u8');
  await file.writeAsString(content);
  return file.path;
}

Future<void> deleteStaleHlsManifests(
  Directory dir,
  Duration maxAge,
  String logTag,
) async {
  final cutoff = DateTime.now().subtract(maxAge);
  await for (final entity in dir.list()) {
    if (entity is! File || !entity.path.endsWith('.m3u8')) continue;
    try {
      if (entity.lastModifiedSync().isBefore(cutoff)) {
        await entity.delete();
      }
    } on FileSystemException catch (e) {
      AppLogger.warn(logTag, 'Could not delete an old playlist', error: e);
    }
  }
}
