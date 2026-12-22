import 'dart:io';

import 'package:path/path.dart' as p;

Future<void> openLocalFileLocation(String absolutePath) async {
  if (Platform.isWindows) {
    await Process.run('explorer', ['/select,', absolutePath]);
  } else if (Platform.isLinux) {
    final dirPath = p.dirname(absolutePath);
    await Process.run('xdg-open', [dirPath]);
  }
}
