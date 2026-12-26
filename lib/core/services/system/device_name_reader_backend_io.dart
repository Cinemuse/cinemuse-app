import 'dart:io';

import 'package:flutter/services.dart';

Future<String?> readPlatformDeviceName(
  MethodChannel channel,
  String? Function(String osRelease) parseLinuxName,
) async {
  if (Platform.isAndroid) return channel.invokeMethod<String>('deviceName');
  if (Platform.isLinux) {
    final name = parseLinuxName(await File('/etc/os-release').readAsString());
    return name == null ? null : 'Linux, $name';
  }
  // Windows puts its name in quotes: "Windows 11 Home" 10.0 (Build 26300).
  return Platform.operatingSystemVersion.replaceAll('"', '');
}
