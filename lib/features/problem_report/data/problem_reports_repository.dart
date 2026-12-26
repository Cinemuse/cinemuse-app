import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/core/error/supabase_failure.dart';
import 'package:cinemuse_app/core/services/system/supabase_service.dart';
import 'package:cinemuse_app/features/problem_report/domain/problem_report.dart';
import 'package:cinemuse_app/features/problem_report/domain/report_screenshot.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

final problemReportsRepositoryProvider = Provider.autoDispose(
  (ref) => ProblemReportsRepository(ref.watch(supabaseClientProvider)),
);

/// Sends problem reports to the server. The app can't read them back.
class ProblemReportsRepository {
  static const _table = 'problem_reports';
  static const _folder = 'problem-reports';

  final SupabaseClient _client;

  ProblemReportsRepository(this._client);

  /// Uploads [screenshot] and returns its path, for the report's row.
  Future<String> uploadScreenshot(ReportScreenshot screenshot) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw const AuthFailure('Not signed in');
    // The server takes a picture only in its sender's own folder.
    final path = '$userId/${const Uuid().v4()}.${screenshot.type.extension}';
    await _client.storage
        .from(_folder)
        .uploadBinary(
          path,
          screenshot.bytes,
          fileOptions: FileOptions(contentType: screenshot.type.mimeType),
        )
        .withAppFailure();
    return path;
  }

  Future<void> send(ProblemReport report) async {
    await _client.from(_table).insert(report.toRow()).withAppFailure();
  }
}
