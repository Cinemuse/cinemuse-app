import 'dart:convert';
import 'dart:typed_data';

import 'package:cinemuse_app/features/video_player/data/cast/cast_discovery_service.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List _dnsName(List<String> labels) {
  final out = BytesBuilder(copy: false);
  for (final label in labels) {
    final bytes = utf8.encode(label);
    out.addByte(bytes.length);
    out.add(bytes);
  }
  out.addByte(0);
  return out.takeBytes();
}

void _writeRr(BytesBuilder out, List<String> name, int type, Uint8List rdata) {
  out.add(_dnsName(name));
  final meta = ByteData(10)
    ..setUint16(0, type, Endian.big)
    ..setUint16(2, 1, Endian.big) // IN
    ..setUint32(4, 120, Endian.big) // TTL
    ..setUint16(8, rdata.length, Endian.big);
  out.add(meta.buffer.asUint8List());
  out.add(rdata);
}

Uint8List _buildCastResponse({
  bool includeA = true,
  bool includeCastService = true,
  String friendlyName = 'Camera da letto sere',
  String id = 'e945ed50effef4908dbb5254c68d4880',
  String model = 'Chromecast',
  int port = 8009,
}) {
  final out = BytesBuilder(copy: false);
  final anCount = includeCastService ? (includeA ? 4 : 3) : 1;
  final header = ByteData(12)
    ..setUint16(2, 0x8400, Endian.big) // response
    ..setUint16(6, anCount, Endian.big);
  out.add(header.buffer.asUint8List());

  if (includeCastService) {
    // PTR _googlecast._tcp.local -> instance._googlecast._tcp.local
    _writeRr(
      out,
      const ['_googlecast', '_tcp', 'local'],
      12,
      _dnsName(const ['Chromecast-123', '_googlecast', '_tcp', 'local']),
    );
    // SRV with port
    final srv = BytesBuilder(copy: false);
    final srvHdr = ByteData(6)
      ..setUint16(0, 0, Endian.big)
      ..setUint16(2, 0, Endian.big)
      ..setUint16(4, port, Endian.big);
    srv.add(srvHdr.buffer.asUint8List());
    srv.add(_dnsName(const ['e945ed50.local']));
    _writeRr(
      out,
      const ['Chromecast-123', '_googlecast', '_tcp', 'local'],
      33,
      srv.takeBytes(),
    );
  }

  // TXT record
  final txt = BytesBuilder(copy: false);
  if (includeCastService) {
    for (final kv in ['id=$id', 'fn=$friendlyName', 'md=$model']) {
      final b = utf8.encode(kv);
      txt.addByte(b.length);
      txt.add(b);
    }
  } else {
    final b = utf8.encode('foo=bar');
    txt.addByte(b.length);
    txt.add(b);
  }
  _writeRr(
    out,
    includeCastService
        ? const ['Chromecast-123', '_googlecast', '_tcp', 'local']
        : const ['printer', '_ipp', '_tcp', 'local'],
    16,
    txt.takeBytes(),
  );

  if (includeCastService && includeA) {
    _writeRr(
      out,
      const ['e945ed50', 'local'],
      1,
      Uint8List.fromList([192, 168, 1, 17]),
    );
  }

  return out.takeBytes();
}

void main() {
  group('CastDiscoveryService.parseMdnsResponse', () {
    test('extracts IPv4 host, port, friendly name, id, and model', () {
      final packet = _buildCastResponse();
      final info = CastDiscoveryService.parseMdnsResponse(
        packet,
        '192.168.1.99',
      );

      expect(info, isNotNull);
      expect(info!.host, '192.168.1.17');
      expect(info.port, 8009);
      expect(info.name, 'Camera da letto sere');
      expect(info.id, 'e945ed50effef4908dbb5254c68d4880');
      expect(info.modelName, 'Chromecast');
    });

    test('falls back to UDP sender IP when A record is omitted', () {
      final packet = _buildCastResponse(includeA: false);
      final info = CastDiscoveryService.parseMdnsResponse(
        packet,
        '192.168.1.17',
      );

      expect(info, isNotNull);
      expect(info!.host, '192.168.1.17');
      expect(info.host.contains('.local'), isFalse);
    });

    test('ignores non-Cast mDNS responses', () {
      final packet = _buildCastResponse(includeCastService: false);
      final info = CastDiscoveryService.parseMdnsResponse(
        packet,
        '192.168.1.50',
      );

      expect(info, isNull);
    });

    test('handles compressed DNS names safely', () {
      final out = BytesBuilder(copy: false);
      final header = ByteData(12)
        ..setUint16(2, 0x8400, Endian.big)
        ..setUint16(6, 2, Endian.big);
      out.add(header.buffer.asUint8List());
      // Record 1 at offset 12: PTR _googlecast._tcp.local -> inst + ptr(12)
      final ptrName = _dnsName(const ['_googlecast', '_tcp', 'local']);
      final ptrTarget = BytesBuilder(copy: false)
        ..addByte(4)
        ..add(utf8.encode('inst'))
        ..add(const [0xC0, 12]);
      final ptrData = ptrTarget.takeBytes();
      out.add(ptrName);
      out.add(
        (ByteData(10)
              ..setUint16(0, 12, Endian.big)
              ..setUint16(2, 1, Endian.big)
              ..setUint32(4, 120, Endian.big)
              ..setUint16(8, ptrData.length, Endian.big))
            .buffer
            .asUint8List(),
      );
      out.add(ptrData);

      // Record 2: TXT pointing via compression to offset 12
      final txt = BytesBuilder(copy: false);
      for (final kv in ['id=abc123', 'fn=Living Room']) {
        final b = utf8.encode(kv);
        txt.addByte(b.length);
        txt.add(b);
      }
      final txtData = txt.takeBytes();
      out.add(const [0xC0, 12]);
      out.add(
        (ByteData(10)
              ..setUint16(0, 16, Endian.big)
              ..setUint16(2, 1, Endian.big)
              ..setUint32(4, 120, Endian.big)
              ..setUint16(8, txtData.length, Endian.big))
            .buffer
            .asUint8List(),
      );
      out.add(txtData);

      final info = CastDiscoveryService.parseMdnsResponse(
        out.takeBytes(),
        '192.168.1.42',
      );
      expect(info, isNotNull);
      expect(info!.id, 'abc123');
      expect(info.name, 'Living Room');
      expect(info.host, '192.168.1.42');
      expect(info.port, 8009);
    });
  });
}
