import 'package:cinemuse_app/features/streaming/models/stream_candidate.dart';

class ResolvedStream {
  final String url;
  final String? mimeType;
  final String? filename;
  final List<Map<String, dynamic>> files;
  final int? activeFileId;
  final String provider; // The name of the service that resolved this stream
  final StreamCandidate candidate; // The original candidate this came from
  final Map<String, String>? headers;
  final String? castUrl;
  final bool isCastable;

  ResolvedStream({
    required this.url,
    this.mimeType,
    this.filename,
    this.files = const [],
    this.activeFileId,
    required this.provider,
    required this.candidate,
    this.headers,
    this.castUrl,
    this.isCastable = false,
  });
}
