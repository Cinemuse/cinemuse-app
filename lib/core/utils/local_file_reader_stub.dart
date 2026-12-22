Future<List<int>> readLocalFileBytes(String path) => Future.error(
  UnsupportedError('Reading local files is not supported on Web'),
);

bool localFileExists(String path) => false;

bool isFileSystemError(Object error) => false;
