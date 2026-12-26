import 'package:flutter/services.dart';
import 'package:web/web.dart' as web;

/// The browser's own description of itself and its system.
Future<String?> readPlatformDeviceName(
  MethodChannel channel,
  String? Function(String osRelease) parseLinuxName,
) async => 'Web, ${web.window.navigator.userAgent}';
