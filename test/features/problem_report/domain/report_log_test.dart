import 'package:cinemuse_app/core/utils/app_logger.dart';
import 'package:cinemuse_app/features/problem_report/domain/report_log.dart';
import 'package:flutter_test/flutter_test.dart';

LogEntry _entry(String message) => LogEntry(
  time: DateTime(2026, 12, 26, 21, 14),
  level: LogLevel.warn,
  tag: 'Tag',
  message: message,
);

void main() {
  group('a link is cut to its site', () {
    for (final (name, text, expected) in [
      (
        'a debrid key in an add-on link',
        'asked https://addon.example/qualityfilter=4k|realdebrid=KEY1/stream/x.json now',
        'asked https://addon.example/… now',
      ),
      (
        'settings written inside the link',
        'https://addon.example/{"service":"KEY1"}/manifest.json failed',
        'https://addon.example/… failed',
      ),
      (
        'a user name and password',
        'http://bob:KEY1@tv.example:8080/live.m3u',
        'http://tv.example:8080/…',
      ),
      ('a key as a query', 'https://a.example?k=KEY1', 'https://a.example/…'),
      ('stremio://', 'stremio://a.example/KEY1', 'stremio://a.example/…'),
      ('slashes in JSON', r'https:\/\/a.example\/KEY1', 'https://a.example/…'),
      (
        'two links',
        'https://a.example/KEY1 https://b.example/KEY1',
        'https://a.example/… https://b.example/…',
      ),
      ('a magnet', 'got magnet:?xt=urn:btih:KEY1&dn=x', 'got magnet:…'),
      ('a bare site', 'at https://a.example', 'at https://a.example'),
      ('no link', 'plain: words // here', 'plain: words // here'),
    ]) {
      test(name, () => expect(cutLinks(text), expected));
    }
  });

  test('one line per entry, oldest first', () {
    expect(
      reportLog([_entry('one'), _entry('two')]),
      '2026-12-26T21:14:00.000 WARN [Tag] one\n'
      '2026-12-26T21:14:00.000 WARN [Tag] two',
    );
  });

  test('a log too long keeps its newest whole lines', () {
    final log = reportLog([
      for (var i = 0; i < 200; i++) _entry('$i ${'x' * 1000}'),
    ]);

    expect(log.length, lessThanOrEqualTo(maxReportLogLength));
    expect(log, startsWith('2026-12-26T'));
    expect(log, contains('[Tag] 199 '));
    expect(log, isNot(contains('[Tag] 0 ')));
  });
}
