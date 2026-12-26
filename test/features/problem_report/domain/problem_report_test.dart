import 'package:cinemuse_app/features/problem_report/domain/problem_report.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the row has only the columns the app may write', () {
    const report = ProblemReport(
      message: 'No posters',
      title: 'Dark',
      error: 'Nothing plays',
      appVersion: '2.3.0',
      device: 'Windows 11',
      log: 'a line',
      screenshotPath: 'user/one.png',
    );

    // Any other column makes the database refuse the whole row.
    expect(report.toRow(), {
      'message': 'No posters',
      'title': 'Dark',
      'error': 'Nothing plays',
      'app_version': '2.3.0',
      'device': 'Windows 11',
      'log': 'a line',
      'screenshot': 'user/one.png',
    });
  });

  test('texts are cut to what the database takes, never through an emoji', () {
    final row = ProblemReport(
      message: '😀' * 5000,
      title: 't' * 600,
      appVersion: '2.3.0',
      device: 'd' * 600,
      log: 'before\u0000after',
    ).toRow();

    expect(row['message'], '😀' * ProblemReport.maxMessageLength);
    expect(row['title'], hasLength(500));
    expect(row['device'], hasLength(500));
    expect(row['log'], 'beforeafter');
    expect(row['error'], isNull);
  });
}
