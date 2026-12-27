import 'dart:async';

import 'package:cinemuse_app/core/application/provider_retry.dart';
import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:cinemuse_app/features/notifications/application/push_settings_notifier.dart';
import 'package:cinemuse_app/features/notifications/domain/push_topic.dart';
import 'package:cinemuse_app/features/settings/application/settings_service.dart';
import 'package:cinemuse_app/features/settings/domain/user_settings.dart';
import 'package:cinemuse_app/features/settings/presentation/widgets/customization_settings.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/l10n/app_localizations_en.dart';
import 'package:cinemuse_app/l10n/app_localizations_it.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSettings extends SettingsNotifier {
  @override
  UserSettings build() => const UserSettings();
}

/// The switches with a change that ends when the test says so.
class _FakePush extends PushSettingsNotifier {
  final calls = <(PushTopic, bool)>[];
  var result = Completer<bool>();

  @override
  PushSettings build() => const PushSettings();

  @override
  Future<bool> setTopic(PushTopic topic, {required bool isOn}) async {
    calls.add((topic, isOn));
    state = PushSettings(changing: {topic});
    var isAllowed = false;
    try {
      return isAllowed = await result.future;
    } finally {
      state = PushSettings(topics: {if (isAllowed) topic});
    }
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() {
    PlatformInfo.setWebForTesting(null);
    PlatformInfo.setTvForTesting(null);
    PlatformInfo.setInstalledWebAppForTesting(null);
  });

  Future<_FakePush> pump(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = const Size(412, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final push = _FakePush();
    await tester.pumpWidget(
      ProviderScope(
        retry: noProviderRetry,
        overrides: [
          settingsProvider.overrideWith(_FakeSettings.new),
          pushSettingsProvider.overrideWith(() => push),
        ],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(child: CustomizationSettings()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return push;
  }

  for (final (locale, l10n) in [
    (const Locale('en'), AppLocalizationsEn()),
    (const Locale('it'), AppLocalizationsIt()),
  ]) {
    testWidgets('turning on shows it is working, then is on '
        '(${locale.languageCode})', (tester) async {
      final push = await pump(tester, locale: locale);

      await tester.tap(find.text(l10n.settingsNotifyReleases));
      await tester.pump();
      expect(find.text(l10n.settingsNotifyTurningOn), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Taps while it works do nothing.
      await tester.tap(find.text(l10n.settingsNotifyReleases));
      expect(push.calls, [(PushTopic.newReleases, true)]);

      push.result.complete(true);
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text(l10n.settingsNotifyReleasesDesc), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('blocked in the system says where to allow them '
        '(${locale.languageCode})', (tester) async {
      final push = await pump(tester, locale: locale);
      push.result.complete(false);

      await tester.tap(find.text(l10n.settingsNotifyUpdates));
      await tester.pumpAndSettle();

      expect(find.text(l10n.settingsNotifyBlocked), findsOneWidget);
    });
  }

  testWidgets('a failed change says why', (tester) async {
    final l10n = AppLocalizationsEn();
    final push = await pump(tester);

    await tester.tap(find.text(l10n.settingsNotifyUpdates));
    push.result.completeError(const NetworkFailure('offline'));
    await tester.pumpAndSettle();

    expect(
      find.text(l10n.settingsErrorSaving(l10n.failureNetwork)),
      findsOneWidget,
    );
  });

  group('the section shows only', () {
    Future<void> check(WidgetTester tester, {required bool isShown}) async {
      await pump(tester);
      expect(
        find.text('New releases'),
        isShown ? findsOneWidget : findsNothing,
      );
    }

    testWidgets(
      'on an Android phone',
      (tester) => check(tester, isShown: true),
    );

    testWidgets('not on a TV', (tester) async {
      PlatformInfo.setTvForTesting(true);
      await check(tester, isShown: false);
    });

    testWidgets(
      'not on a computer',
      (tester) => check(tester, isShown: false),
      variant: const TargetPlatformVariant({
        TargetPlatform.windows,
        TargetPlatform.linux,
      }),
    );

    for (final isInstalled in [true, false]) {
      testWidgets(
        isInstalled ? 'on the installed web app' : 'not in a browser tab',
        (tester) async {
          PlatformInfo.setWebForTesting(true);
          PlatformInfo.setInstalledWebAppForTesting(isInstalled);
          await check(tester, isShown: isInstalled);
        },
      );
    }
  });
}
