import 'package:flutter/services.dart';

Future<int?> readPlatformFreeMemory(
  MethodChannel channel,
  int? Function(String meminfo) parseMemAvailable,
) async => null;
