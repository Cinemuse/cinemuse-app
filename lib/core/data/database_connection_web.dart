import 'package:cinemuse_app/core/utils/app_logger.dart';
import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';

QueryExecutor openDatabaseConnection() {
  return DatabaseConnection.delayed(
    Future(() async {
      final result = await WasmDatabase.open(
        databaseName: 'cinemuse',
        sqlite3Uri: Uri.parse('/sqlite3.wasm'),
        driftWorkerUri: Uri.parse('/drift_worker.js'),
      );
      if (result.missingFeatures.isNotEmpty) {
        AppLogger.warn(
          'Database',
          'Using ${result.chosenImplementation}; missing browser features: '
              '${result.missingFeatures}',
        );
      }
      return result.resolvedExecutor;
    }),
  );
}
