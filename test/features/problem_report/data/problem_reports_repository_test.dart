import 'dart:typed_data';

import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/features/problem_report/data/problem_reports_repository.dart';
import 'package:cinemuse_app/features/problem_report/domain/report_screenshot.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockClient extends Mock implements SupabaseClient {}

class _MockAuth extends Mock implements GoTrueClient {}

class _MockStorage extends Mock implements SupabaseStorageClient {}

class _MockFolder extends Mock implements StorageFileApi {}

const _user = User(
  id: 'user-a',
  appMetadata: {},
  userMetadata: {},
  aud: 'authenticated',
  createdAt: '2026-12-26T00:00:00Z',
);

void main() {
  final screenshot = ReportScreenshot.from(
    Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0]),
  )!;
  late _MockAuth auth;
  late _MockFolder folder;
  late ProblemReportsRepository repository;

  setUpAll(() {
    registerFallbackValue(Uint8List(0));
    registerFallbackValue(const FileOptions());
  });

  setUp(() {
    final client = _MockClient();
    final storage = _MockStorage();
    auth = _MockAuth();
    folder = _MockFolder();
    when(() => client.auth).thenReturn(auth);
    when(() => client.storage).thenReturn(storage);
    when(() => storage.from('problem-reports')).thenReturn(folder);
    when(() => auth.currentUser).thenReturn(_user);
    repository = ProblemReportsRepository(client);
  });

  When<Future<String>> upload() => when(
    () => folder.uploadBinary(
      any(),
      any(),
      fileOptions: any(named: 'fileOptions'),
    ),
  );

  test('a picture goes in its sender\'s own folder, with its kind', () async {
    upload().thenAnswer((_) async => 'key');

    final path = await repository.uploadScreenshot(screenshot);

    expect(path, matches(RegExp(r'^user-a/[0-9a-f-]{36}\.jpg$')));
    final options =
        verify(
              () => folder.uploadBinary(
                path,
                screenshot.bytes,
                fileOptions: captureAny(named: 'fileOptions'),
              ),
            ).captured.single
            as FileOptions;
    expect(options.contentType, 'image/jpeg');
  });

  test('a refused picture throws an AppFailure', () {
    upload().thenAnswer((_) async => throw const StorageException('too large'));

    expect(
      () => repository.uploadScreenshot(screenshot),
      throwsA(isA<AppFailure>()),
    );
  });

  test('signed out: an AuthFailure, and nothing is uploaded', () async {
    when(() => auth.currentUser).thenReturn(null);

    await expectLater(
      repository.uploadScreenshot(screenshot),
      throwsA(isA<AuthFailure>()),
    );
    verifyNever(
      () => folder.uploadBinary(
        any(),
        any(),
        fileOptions: any(named: 'fileOptions'),
      ),
    );
  });
}
