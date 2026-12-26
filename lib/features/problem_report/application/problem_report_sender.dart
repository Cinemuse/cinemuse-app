import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/core/services/system/device_name_reader.dart';
import 'package:cinemuse_app/core/utils/app_logger.dart';
import 'package:cinemuse_app/features/problem_report/data/problem_reports_repository.dart';
import 'package:cinemuse_app/features/problem_report/data/screenshot_picker.dart';
import 'package:cinemuse_app/features/problem_report/domain/problem_report.dart';
import 'package:cinemuse_app/features/problem_report/domain/report_log.dart';
import 'package:cinemuse_app/features/problem_report/domain/report_screenshot.dart';
import 'package:cinemuse_app/features/updates/application/update_required_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final problemReportSenderProvider = Provider.autoDispose(
  ProblemReportSender.new,
);

/// Puts a report together (the version, the device and the log are added
/// here) and sends it.
class ProblemReportSender {
  final Ref _ref;

  ProblemReportSender(this._ref);

  /// The picture the user picks, or null when they pick none. Throws a
  /// [ValidationFailure] for one the server would refuse.
  Future<ReportScreenshot?> pickScreenshot() async {
    final bytes = await _ref.read(pickPictureProvider)();
    if (bytes == null) return null;
    final screenshot = ReportScreenshot.from(bytes);
    if (screenshot == null) {
      throw const ValidationFailure('Not a PNG, JPG or WebP up to 5 MB');
    }
    return screenshot;
  }

  /// Throws an [AppFailure] when the report can't be sent.
  Future<void> send({
    required String message,
    String? title,
    String? error,
    ReportScreenshot? screenshot,
  }) async {
    // Read before the first await: the panel may be gone after it.
    final repository = _ref.read(problemReportsRepositoryProvider);
    final version = _ref.read(installedVersionProvider.future);
    final log = reportLog(AppLogger.recent);

    final device = await DeviceNameReader.read();
    final path = screenshot == null
        ? null
        : await repository.uploadScreenshot(screenshot);
    await repository.send(
      ProblemReport(
        message: message.trim(),
        title: title,
        error: error,
        appVersion: (await version).version,
        device: device,
        log: log,
        screenshotPath: path,
      ),
    );
  }
}
