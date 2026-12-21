import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/features/video_player/data/cast/cast_message_codec.dart';

/// Abstract transport for CastV2 messages (real TLS socket or test double).
abstract class CastTransport {
  Stream<CastMessage> get messages;
  bool get isClosed;
  Future<void> send(CastMessage message);
  Future<void> close();
}

/// TLS socket transport over port 8009 with proper TCP frame reassembly.
class CastTlsSocket implements CastTransport {
  final SecureSocket _socket;
  final StreamController<CastMessage> _controller =
      StreamController<CastMessage>.broadcast();
  final CastFrameDecoder _decoder = CastFrameDecoder();
  StreamSubscription<Uint8List>? _socketSub;
  bool _isClosed = false;

  CastTlsSocket._(this._socket) {
    _socketSub = _socket.listen(
      (chunk) {
        try {
          for (final message in _decoder.addChunk(chunk)) {
            if (!_controller.isClosed) _controller.add(message);
          }
        } catch (e, st) {
          if (!_controller.isClosed) _controller.addError(e, st);
          unawaited(close());
        }
      },
      onError: (Object error, StackTrace st) {
        if (!_controller.isClosed) _controller.addError(error, st);
        unawaited(close());
      },
      onDone: () {
        unawaited(close());
      },
      cancelOnError: false,
    );
  }

  /// Connects to a Cast receiver over LAN TLS port 8009.
  static Future<CastTlsSocket> connect(
    String host, {
    int port = 8009,
    Duration timeout = const Duration(seconds: 10),
  }) async {
    try {
      // Chromecast devices present a device-specific self-signed TLS
      // certificate on local port 8009 that is not chained to a public CA, so
      // CastV2 senders must accept it to establish the local control channel.
      // Closed by CastTlsSocket.close() once ownership transfers below.
      // ignore: close_sinks
      final socket = await SecureSocket.connect(
        host,
        port,
        onBadCertificate: (_) => true,
        timeout: timeout,
      );
      return CastTlsSocket._(socket);
    } on SocketException catch (e, st) {
      throw NetworkFailure(
        'Could not connect to Cast device at $host:$port',
        cause: e,
        stackTrace: st,
      );
    } on TimeoutException catch (e, st) {
      throw NetworkFailure(
        'Timed out connecting to Cast device at $host:$port',
        cause: e,
        stackTrace: st,
      );
    }
  }

  @override
  Stream<CastMessage> get messages => _controller.stream;

  @override
  bool get isClosed => _isClosed;

  @override
  Future<void> send(CastMessage message) async {
    if (_isClosed) return;
    _socket.add(CastMessageCodec.encodeFrame(message));
    await _socket.flush();
  }

  @override
  Future<void> close() async {
    if (_isClosed) return;
    _isClosed = true;
    _decoder.clear();
    await _socketSub?.cancel();
    _socketSub = null;
    try {
      await _socket.close();
    } catch (_) {
      _socket.destroy();
    }
    if (!_controller.isClosed) await _controller.close();
  }
}
