import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

QueryExecutor openDatabaseConnection() {
  return LazyDatabase(() async {
    final supportDir = await getApplicationSupportDirectory();
    final dataDir = Directory(p.join(supportDir.path, 'data'));
    if (!dataDir.existsSync()) await dataDir.create(recursive: true);
    return NativeDatabase.createInBackground(
      File(p.join(dataDir.path, 'cinemuse.sqlite')),
    );
  });
}
