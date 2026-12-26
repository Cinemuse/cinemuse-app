import 'package:cinemuse_app/core/services/system/device_name_reader_backend.dart';
import 'package:cinemuse_app/core/utils/app_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The device and its system in one line, for a problem report: "samsung
/// SM-A546B, Android 16", "Windows 11 Home 10.0 (Build 26300)".
class DeviceNameReader {
  const DeviceNameReader._();

  static const _logTag = 'DeviceNameReader';
  static const MethodChannel _channel = MethodChannel('com.cinemuse/platform');

  /// Only the kind of system when it gives no more.
  static Future<String> read() async {
    try {
      final name = await readPlatformDeviceName(_channel, parseLinuxName);
      if (name != null && name.isNotEmpty) return name;
    } on Object catch (e, s) {
      AppLogger.warn(_logTag, 'Device not read', error: e, stackTrace: s);
    }
    return defaultTargetPlatform.name;
  }

  /// The `PRETTY_NAME` line of Linux's `/etc/os-release`.
  @visibleForTesting
  static String? parseLinuxName(String osRelease) => RegExp(
    r'^PRETTY_NAME="?([^"\n]+)"?',
    multiLine: true,
  ).firstMatch(osRelease)?.group(1);
}
