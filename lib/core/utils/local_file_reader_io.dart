import 'dart:io';

Future<List<int>> readLocalFileBytes(String path) => File(path).readAsBytes();

bool localFileExists(String path) => File(path).existsSync();

bool isFileSystemError(Object error) => error is FileSystemException;
