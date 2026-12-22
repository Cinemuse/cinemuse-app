import 'package:cinemuse_app/core/services/system/free_memory_reader_backend.dart';
import 'package:cinemuse_app/core/utils/app_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// How much memory the device can still give to the app, in bytes, as the
/// system counts it (memory in use by caches it can drop counts as free).
class FreeMemoryReader {
  const FreeMemoryReader._();

  static const _logTag = 'FreeMemoryReader';
  static const MethodChannel _channel = MethodChannel('com.cinemuse/platform');

  /// Null when the system doesn't say: the caller then decides without it.
  static Future<int?> read() async {
    try {
      return await readPlatformFreeMemory(_channel, parseMemAvailable);
    } on Object catch (e, s) {
      AppLogger.warn(_logTag, 'Free memory not read', error: e, stackTrace: s);
    }
    return null;
  }

  /// The `MemAvailable` line of Linux's `/proc/meminfo`, which is in KiB.
  @visibleForTesting
  static int? parseMemAvailable(String meminfo) {
    final match = RegExp(
      r'^MemAvailable:\s+(\d+) kB',
      multiLine: true,
    ).firstMatch(meminfo);
    return match == null ? null : int.parse(match.group(1)!) * 1024;
  }
}
