import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/features/problem_report/data/problem_reports_repository.dart';
import 'package:cinemuse_app/features/problem_report/domain/problem_report.dart';
import 'package:cinemuse_app/features/problem_report/domain/report_screenshot.dart';
import 'package:flutter_test/flutter_test.dart';

/// Keeps what the app sends; fails while [isOffline].
class FakeProblemReportsRepository extends Fake
    implements ProblemReportsRepository {
  final sent = <ProblemReport>[];
  final uploaded = <ReportScreenshot>[];
  bool isOffline = false;

  @override
  Future<String> uploadScreenshot(ReportScreenshot screenshot) async {
    if (isOffline) throw const NetworkFailure('offline');
    uploaded.add(screenshot);
    return 'user-a/picture-${uploaded.length}.png';
  }

  @override
  Future<void> send(ProblemReport report) async {
    if (isOffline) throw const NetworkFailure('offline');
    sent.add(report);
  }
}
