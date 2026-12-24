import 'package:cinemuse_app/core/utils/app_logger.dart';
import 'package:cinemuse_app/features/notifications/data/push_devices_repository.dart';
import 'package:cinemuse_app/features/notifications/data/push_messaging.dart';
import 'package:cinemuse_app/features/notifications/data/push_registration_storage.dart';
import 'package:cinemuse_app/features/notifications/domain/push_registration.dart';
import 'package:cinemuse_app/features/notifications/domain/push_topic.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final pushDeviceServiceProvider = Provider(
  (ref) => PushDeviceService(
    messaging: ref.watch(pushMessagingProvider),
    devices: ref.watch(pushDevicesRepositoryProvider),
    storage: ref.watch(pushRegistrationStorageProvider),
  ),
);

/// Puts this device on the server's list of devices to notify, and takes it
/// off.
class PushDeviceService {
  static const _tag = 'PushDeviceService';

  /// Signing out never waits longer than this for Firebase or the server.
  static const _signOutTimeout = Duration(seconds: 10);

  final PushMessaging _messaging;
  final PushDevicesRepository _devices;
  final PushRegistrationStorage _storage;

  PushDeviceService({
    required PushMessaging messaging,
    required PushDevicesRepository devices,
    required PushRegistrationStorage storage,
  }) : _messaging = messaging,
       _devices = devices,
       _storage = storage;

  /// Adds the device, or updates it: its address, language and topics.
  Future<void> register({
    required String userId,
    required String language,
    required Set<PushTopic> topics,
  }) async {
    var saved = await _storage.read();
    if (saved != null && saved.userId != userId) {
      await forget();
      saved = null;
    }
    final registration = PushRegistration(
      userId: userId,
      token: await _messaging.getToken(),
      language: language,
      topics: topics,
    );
    if (saved != null && saved.token != registration.token) {
      await _devices.delete(saved.token);
    }
    await _devices.save(registration);
    await _storage.write(registration);
  }

  /// Every topic is off: the server no longer needs the device.
  Future<void> unregister() async {
    final saved = await _storage.read();
    if (saved == null) return;
    await _devices.delete(saved.token);
    await _storage.clear();
  }

  /// Gives up the device's address too. The server ties an address to one
  /// account, so another account here needs a new one.
  Future<void> forget() async {
    final saved = await _storage.read();
    if (saved == null) return;
    await Future.wait([_messaging.deleteToken(), _deleteOldRow(saved.token)]);
    await _storage.clear();
  }

  Future<void> _deleteOldRow(String token) async {
    try {
      await _devices.delete(token);
    } catch (e, st) {
      // Safe to continue: once the address is gone, the server deletes the
      // row itself at its next message.
      AppLogger.warn(_tag, 'Device not deleted', error: e, stackTrace: st);
    }
  }

  /// [forget] for signing out, which it never stops. If it fails (offline),
  /// the registration stays stored and the next account's start tries again.
  Future<void> forgetBeforeSignOut() async {
    try {
      await forget().timeout(_signOutTimeout);
    } catch (e, st) {
      AppLogger.warn(_tag, 'Device not forgotten', error: e, stackTrace: st);
    }
  }
}
