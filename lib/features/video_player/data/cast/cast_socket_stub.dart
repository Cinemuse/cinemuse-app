import 'dart:async';

import 'package:cinemuse_app/features/video_player/data/cast/cast_message_codec.dart';

/// Abstract transport for CastV2 messages (real TLS socket or test double).
abstract class CastTransport {
  Stream<CastMessage> get messages;
  bool get isClosed;
  Future<void> send(CastMessage message);
  Future<void> close();
}

/// Web stub: raw TLS sockets are unavailable in browsers.
class CastTlsSocket implements CastTransport {
  CastTlsSocket._();

  static Future<CastTlsSocket> connect(
    String host, {
    int port = 8009,
    Duration timeout = const Duration(seconds: 10),
  }) => Future.error(UnsupportedError('CastTlsSocket is not supported on Web'));

  @override
  Stream<CastMessage> get messages => const Stream.empty();

  @override
  bool get isClosed => true;

  @override
  Future<void> send(CastMessage message) async {}

  @override
  Future<void> close() async {}
}
