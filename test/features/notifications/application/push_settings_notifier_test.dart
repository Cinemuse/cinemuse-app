import 'dart:async';

import 'package:cinemuse_app/core/application/provider_retry.dart';
import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:cinemuse_app/features/auth/application/auth_service.dart';
import 'package:cinemuse_app/features/notifications/application/push_device_service.dart';
import 'package:cinemuse_app/features/notifications/application/push_settings_notifier.dart';
import 'package:cinemuse_app/features/notifications/data/push_devices_repository.dart';
import 'package:cinemuse_app/features/notifications/data/push_messaging.dart';
import 'package:cinemuse_app/features/notifications/data/push_registration_storage.dart';
import 'package:cinemuse_app/features/notifications/domain/push_topic.dart';
import 'package:cinemuse_app/features/settings/application/settings_service.dart';
import 'package:cinemuse_app/features/settings/domain/user_settings.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../fake_push.dart';

class _Auth extends AuthService {
  _Auth(this._userId);
  final String? _userId;

  @override
  AsyncValue<User?> build() => AsyncValue.data(_user(_userId));

  void switchTo(String? userId) => state = AsyncValue.data(_user(userId));

  static User? _user(String? id) => id == null
      ? null
      : User(
          id: id,
          appMetadata: const {},
          userMetadata: const {},
          aud: '',
          createdAt: '',
        );
}

class _Settings extends SettingsNotifier {
  @override
  UserSettings build() => const UserSettings(appLanguage: 'en');

  @override
  Future<bool> whenLoaded() async => true;

  void load(String language) => state = UserSettings(appLanguage: language);
}

void main() {
  late FakePushMessaging messaging;
  late FakePushDevices devices;

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    SharedPreferences.setMockInitialValues({});
    messaging = FakePushMessaging();
    devices = FakePushDevices();
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    PlatformInfo.setTvForTesting(null);
  });

  /// The app opened by [userId], with the shell listening to the switches.
  Future<ProviderContainer> open(String? userId) async {
    final container = ProviderContainer(
      retry: noProviderRetry,
      overrides: [
        authProvider.overrideWith(() => _Auth(userId)),
        settingsProvider.overrideWith(_Settings.new),
        pushMessagingProvider.overrideWithValue(messaging),
        pushDevicesRepositoryProvider.overrideWithValue(devices),
      ],
    );
    addTearDown(container.dispose);
    container.listen(pushSettingsProvider, (_, _) {});
    await pumpEventQueue();
    return container;
  }

  Set<PushTopic> topics(ProviderContainer c) =>
      c.read(pushSettingsProvider).topics;
  Future<bool> set(ProviderContainer c, PushTopic topic, bool isOn) =>
      c.read(pushSettingsProvider.notifier).setTopic(topic, isOn: isOn);

  test('off at first, and Firebase is not asked for anything', () async {
    messaging.tokenGate = Completer(); // would hang
    final app = await open('user-a');

    expect(topics(app), isEmpty);
    expect(messaging.asked, 0);
    expect(devices.rows, isEmpty);
  });

  test('turning on asks permission and adds the device; the other switch '
      'updates the same row', () async {
    final app = await open('user-a');

    expect(await set(app, PushTopic.newReleases, true), isTrue);
    expect(messaging.asked, 1);
    expect(topics(app), {PushTopic.newReleases});
    expect(devices.rows['token-0']!.topics, {PushTopic.newReleases});

    await set(app, PushTopic.appUpdates, true);
    expect(devices.rows.keys, ['token-0']);
    expect(devices.rows['token-0']!.topics, PushTopic.values.toSet());
  });

  test('all at once: one question, one save', () async {
    final app = await open('user-a');

    expect(await app.read(pushSettingsProvider.notifier).turnOnAll(), isTrue);

    expect(messaging.asked, 1);
    expect(devices.saves, 1);
    expect(topics(app), PushTopic.values.toSet());
  });

  test('the page is offered until seen, never where they are on', () async {
    Future<bool> isDue(ProviderContainer app) =>
        app.read(pushSettingsProvider.notifier).isPageDue();

    final app = await open('user-a');
    expect(await isDue(app), isTrue);
    expect(await isDue(await open(null)), isFalse);

    await set(app, PushTopic.newReleases, true);
    expect(await isDue(await open('user-a')), isFalse);
    // Turned off in Settings since: that was an answer.
    await set(app, PushTopic.newReleases, false);
    expect(await isDue(await open('user-a')), isFalse);

    SharedPreferences.setMockInitialValues({});
    final other = await open('user-a');
    await other.read(pushSettingsProvider.notifier).markPageSeen();
    expect(await isDue(await open('user-b')), isFalse);
  });

  test('blocked in the system: stays off and nothing is saved', () async {
    messaging.isAllowed = false;
    final app = await open('user-a');

    expect(await set(app, PushTopic.newReleases, true), isFalse);
    expect(topics(app), isEmpty);
    expect(app.read(pushSettingsProvider).changing, isEmpty);
    expect(devices.rows, isEmpty);
  });

  test('says which switch is changing while Firebase takes its time', () async {
    messaging.tokenGate = Completer();
    final app = await open('user-a');

    final change = set(app, PushTopic.appUpdates, true);
    await pumpEventQueue();
    expect(app.read(pushSettingsProvider).changing, {PushTopic.appUpdates});
    expect(topics(app), isEmpty);

    messaging.tokenGate!.complete();
    await change;
    expect(app.read(pushSettingsProvider).changing, isEmpty);
    expect(topics(app), {PushTopic.appUpdates});
  });

  test('a failed save throws and leaves the switch as it was', () async {
    final app = await open('user-a');
    await set(app, PushTopic.newReleases, true);
    devices.isOffline = true;

    await expectLater(
      set(app, PushTopic.appUpdates, true),
      throwsA(isA<NetworkFailure>()),
    );
    expect(topics(app), {PushTopic.newReleases});
    expect(app.read(pushSettingsProvider).changing, isEmpty);

    // And the next try works.
    devices.isOffline = false;
    await set(app, PushTopic.appUpdates, true);
    expect(topics(app), PushTopic.values.toSet());
  });

  test('turning the last switch off takes the device off the server', () async {
    final app = await open('user-a');
    await set(app, PushTopic.newReleases, true);

    await set(app, PushTopic.newReleases, false);

    expect(topics(app), isEmpty);
    expect(devices.rows, isEmpty);
    expect(messaging.asked, 1); // not asked to turn off
  });

  test('the next start keeps the switches and replaces a renewed '
      'address', () async {
    await set(await open('user-a'), PushTopic.newReleases, true);
    messaging.deleted = 5; // Firebase gave the device a new address

    final app = await open('user-a');

    expect(topics(app), {PushTopic.newReleases});
    expect(devices.rows.keys, ['token-5']);
  });

  test('blocked in the system since: off at the next start', () async {
    await set(await open('user-a'), PushTopic.newReleases, true);
    messaging.isAllowed = false;

    final app = await open('user-a');

    expect(topics(app), isEmpty);
    expect(devices.rows, isEmpty);
  });

  test('offline at the start the switches still show what is on', () async {
    await set(await open('user-a'), PushTopic.newReleases, true);
    messaging.isOffline = true;

    expect(topics(await open('user-a')), {PushTopic.newReleases});
  });

  test('the server gets the language once the settings load', () async {
    final app = await open('user-a');
    await set(app, PushTopic.newReleases, true);
    expect(devices.rows['token-0']!.language, 'en');

    final settings = app.read(settingsProvider.notifier) as _Settings;
    settings.load('it');
    await pumpEventQueue();
    expect(devices.rows['token-0']!.language, 'it');

    // Another start, before the settings load: not back to the default.
    await open('user-a');
    expect(devices.rows['token-0']!.language, 'it');
  });

  test('after signing out another account can use the device', () async {
    final app = await open('user-a');
    await set(app, PushTopic.newReleases, true);

    await app.read(pushDeviceServiceProvider).forgetBeforeSignOut();
    (app.read(authProvider.notifier) as _Auth).switchTo('user-b');
    await pumpEventQueue();

    expect(devices.rows, isEmpty);
    expect(topics(app), isEmpty);
    await set(app, PushTopic.appUpdates, true);
    expect(devices.rows.values.single.userId, 'user-b');
  });

  test('signed out offline: signing out goes on, and the next account '
      'still gets an address of its own', () async {
    final app = await open('user-a');
    await set(app, PushTopic.newReleases, true);
    devices.isOffline = messaging.isOffline = true;

    await app.read(pushDeviceServiceProvider).forgetBeforeSignOut();
    expect(await app.read(pushRegistrationStorageProvider).read(), isNotNull);

    devices.isOffline = messaging.isOffline = false;
    final next = await open('user-b');
    expect(topics(next), isEmpty);
    await set(next, PushTopic.appUpdates, true);
    expect(devices.rows['token-1']!.userId, 'user-b');
  });

  test('a TV never registers', () async {
    await set(await open('user-a'), PushTopic.newReleases, true);
    final saves = devices.saves;
    PlatformInfo.setTvForTesting(true);

    expect(topics(await open('user-a')), isEmpty);
    expect(devices.saves, saves);
  });
}
