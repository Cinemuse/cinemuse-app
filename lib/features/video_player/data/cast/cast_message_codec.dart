import 'dart:convert';
import 'dart:typed_data';

/// A single CastV2 protocol message (UTF-8 string payload).
class CastMessage {
  final String sourceId;
  final String destinationId;
  final String namespace;
  final String payloadUtf8;

  const CastMessage({
    required this.sourceId,
    required this.destinationId,
    required this.namespace,
    required this.payloadUtf8,
  });

  /// Decodes [payloadUtf8] as a JSON object, or returns null if malformed.
  Map<String, dynamic>? get jsonPayload {
    if (payloadUtf8.isEmpty) return null;
    try {
      final decoded = jsonDecode(payloadUtf8);
      return decoded is Map<String, dynamic>
          ? decoded
          : (decoded is Map ? Map<String, dynamic>.from(decoded) : null);
    } catch (_) {
      return null;
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CastMessage &&
          runtimeType == other.runtimeType &&
          sourceId == other.sourceId &&
          destinationId == other.destinationId &&
          namespace == other.namespace &&
          payloadUtf8 == other.payloadUtf8;

  @override
  int get hashCode =>
      Object.hash(sourceId, destinationId, namespace, payloadUtf8);

  @override
  String toString() =>
      'CastMessage($sourceId -> $destinationId [$namespace] ${payloadUtf8.length}B)';
}

/// Minimal protobuf wire codec and TCP length-prefixed framing for CastV2.
///
/// Protobuf schema (`extensions.api.cast_channel.CastMessage`):
/// - field 1: `protocol_version` (varint, 0 = CASTV2_1_0)
/// - field 2: `source_id` (string)
/// - field 3: `destination_id` (string)
/// - field 4: `namespace` (string)
/// - field 5: `payload_type` (varint, 0 = STRING, 1 = BINARY)
/// - field 6: `payload_utf8` (string)
/// - field 7: `payload_binary` (bytes)
class CastMessageCodec {
  static const int maxFrameBytes = 4 * 1024 * 1024; // 4 MiB safety limit

  const CastMessageCodec._();

  /// Encodes [message] into raw protobuf bytes (without length prefix).
  static Uint8List encode(CastMessage message) {
    final builder = BytesBuilder(copy: false);
    // field 1: protocol_version = 0 (CASTV2_1_0)
    _writeTag(builder, 1, 0);
    _writeVarint(builder, 0);
    // field 2: source_id
    _writeString(builder, 2, message.sourceId);
    // field 3: destination_id
    _writeString(builder, 3, message.destinationId);
    // field 4: namespace
    _writeString(builder, 4, message.namespace);
    // field 5: payload_type = 0 (STRING)
    _writeTag(builder, 5, 0);
    _writeVarint(builder, 0);
    // field 6: payload_utf8
    _writeString(builder, 6, message.payloadUtf8);
    return builder.takeBytes();
  }

  /// Encodes [message] with a 4-byte big-endian length prefix for TCP/TLS.
  static Uint8List encodeFrame(CastMessage message) {
    final payload = encode(message);
    if (payload.length > maxFrameBytes) {
      throw FormatException(
        'CastV2 frame exceeds $maxFrameBytes bytes (${payload.length})',
      );
    }
    final frame = Uint8List(4 + payload.length);
    ByteData.view(frame.buffer).setUint32(0, payload.length, Endian.big);
    frame.setRange(4, frame.length, payload);
    return frame;
  }

  /// Decodes raw protobuf bytes into a [CastMessage].
  static CastMessage decode(Uint8List bytes) {
    var pos = 0;
    var sourceId = '';
    var destinationId = '';
    var namespace = '';
    var payloadUtf8 = '';

    while (pos < bytes.length) {
      final (tag, afterTag) = _readVarint(bytes, pos);
      pos = afterTag;
      final fieldNumber = tag >> 3;
      final wireType = tag & 0x07;

      switch (wireType) {
        case 0: // varint (protocol_version, payload_type, etc.)
          final (_, next) = _readVarint(bytes, pos);
          pos = next;
        case 2: // length-delimited (strings / bytes)
          final (length, start) = _readVarint(bytes, pos);
          final end = start + length;
          if (length < 0 || end > bytes.length) {
            throw const FormatException('Truncated CastV2 protobuf field');
          }
          if (fieldNumber == 2) {
            sourceId = utf8.decode(bytes.sublist(start, end));
          } else if (fieldNumber == 3) {
            destinationId = utf8.decode(bytes.sublist(start, end));
          } else if (fieldNumber == 4) {
            namespace = utf8.decode(bytes.sublist(start, end));
          } else if (fieldNumber == 6) {
            payloadUtf8 = utf8.decode(bytes.sublist(start, end));
          }
          // Field 7 (payload_binary) and unknown fields are skipped safely.
          pos = end;
        case 1: // 64-bit
          if (pos + 8 > bytes.length) {
            throw const FormatException('Truncated 64-bit CastV2 field');
          }
          pos += 8;
        case 5: // 32-bit
          if (pos + 4 > bytes.length) {
            throw const FormatException('Truncated 32-bit CastV2 field');
          }
          pos += 4;
        default:
          throw FormatException('Unsupported CastV2 wire type: $wireType');
      }
    }

    return CastMessage(
      sourceId: sourceId,
      destinationId: destinationId,
      namespace: namespace,
      payloadUtf8: payloadUtf8,
    );
  }

  static void _writeTag(BytesBuilder builder, int fieldNumber, int wireType) {
    _writeVarint(builder, (fieldNumber << 3) | wireType);
  }

  static void _writeString(BytesBuilder builder, int fieldNumber, String val) {
    final encoded = utf8.encode(val);
    _writeTag(builder, fieldNumber, 2);
    _writeVarint(builder, encoded.length);
    builder.add(encoded);
  }

  static void _writeVarint(BytesBuilder builder, int value) {
    var v = value;
    while (v >= 0x80) {
      builder.addByte((v & 0x7F) | 0x80);
      v >>= 7;
    }
    builder.addByte(v);
  }

  static (int value, int nextOffset) _readVarint(Uint8List bytes, int offset) {
    var result = 0;
    var shift = 0;
    var pos = offset;
    while (true) {
      if (pos >= bytes.length) {
        throw const FormatException('Truncated varint in CastV2 message');
      }
      if (shift > 63) {
        throw const FormatException('Varint overflow in CastV2 message');
      }
      final byte = bytes[pos++];
      result |= (byte & 0x7F) << shift;
      if ((byte & 0x80) == 0) {
        return (result, pos);
      }
      shift += 7;
    }
  }
}

/// Reassembles 4-byte big-endian length-prefixed CastV2 frames from an
/// arbitrary TCP/TLS byte stream (handles split and coalesced packets).
class CastFrameDecoder {
  final BytesBuilder _buffer = BytesBuilder(copy: false);

  /// Appends [chunk] and returns all complete [CastMessage] frames extracted.
  List<CastMessage> addChunk(Uint8List chunk) {
    if (chunk.isEmpty) return const [];
    _buffer.add(chunk);
    final data = _buffer.takeBytes();
    var offset = 0;
    final messages = <CastMessage>[];

    while (data.length - offset >= 4) {
      final length = ByteData.sublistView(
        data,
        offset,
        offset + 4,
      ).getUint32(0, Endian.big);
      if (length == 0 || length > CastMessageCodec.maxFrameBytes) {
        throw FormatException('Invalid CastV2 frame length: $length');
      }
      if (data.length - offset < 4 + length) {
        break;
      }
      final frameBytes = Uint8List.sublistView(
        data,
        offset + 4,
        offset + 4 + length,
      );
      messages.add(CastMessageCodec.decode(frameBytes));
      offset += 4 + length;
    }

    if (offset < data.length) {
      _buffer.add(Uint8List.sublistView(data, offset));
    }
    return messages;
  }

  /// Clears any buffered partial frame bytes.
  void clear() {
    _buffer.clear();
  }
}
