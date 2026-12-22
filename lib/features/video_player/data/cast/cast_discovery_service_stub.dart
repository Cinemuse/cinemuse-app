import 'dart:async';
import 'dart:typed_data';

import 'package:cinemuse_app/features/video_player/domain/cast_models.dart';

/// Web stub: UDP mDNS discovery is unavailable in browsers.
class CastDiscoveryService {
  Stream<List<CastDeviceInfo>> get devices => const Stream.empty();

  Future<void> start() async {}

  Future<void> stop() async {}

  static CastDeviceInfo? parseMdnsResponse(Uint8List packet, String senderIp) =>
      null;
}
