import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cinemuse_app/core/utils/app_logger.dart';
import 'package:cinemuse_app/features/video_player/data/cast/cast_local_server_io.dart';
import 'package:cinemuse_app/features/video_player/domain/cast_models.dart';

/// Pure-Dart UDP mDNS discovery for Chromecast and Android TV devices
/// (`_googlecast._tcp.local`).
///
/// Sends QU-bit PTR queries so devices respond via unicast with numeric IPv4
/// addresses directly, avoiding platform plugin threading bugs and `.local`
/// hostname resolution failures on Windows.
class CastDiscoveryService {
  static const String _logTag = 'CastDiscoveryService';
  static const String multicastAddress = '224.0.0.251';
  static const int mdnsPort = 5353;
  static const Duration _queryInterval = Duration(seconds: 3);

  static final InternetAddress _mdnsGroup = InternetAddress(multicastAddress);
  static final Uint8List _ptrQuery = _buildPtrQuery();

  final List<RawDatagramSocket> _sockets = [];
  final Map<String, CastDeviceInfo> _devices = {};
  final StreamController<List<CastDeviceInfo>> _controller =
      StreamController<List<CastDeviceInfo>>.broadcast();
  Timer? _queryTimer;
  bool _stopped = false;
  bool _started = false;

  /// Stream of discovered devices, sorted alphabetically by friendly name.
  Stream<List<CastDeviceInfo>> get devices => _controller.stream;

  /// Starts sending periodic mDNS PTR queries and listening for replies.
  Future<void> start() async {
    if (_stopped || _started) return;
    _started = true;

    final localAddrs = await _usableLocalIpv4Addresses();
    for (final addr in localAddrs) {
      try {
        final socket = await RawDatagramSocket.bind(addr, 0);
        socket.listen(
          (event) {
            if (event == RawSocketEvent.read) _drainSocket(socket);
          },
          onError: (Object error) {
            AppLogger.debug(_logTag, 'Socket error on ${addr.address}: $error');
          },
        );
        _sockets.add(socket);
      } catch (e) {
        AppLogger.debug(_logTag, 'Skipping interface ${addr.address}: $e');
      }
    }

    // Best-effort listener on 224.0.0.251:5353 for multicast announcements.
    try {
      final multicast = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        mdnsPort,
        reuseAddress: true,
        reusePort: !Platform.isWindows,
      );
      multicast.joinMulticast(_mdnsGroup);
      multicast.listen(
        (event) {
          if (event == RawSocketEvent.read) _drainSocket(multicast);
        },
        onError: (Object error) {
          AppLogger.debug(_logTag, 'Multicast socket error: $error');
        },
      );
      _sockets.add(multicast);
    } catch (e) {
      AppLogger.debug(_logTag, 'Multicast listener unavailable: $e');
    }

    if (_stopped) {
      await stop();
      return;
    }

    // Emit initial empty list once ready so UI knows scanning started.
    if (!_controller.isClosed) _controller.add(const []);

    _sendQueries();
    _queryTimer = Timer.periodic(_queryInterval, (_) => _sendQueries());
  }

  /// Stops discovery, cancels timers, and closes all UDP sockets.
  Future<void> stop() async {
    if (_stopped) return;
    _stopped = true;
    _queryTimer?.cancel();
    _queryTimer = null;
    for (final socket in _sockets) {
      socket.close();
    }
    _sockets.clear();
    if (!_controller.isClosed) await _controller.close();
  }

  void _sendQueries() {
    if (_stopped) return;
    for (final socket in _sockets) {
      try {
        socket.send(_ptrQuery, _mdnsGroup, mdnsPort);
      } catch (e) {
        AppLogger.debug(_logTag, 'Failed to send mDNS query: $e');
      }
    }
  }

  void _drainSocket(RawDatagramSocket socket) {
    while (!_stopped) {
      final datagram = socket.receive();
      if (datagram == null) break;
      final parsed = parseMdnsResponse(datagram.data, datagram.address.address);
      if (parsed == null) continue;
      final existing = _devices[parsed.id];
      if (existing != parsed) {
        _devices[parsed.id] = parsed;
        _emit();
      }
    }
  }

  void _emit() {
    if (_controller.isClosed) return;
    final list = _devices.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    _controller.add(list);
  }

  Future<List<InternetAddress>> _usableLocalIpv4Addresses() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      final out = <InternetAddress>[];
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          if (CastLocalServer.isUsableLanIpv4(addr.address)) {
            out.add(addr);
          }
        }
      }
      if (out.isNotEmpty) return out;
    } catch (e) {
      AppLogger.debug(_logTag, 'Could not list network interfaces: $e');
    }
    return [InternetAddress.anyIPv4];
  }

  /// Builds an RFC 6762 `_googlecast._tcp.local` PTR query with QU=1 so
  /// receivers answer directly via unicast.
  static Uint8List _buildPtrQuery() {
    final out = BytesBuilder(copy: false);
    // Transaction ID (0), flags (0), QDCOUNT (1), AN/NS/AR (0)
    out.add(const [0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0]);
    for (final label in const ['_googlecast', '_tcp', 'local']) {
      out.addByte(label.length);
      out.add(label.codeUnits);
    }
    out.addByte(0);
    // TYPE = PTR (12), CLASS = IN | QU (0x8001)
    out.add(const [0x00, 0x0C, 0x80, 0x01]);
    return out.takeBytes();
  }

  /// Parses an mDNS response packet into a [CastDeviceInfo] with a numeric
  /// IPv4 address (never `.local`), or returns `null` if it is not a Cast
  /// service announcement.
  static CastDeviceInfo? parseMdnsResponse(Uint8List packet, String senderIp) {
    if (packet.length < 12) return null;
    final view = ByteData.sublistView(packet);
    final qdCount = view.getUint16(4, Endian.big);
    final anCount = view.getUint16(6, Endian.big);
    final nsCount = view.getUint16(8, Endian.big);
    final arCount = view.getUint16(10, Endian.big);

    var pos = 12;
    for (var i = 0; i < qdCount; i++) {
      final (_, next) = _readDnsName(packet, pos);
      pos = next + 4;
      if (pos > packet.length) return null;
    }

    final totalRecords = anCount + nsCount + arCount;
    final txt = <String, String>{};
    var sawCastService = false;
    int? port;
    String? ipv4;
    String? instanceName;

    for (var i = 0; i < totalRecords; i++) {
      if (pos >= packet.length) break;
      final (rrName, afterName) = _readDnsName(packet, pos);
      if (afterName + 10 > packet.length) break;
      final rrType = view.getUint16(afterName, Endian.big);
      final rdLen = view.getUint16(afterName + 8, Endian.big);
      final rdataStart = afterName + 10;
      final rdataEnd = rdataStart + rdLen;
      if (rdataEnd > packet.length) break;

      if (rrName.toLowerCase().contains('_googlecast._tcp')) {
        sawCastService = true;
      }

      switch (rrType) {
        case 12: // PTR
          final (target, _) = _readDnsName(packet, rdataStart);
          if (target.toLowerCase().contains('_googlecast._tcp')) {
            sawCastService = true;
            instanceName ??= target.split('.').first;
          }
        case 16: // TXT
          var p = rdataStart;
          while (p < rdataEnd) {
            final len = packet[p++];
            if (p + len > rdataEnd) break;
            final entry = utf8.decode(
              Uint8List.sublistView(packet, p, p + len),
              allowMalformed: true,
            );
            p += len;
            final eq = entry.indexOf('=');
            if (eq > 0) {
              txt[entry.substring(0, eq)] = entry.substring(eq + 1);
            }
          }
        case 33: // SRV
          if (rdLen >= 6) {
            port ??= view.getUint16(rdataStart + 4, Endian.big);
          }
        case 1: // A (IPv4)
          if (rdLen == 4) {
            ipv4 ??=
                '${packet[rdataStart]}.${packet[rdataStart + 1]}.'
                '${packet[rdataStart + 2]}.${packet[rdataStart + 3]}';
          }
      }
      pos = rdataEnd;
    }

    final friendlyName = txt['fn']?.trim();
    final rawId = txt['id']?.trim();
    final hasCastTxt =
        (friendlyName != null && friendlyName.isNotEmpty) ||
        (rawId != null && rawId.isNotEmpty);
    if (!sawCastService && !hasCastTxt) return null;
    if (!hasCastTxt && port == null) return null;

    final host = (ipv4 != null && ipv4.isNotEmpty) ? ipv4 : senderIp;
    final resolvedPort = (port != null && port > 0) ? port : 8009;
    final id = (rawId != null && rawId.isNotEmpty)
        ? rawId
        : '$host:$resolvedPort';
    final name = (friendlyName != null && friendlyName.isNotEmpty)
        ? friendlyName
        : (instanceName != null && instanceName.isNotEmpty
              ? instanceName
              : host);
    final rawModel = txt['md']?.trim();

    return CastDeviceInfo(
      id: id,
      name: name,
      host: host,
      port: resolvedPort,
      modelName: (rawModel != null && rawModel.isNotEmpty) ? rawModel : null,
    );
  }

  static (String name, int nextOffset) _readDnsName(
    Uint8List packet,
    int offset,
  ) {
    final labels = <String>[];
    var pos = offset;
    var jumped = false;
    var origNext = offset;
    final seen = <int>{};

    while (pos < packet.length) {
      if (!seen.add(pos)) break;
      final len = packet[pos];
      if (len == 0) {
        if (!jumped) origNext = pos + 1;
        break;
      }
      if ((len & 0xC0) == 0xC0) {
        if (pos + 1 >= packet.length) break;
        final ptr = ((len & 0x3F) << 8) | packet[pos + 1];
        if (!jumped) origNext = pos + 2;
        jumped = true;
        pos = ptr;
        continue;
      }
      pos++;
      if (pos + len > packet.length) break;
      labels.add(
        utf8.decode(
          Uint8List.sublistView(packet, pos, pos + len),
          allowMalformed: true,
        ),
      );
      pos += len;
    }

    if (!jumped && origNext == offset) {
      origNext = pos;
    }
    return (labels.join('.'), origNext);
  }
}
