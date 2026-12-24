import 'dart:async';

import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/features/notifications/application/push_settings_notifier.dart';
import 'package:cinemuse_app/features/notifications/data/push_devices_repository.dart';
import 'package:cinemuse_app/features/notifications/data/push_messaging.dart';
import 'package:cinemuse_app/features/notifications/domain/push_message.dart';
import 'package:cinemuse_app/features/notifications/domain/push_registration.dart';

/// Every switch off, for tests about something else.
class NoPushSettings extends PushSettingsNotifier {
  @override
  PushSettings build() => const PushSettings();
}

/// Firebase as the phone sees it: one address, replaced once deleted.
class FakePushMessaging implements PushMessaging {
  bool isAllowed = true;
  bool isOffline = false;

  /// Holds back the address, like the slow first time in a browser.
  Completer<void>? tokenGate;
  int asked = 0;
  int deleted = 0;

  // Nothing else holds them: they end with the test.
  // ignore: close_sinks
  final opened = StreamController<String>.broadcast(sync: true);
  // ignore: close_sinks
  final messages = StreamController<PushMessage>.broadcast(sync: true);

  String get token => 'token-$deleted';

  @override
  Stream<String> get openedPaths => opened.stream;

  @override
  Stream<PushMessage> get arrived => messages.stream;

  @override
  Future<bool> askPermission() async {
    asked++;
    return isAllowed;
  }

  @override
  Future<bool> hasPermission() async => isAllowed;

  @override
  Future<String> getToken() async {
    await tokenGate?.future;
    if (isOffline) throw const NetworkFailure('offline');
    return token;
  }

  @override
  Future<void> deleteToken() async {
    if (isOffline) throw const NetworkFailure('offline');
    deleted++;
  }
}

/// The server's list: an address belongs to the account that added it.
class FakePushDevices implements PushDevicesRepository {
  final rows = <String, PushRegistration>{};
  bool isOffline = false;
  int saves = 0;

  @override
  Future<void> save(PushRegistration registration) async {
    if (isOffline) throw const NetworkFailure('offline');
    final owner = rows[registration.token]?.userId;
    if (owner != null && owner != registration.userId) {
      throw const AuthFailure('row-level security');
    }
    saves++;
    rows[registration.token] = registration;
  }

  @override
  Future<void> delete(String token) async {
    if (isOffline) throw const NetworkFailure('offline');
    rows.remove(token);
  }
}
