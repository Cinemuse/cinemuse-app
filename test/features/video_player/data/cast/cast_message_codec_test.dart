import 'dart:typed_data';

import 'package:cinemuse_app/features/video_player/data/cast/cast_message_codec.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CastMessageCodec', () {
    test('round-trips encode and decode including UTF-8 payload', () {
      const original = CastMessage(
        sourceId: 'sender-0',
        destinationId: 'receiver-0',
        namespace: 'urn:x-cast:com.google.cast.receiver',
        payloadUtf8: '{"type":"LAUNCH","appId":"470EC56A","note":"caffè"}',
      );

      final encoded = CastMessageCodec.encode(original);
      final decoded = CastMessageCodec.decode(encoded);

      expect(decoded, original);
      expect(decoded.jsonPayload?['appId'], '470EC56A');
      expect(decoded.jsonPayload?['note'], 'caffè');
    });

    test('reassembles a frame split 1 byte at a time', () {
      const msg = CastMessage(
        sourceId: 'sender-0',
        destinationId: 'app-transport-1',
        namespace: 'urn:x-cast:com.google.cast.media',
        payloadUtf8:
            '{"type":"MEDIA_STATUS","status":[{"playerState":"PLAYING"}]}',
      );
      final frame = CastMessageCodec.encodeFrame(msg);
      final decoder = CastFrameDecoder();

      final received = <CastMessage>[];
      for (var i = 0; i < frame.length; i++) {
        received.addAll(decoder.addChunk(Uint8List.fromList([frame[i]])));
      }

      expect(received, [msg]);
    });

    test('extracts multiple coalesced frames from a single chunk', () {
      const first = CastMessage(
        sourceId: 'receiver-0',
        destinationId: 'sender-0',
        namespace: 'urn:x-cast:com.google.cast.tp.heartbeat',
        payloadUtf8: '{"type":"PONG"}',
      );
      const second = CastMessage(
        sourceId: 'app-1',
        destinationId: 'sender-0',
        namespace: 'urn:x-cast:com.google.cast.media',
        payloadUtf8: '{"type":"MEDIA_STATUS","status":[]}',
      );
      final f1 = CastMessageCodec.encodeFrame(first);
      final f2 = CastMessageCodec.encodeFrame(second);
      final combined = Uint8List(f1.length + f2.length)
        ..setRange(0, f1.length, f1)
        ..setRange(f1.length, f1.length + f2.length, f2);

      final decoder = CastFrameDecoder();
      final decoded = decoder.addChunk(combined);

      expect(decoded, [first, second]);
    });

    test('throws FormatException on zero or oversized frame length', () {
      final zeroFrame = Uint8List(4);
      expect(
        () => CastFrameDecoder().addChunk(zeroFrame),
        throwsFormatException,
      );

      final hugeFrame = Uint8List(4);
      ByteData.view(
        hugeFrame.buffer,
      ).setUint32(0, CastMessageCodec.maxFrameBytes + 1, Endian.big);
      expect(
        () => CastFrameDecoder().addChunk(hugeFrame),
        throwsFormatException,
      );
    });
  });
}
