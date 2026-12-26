import 'dart:typed_data';

import 'package:cinemuse_app/features/problem_report/domain/report_screenshot.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (type, bytes) in [
    (ScreenshotType.png, [0x89, 0x50, 0x4E, 0x47, 0x0D]),
    (ScreenshotType.jpeg, [0xFF, 0xD8, 0xFF, 0xE0]),
    (
      ScreenshotType.webp,
      [...'RIFF'.codeUnits, 1, 2, 3, 4, ...'WEBP'.codeUnits],
    ),
  ]) {
    test('a ${type.name} is known by its first bytes', () {
      expect(ReportScreenshot.from(Uint8List.fromList(bytes))?.type, type);
    });
  }

  test('anything else is refused', () {
    for (final bytes in [
      <int>[],
      'GIF89a'.codeUnits,
      'RIFF1234WAVE'.codeUnits,
    ]) {
      expect(ReportScreenshot.from(Uint8List.fromList(bytes)), isNull);
    }
  });

  test('a picture over 5 MB is refused', () {
    Uint8List png(int size) =>
        Uint8List(size)..setAll(0, [0x89, 0x50, 0x4E, 0x47]);

    expect(ReportScreenshot.from(png(ReportScreenshot.maxBytes)), isNotNull);
    expect(ReportScreenshot.from(png(ReportScreenshot.maxBytes + 1)), isNull);
  });
}
