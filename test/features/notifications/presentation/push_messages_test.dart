import 'dart:async';

import 'package:cinemuse_app/core/application/provider_retry.dart';
import 'package:cinemuse_app/features/media/presentation/media_details_screen.dart';
import 'package:cinemuse_app/features/navigation/application/nav_providers.dart';
import 'package:cinemuse_app/features/navigation/presentation/app_shell.dart';
import 'package:cinemuse_app/features/notifications/application/push_settings_notifier.dart';
import 'package:cinemuse_app/features/notifications/data/push_messaging.dart';
import 'package:cinemuse_app/features/notifications/domain/push_message.dart';
import 'package:cinemuse_app/features/settings/presentation/settings_screen.dart';
import 'package:cinemuse_app/features/settings/presentation/widgets/info_update_settings.dart';
import 'package:cinemuse_app/features/streaming/anime/anime_mapping_sync_service.dart';
import 'package:cinemuse_app/features/updates/application/update_service.dart';
import 'package:cinemuse_app/features/updates/domain/update_state.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fake_push.dart';

class _NoUpdateCheck extends UpdateNotifier {
  @override
  UpdateState build() => UpdateState(status: UpdateStatus.upToDate);

  @override
  Future<void> checkForUpdates() async {}
}

class _NoAnimeSync implements AnimeMappingSyncService {
  @override
  Future<void> checkAndSync() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late FakePushMessaging messaging;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    messaging = FakePushMessaging();
  });

  Future<void> pumpShell(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        retry: noProviderRetry,
        overrides: [
          updateProvider.overrideWith(_NoUpdateCheck.new),
          animeMappingSyncServiceProvider.overrideWithValue(_NoAnimeSync()),
          pushMessagingProvider.overrideWithValue(messaging),
          pushSettingsProvider.overrideWith(NoPushSettings.new),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AppShell(
            tabsForTesting: [
              Text('Home tab'),
              Text('Explore tab'),
              Text('Live TV tab'),
              Text('Library tab'),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a tap on the update notification opens Info & Updates, and '
      'Back goes to the list of categories', (tester) async {
    await pumpShell(tester);

    messaging.opened.add('/settings/updates');
    await tester.pumpAndSettle();
    expect(find.byType(InfoUpdateSettings), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(InfoUpdateSettings), findsNothing);
    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  testWidgets('a tap that names several titles opens the Library, closing '
      'what is open', (tester) async {
    await pumpShell(tester);
    final shell = tester.element(find.byType(AppShell));
    unawaited(
      Navigator.of(
        shell,
        rootNavigator: true,
      ).push(MaterialPageRoute<void>(builder: (_) => const Text('A player'))),
    );
    await tester.pumpAndSettle();
    expect(find.text('A player'), findsOneWidget);

    messaging.opened.add('/library');
    await tester.pumpAndSettle();

    expect(find.text('A player'), findsNothing);
    expect(find.text('Library tab'), findsOneWidget);
  });

  testWidgets('a tap that names one title opens its page', (tester) async {
    await pumpShell(tester);
    final shell = tester.element(find.byType(AppShell));
    final navigator = ProviderScope.containerOf(
      shell,
    ).read(shellNavigatorKeyProvider).currentState!;

    messaging.opened.add('/tv/1396');

    // Looked at before it is drawn, then closed: the page needs the server.
    late Route<dynamic> top;
    navigator.popUntil((route) {
      top = route;
      return true;
    });
    final page = (top as MaterialPageRoute<dynamic>).builder(shell);
    navigator.removeRoute(top);
    expect(
      page,
      isA<MediaDetailsScreen>()
          .having((p) => p.mediaId, 'mediaId', '1396')
          .having((p) => p.mediaType, 'mediaType', 'tv'),
    );
  });

  testWidgets('one that arrives with the app open shows as a message, and '
      'Open opens its page', (tester) async {
    await pumpShell(tester);

    messaging.messages.add(
      const PushMessage(
        title: 'Out today',
        body: 'Some Show S1 E2 and 1 more',
        path: '/library',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Out today: Some Show S1 E2 and 1 more'), findsOneWidget);
    expect(find.text('Library tab'), findsNothing);

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Library tab'), findsOneWidget);
  });
}
