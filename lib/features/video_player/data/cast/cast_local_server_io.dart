import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/core/utils/app_logger.dart';

/// Lightweight in-app HTTP server for casting small text assets to a Cast
/// receiver: converted `.srt` -> `.vtt` subtitles and fallback local `.m3u8`
/// manifests.
///
/// Serves only under a random per-session path token and sends CORS +
/// Private Network Access headers on every response.
class CastLocalServer {
  static const String _logTag = 'CastLocalServer';

  final Map<String, _ServedEntry> _entries = {};
  final Random _random = Random.secure();

  HttpServer? _server;
  String? _token;
  String? _advertisedIp;
  int _counter = 0;

  bool get isRunning => _server != null;
  int? get port => _server?.port;
  String? get baseUrl =>
      (_server != null && _advertisedIp != null && _token != null)
      ? 'http://$_advertisedIp:${_server!.port}/$_token'
      : null;

  /// Starts the HTTP server bound to `0.0.0.0:0` and picks the best LAN IPv4
  /// address reachable from [targetHost].
  Future<void> start({required String targetHost}) async {
    if (_server != null) return;
    _token = _generateToken();
    _advertisedIp = await resolveLanIp(targetHost);
    final server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
    _server = server;
    unawaited(server.forEach(_handleRequest));
    AppLogger.info(_logTag, 'Started local cast server at $baseUrl');
  }

  /// Registers subtitle text (converting `.srt` to WebVTT unless [isVtt] is
  /// true) and returns the full HTTP URL for the receiver to fetch.
  String registerSubtitle(String content, {bool isVtt = false}) {
    _ensureRunning();
    final vtt = isVtt ? _normalizeVtt(content) : srtToVtt(content);
    final id = 'sub_${++_counter}.vtt';
    _entries[id] = _ServedEntry(
      bytes: utf8.encode(vtt),
      contentType: 'text/vtt; charset=utf-8',
    );
    return '$baseUrl/$id';
  }

  /// Registers a local HLS playlist file (fallback when a direct HTTPS URL is
  /// unavailable) and returns its HTTP URL.
  Future<String> registerLocalManifest(File file) async {
    _ensureRunning();
    final bytes = await file.readAsBytes();
    final id = 'manifest_${++_counter}.m3u8';
    _entries[id] = _ServedEntry(
      bytes: bytes,
      contentType: 'application/vnd.apple.mpegurl',
    );
    return '$baseUrl/$id';
  }

  /// Registers a local HLS playlist by [filePath].
  Future<String> registerLocalManifestPath(String filePath) =>
      registerLocalManifest(File(filePath));

  /// Removes all currently served entries (e.g. when switching media).
  void clearEntries() {
    _entries.clear();
  }

  /// Stops the HTTP server and clears all served entries.
  Future<void> stop() async {
    _entries.clear();
    final server = _server;
    _server = null;
    _token = null;
    _advertisedIp = null;
    if (server != null) {
      await server.close(force: true);
      AppLogger.info(_logTag, 'Stopped local cast server');
    }
  }

  void _ensureRunning() {
    if (_server == null || _token == null || _advertisedIp == null) {
      throw const StreamingFailure('CastLocalServer has not been started');
    }
  }

  Future<void> _handleRequest(HttpRequest request) async {
    final res = request.response;
    res.headers.set('Access-Control-Allow-Origin', '*');
    res.headers.set('Access-Control-Allow-Methods', 'GET, HEAD, OPTIONS');
    res.headers.set('Access-Control-Allow-Headers', '*');
    res.headers.set('Access-Control-Private-Network', 'true');

    if (request.method == 'OPTIONS') {
      res.statusCode = HttpStatus.noContent;
      await res.close();
      return;
    }

    final segments = request.uri.pathSegments;
    if (segments.length != 2 || segments[0] != _token) {
      res.statusCode = HttpStatus.forbidden;
      await res.close();
      return;
    }

    final entry = _entries[segments[1]];
    if (entry == null) {
      res.statusCode = HttpStatus.notFound;
      await res.close();
      return;
    }

    res.statusCode = HttpStatus.ok;
    res.headers.set(HttpHeaders.contentTypeHeader, entry.contentType);
    res.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
    res.contentLength = entry.bytes.length;
    if (request.method != 'HEAD') {
      res.add(entry.bytes);
    }
    await res.close();
  }

  String _generateToken() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// Resolves the best non-loopback, non-Tailscale IPv4 address for
  /// [targetHost].
  static Future<String> resolveLanIp(String targetHost) async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      final candidates = [
        for (final iface in interfaces)
          for (final addr in iface.addresses) addr.address,
      ];
      return selectLanIp(candidates, targetHost);
    } catch (e) {
      AppLogger.warn(_logTag, 'Failed to list network interfaces', error: e);
      return '127.0.0.1';
    }
  }

  /// Pure LAN IPv4 selection helper (prefers matching `/24` subnet, avoids
  /// loopback, link-local, and Tailscale `100.64.0.0/10` addresses).
  static String selectLanIp(List<String> candidateIps, String targetHost) {
    final valid = candidateIps.where(isUsableLanIpv4).toList();
    if (valid.isEmpty) return '127.0.0.1';

    final targetParts = _parseIpv4(targetHost);
    if (targetParts != null) {
      for (final ip in valid) {
        final parts = _parseIpv4(ip);
        if (parts != null &&
            parts[0] == targetParts[0] &&
            parts[1] == targetParts[1] &&
            parts[2] == targetParts[2]) {
          return ip;
        }
      }
    }

    for (final ip in valid) {
      if (_isRfc1918(ip)) return ip;
    }
    return valid.first;
  }

  /// True for non-loopback, non-link-local, non-Tailscale (CGNAT) IPv4s.
  static bool isUsableLanIpv4(String ip) {
    final parts = _parseIpv4(ip);
    if (parts == null) return false;
    final a = parts[0];
    final b = parts[1];
    if (a == 127) return false; // loopback
    if (a == 169 && b == 254) return false; // link-local
    if (a == 100 && b >= 64 && b <= 127) return false; // CGNAT / Tailscale
    return true;
  }

  static bool _isRfc1918(String ip) {
    final parts = _parseIpv4(ip);
    if (parts == null) return false;
    final a = parts[0];
    final b = parts[1];
    return a == 10 ||
        (a == 192 && b == 168) ||
        (a == 172 && b >= 16 && b <= 31);
  }

  static List<int>? _parseIpv4(String ip) {
    final raw = ip.split('.');
    if (raw.length != 4) return null;
    final out = <int>[];
    for (final part in raw) {
      final value = int.tryParse(part);
      if (value == null || value < 0 || value > 255) return null;
      out.add(value);
    }
    return out;
  }

  static final _timestampComma = RegExp(
    r'(\d{2}:\d{2}:\d{2}),(\d{3})(\s*-->\s*)(\d{2}:\d{2}:\d{2}),(\d{3})',
  );

  /// Converts an SRT subtitle string to WebVTT format.
  static String srtToVtt(String input) {
    final normalized = _normalizeLineEndings(input);
    if (normalized.trimLeft().startsWith('WEBVTT')) {
      return normalized;
    }
    final converted = normalized.replaceAllMapped(
      _timestampComma,
      (m) => '${m[1]}.${m[2]}${m[3]}${m[4]}.${m[5]}',
    );
    return 'WEBVTT\n\n$converted';
  }

  static String _normalizeVtt(String input) {
    final normalized = _normalizeLineEndings(input);
    return normalized.trimLeft().startsWith('WEBVTT')
        ? normalized
        : 'WEBVTT\n\n$normalized';
  }

  static String _normalizeLineEndings(String input) {
    var out = input;
    if (out.startsWith('\uFEFF')) {
      out = out.substring(1);
    }
    return out.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  }
}

class _ServedEntry {
  final Uint8List bytes;
  final String contentType;

  const _ServedEntry({required this.bytes, required this.contentType});
}
