import 'dart:io';
import 'dart:typed_data';

import 'package:cinemuse_app/core/application/provider_retry.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/utils/app_logger.dart';
import 'package:cinemuse_app/features/problem_report/data/problem_reports_repository.dart';
import 'package:cinemuse_app/features/problem_report/data/screenshot_picker.dart';
import 'package:cinemuse_app/features/problem_report/presentation/problem_report_sheet.dart';
import 'package:cinemuse_app/features/updates/application/update_required_provider.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/l10n/app_localizations_it.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../helpers/app_font.dart';
import '../fake_problem_reports.dart';

void main() {
  final it = AppLocalizationsIt();
  late FakeProblemReportsRepository repository;
  Uint8List? picked;

  setUpAll(loadAppFont);
  setUp(() {
    repository = FakeProblemReportsRepository();
    picked = null;
    AppLogger.clearRecent();
  });

  /// Opens the sheet on a small phone, from the player when [error] is given.
  Future<void> open(WidgetTester tester, {String? title, String? error}) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        retry: noProviderRetry,
        overrides: [
          problemReportsRepositoryProvider.overrideWithValue(repository),
          pickPictureProvider.overrideWithValue(() async => picked),
          installedVersionProvider.overrideWith(
            (ref) async => PackageInfo(
              appName: 'Cinemuse',
              packageName: 'cinemuse',
              version: '2.3.0',
              buildNumber: '1',
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          locale: const Locale('it'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => ProblemReportSheet.show(
                  context,
                  title: title,
                  error: error,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> send(WidgetTester tester) async {
    await tester.ensureVisible(find.text(it.reportSend));
    await tester.tap(find.text(it.reportSend));
    // The device's name is read from the real system; on Linux from a file,
    // which takes a few turns.
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('from the player: the title and error show, and it can be sent '
      'with no words', (tester) async {
    AppLogger.warn('Tag', 'failed https://addon.example/realdebrid=KEY1/x');
    await open(tester, title: 'Dark, stagione 1, episodio 3', error: 'Boom');

    expect(find.text('Dark, stagione 1, episodio 3'), findsOneWidget);
    expect(find.text('Boom'), findsOneWidget);
    expect(find.text(it.reportMessageOptionalHint), findsOneWidget);
    expect(find.text(it.reportWhatIsSent), findsOneWidget);
    await send(tester);

    final report = repository.sent.single;
    expect(report.title, 'Dark, stagione 1, episodio 3');
    expect(report.error, 'Boom');
    expect(report.message, isEmpty);
    expect(report.appVersion, '2.3.0');
    expect(report.device, isNotEmpty);
    expect(report.log, contains('failed https://addon.example/…'));
    expect(report.log, isNot(contains('KEY1')));
    expect(report.screenshotPath, isNull);
    expect(find.byType(ProblemReportSheet), findsNothing);
    expect(find.text(it.reportSent), findsOneWidget);
  });

  testWidgets('from Settings: with no words it says so and sends nothing', (
    tester,
  ) async {
    await open(tester);
    expect(find.text(it.reportMessageHint), findsOneWidget);
    await tester.enterText(find.byType(TextField), '  \n ');
    await send(tester);

    expect(repository.sent, isEmpty);
    expect(find.text(it.reportMessageMissing), findsOneWidget);

    await tester.enterText(find.byType(TextField), ' Niente poster ');
    await send(tester);
    expect(repository.sent.single.message, 'Niente poster');
    expect(repository.sent.single.error, isNull);
  });

  testWidgets('a screenshot is added, removed, and sent with the report', (
    tester,
  ) async {
    picked = File('assets/logo.png').readAsBytesSync();
    await open(tester, error: 'Boom');

    await tester.tap(find.text(it.reportAddScreenshot));
    await tester.pump();
    expect(find.text(it.reportScreenshotAdded), findsOneWidget);
    await tester.tap(find.byTooltip(it.reportRemoveScreenshot));
    await tester.pump();
    expect(find.text(it.reportScreenshotAdded), findsNothing);

    await tester.tap(find.text(it.reportAddScreenshot));
    await tester.pump();
    await send(tester);
    expect(repository.uploaded.single.bytes, picked);
    expect(repository.sent.single.screenshotPath, 'user-a/picture-1.png');
  });

  testWidgets('a file the server would refuse is not added', (tester) async {
    picked = Uint8List.fromList('GIF89a'.codeUnits);
    await open(tester, error: 'Boom');

    await tester.tap(find.text(it.reportAddScreenshot));
    await tester.pump();
    expect(find.text(it.reportScreenshotRefused), findsOneWidget);
    expect(find.text(it.reportScreenshotAdded), findsNothing);
  });

  testWidgets('offline: it stays open with the words, and can be sent again', (
    tester,
  ) async {
    repository.isOffline = true;
    await open(tester);
    await tester.enterText(find.byType(TextField), 'Niente poster');
    await send(tester);

    expect(find.text(it.reportNotSent), findsOneWidget);
    expect(find.text('Niente poster'), findsOneWidget);

    repository.isOffline = false;
    await send(tester);
    expect(repository.sent.single.message, 'Niente poster');
    expect(find.text(it.reportSent), findsOneWidget);
  });
}
