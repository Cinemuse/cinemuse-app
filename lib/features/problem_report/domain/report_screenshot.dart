import 'dart:typed_data';

/// The kinds of picture the server takes.
enum ScreenshotType {
  png('png', 'image/png'),
  jpeg('jpg', 'image/jpeg'),
  webp('webp', 'image/webp');

  final String extension;
  final String mimeType;

  const ScreenshotType(this.extension, this.mimeType);
}

/// A picture added to a report.
class ReportScreenshot {
  /// The server refuses a bigger one.
  static const maxBytes = 5 * 1024 * 1024;

  final Uint8List bytes;
  final ScreenshotType type;

  const ReportScreenshot._(this.bytes, this.type);

  /// Null when [bytes] are not a picture the server takes, or too many. Told
  /// by the first bytes: a file's name can lie, and a browser may give none.
  static ReportScreenshot? from(Uint8List bytes) {
    if (bytes.length > maxBytes) return null;
    final type = _typeOf(bytes);
    return type == null ? null : ReportScreenshot._(bytes, type);
  }

  static ScreenshotType? _typeOf(Uint8List bytes) {
    bool hasAt(int start, List<int> signature) =>
        bytes.length >= start + signature.length &&
        signature.indexed.every((e) => bytes[start + e.$1] == e.$2);

    if (hasAt(0, const [0x89, 0x50, 0x4E, 0x47])) return ScreenshotType.png;
    if (hasAt(0, const [0xFF, 0xD8, 0xFF])) return ScreenshotType.jpeg;
    // "RIFF", four bytes of size, "WEBP".
    if (hasAt(0, const [0x52, 0x49, 0x46, 0x46]) &&
        hasAt(8, const [0x57, 0x45, 0x42, 0x50])) {
      return ScreenshotType.webp;
    }
    return null;
  }
}
