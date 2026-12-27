import 'dart:async';

import 'package:cinemuse_app/core/utils/app_logger.dart';
import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:cinemuse_app/features/auth/application/auth_service.dart';
import 'package:cinemuse_app/features/notifications/application/push_device_service.dart';
import 'package:cinemuse_app/features/notifications/data/push_messaging.dart';
import 'package:cinemuse_app/features/notifications/data/push_page_storage.dart';
import 'package:cinemuse_app/features/notifications/data/push_registration_storage.dart';
import 'package:cinemuse_app/features/notifications/domain/push_message.dart';
import 'package:cinemuse_app/features/notifications/domain/push_topic.dart';
import 'package:cinemuse_app/features/settings/application/settings_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The app page of each notification the user taps.
final pushOpenedPathsProvider = Provider<Stream<String>>(
  (ref) => ref.watch(pushMessagingProvider).openedPaths,
);

/// The notifications that arrive while the app is open.
final pushArrivedProvider = Provider<Stream<PushMessage>>(
  (ref) => ref.watch(pushMessagingProvider).arrived,
);

/// This device's notification switches.
class PushSettings {
  /// The topics that are on.
  final Set<PushTopic> topics;

  /// The switches being turned on or off, which can take a while.
  final Set<PushTopic> changing;

  const PushSettings({this.topics = const {}, this.changing = const {}});
}

// Kept alive: the shell listens to it for the whole session, so the device's
// address and language stay right on the server.
final pushSettingsProvider =
    NotifierProvider<PushSettingsNotifier, PushSettings>(
      PushSettingsNotifier.new,
    );

class PushSettingsNotifier extends Notifier<PushSettings> {
  static const _tag = 'PushSettings';

  /// One change at a time, or two could reach the server in the wrong order.
  /// Never fails: each step handles its own error.
  Future<void> _queue = Future.value();

  @override
  PushSettings build() {
    final userId = ref.watch(authProvider.select((user) => user.value?.id));
    if (userId == null || !PlatformInfo.supportsPush) {
      return const PushSettings();
    }
    // Also fires when the account's settings finish loading: until then the
    // language is only the default.
    ref.listen(settingsProvider, (_, next) {
      _queue = _queue.then((_) => _saveLanguage(userId, next.appLanguage));
    });
    // After build: it sets `state`, which build can't do.
    _queue = Future.microtask(() => _restore(userId));
    return const PushSettings();
  }

  /// At the app's start: shows the stored switches and tells the server the
  /// device's address again, since Firebase renews it now and then.
  Future<void> _restore(String userId) async {
    try {
      final saved = await ref.read(pushRegistrationStorageProvider).read();
      if (saved == null || !ref.mounted) return;
      final service = ref.read(pushDeviceServiceProvider);
      final messaging = ref.read(pushMessagingProvider);
      if (saved.userId != userId) {
        await service.forget();
        return;
      }
      if (!_isCurrent(userId)) return;
      state = PushSettings(topics: saved.topics, changing: state.changing);
      // Blocked in the system's settings meanwhile: nothing would show.
      if (!await messaging.hasPermission()) {
        await service.unregister();
        if (_isCurrent(userId)) state = PushSettings(changing: state.changing);
        return;
      }
      if (!_isCurrent(userId)) return;
      await service.register(
        userId: userId,
        language: saved.language,
        topics: saved.topics,
      );
    } catch (e, st) {
      // Safe to continue: the next start tries again.
      AppLogger.warn(_tag, 'Device not refreshed', error: e, stackTrace: st);
    }
  }

  Future<void> _saveLanguage(String userId, String appLanguage) async {
    if (!_isCurrent(userId)) return;
    final language = _serverLanguage(appLanguage);
    try {
      final saved = await ref.read(pushRegistrationStorageProvider).read();
      if (saved == null ||
          saved.userId != userId ||
          saved.language == language ||
          !_isCurrent(userId)) {
        return;
      }
      await ref
          .read(pushDeviceServiceProvider)
          .register(userId: userId, language: language, topics: saved.topics);
    } catch (e, st) {
      // Safe to continue: the next time the settings load tries again.
      AppLogger.warn(_tag, 'Language not saved', error: e, stackTrace: st);
    }
  }

  /// Whether to offer notifications on a page of their own: once per device,
  /// and never where they are on or the intro is still to come. False too
  /// when the account's settings can't load; the next start tries again.
  Future<bool> isPageDue() async {
    if (!PlatformInfo.supportsPush) return false;
    try {
      if (await ref.read(pushPageStorageProvider).isSeen()) return false;
      if (!ref.mounted ||
          !await ref.read(settingsProvider.notifier).whenLoaded() ||
          !ref.mounted ||
          ref.read(settingsProvider).introPending) {
        return false;
      }
      final userId = ref.read(authProvider).value?.id;
      if (userId == null) return false;
      final saved = await ref.read(pushRegistrationStorageProvider).read();
      if (saved?.userId == userId) {
        // On already, so also not after they are turned off in Settings.
        if (ref.mounted) await markPageSeen();
        return false;
      }
      return _isCurrent(userId);
    } catch (e, st) {
      // Safe to continue: the next start tries again.
      AppLogger.warn(_tag, 'Page not offered', error: e, stackTrace: st);
      return false;
    }
  }

  Future<void> markPageSeen() async {
    try {
      await ref.read(pushPageStorageProvider).markSeen();
    } catch (e, st) {
      // Safe to continue: the page may only show once more.
      AppLogger.warn(_tag, 'Page not remembered', error: e, stackTrace: st);
    }
  }

  /// [setTopic] for every topic, with a single question.
  Future<bool> turnOnAll() => _set(PushTopic.values.toSet(), isOn: true);

  /// Turns [topic] on or off, asking for the system's permission when it is
  /// turned on. False when notifications are blocked in the system; throws
  /// an `AppFailure` when the change couldn't be saved.
  Future<bool> setTopic(PushTopic topic, {required bool isOn}) =>
      _set({topic}, isOn: isOn);

  Future<bool> _set(Set<PushTopic> changing, {required bool isOn}) async {
    final userId = ref.read(authProvider).value?.id;
    if (userId == null || state.changing.isNotEmpty) return true;

    // Before anything is awaited: a browser only shows its question right
    // inside the tap.
    final permission = isOn
        ? ref.read(pushMessagingProvider).askPermission()
        : Future.value(true);
    state = PushSettings(topics: state.topics, changing: changing);
    try {
      if (!await permission) return false;
      final change = _queue.then((_) => _change(userId, changing, isOn: isOn));
      // The caller gets the error; the next in line only waits.
      _queue = change.catchError((_) {});
      await change;
      return true;
    } finally {
      if (_isCurrent(userId)) state = PushSettings(topics: state.topics);
    }
  }

  Future<void> _change(
    String userId,
    Set<PushTopic> changing, {
    required bool isOn,
  }) async {
    if (!_isCurrent(userId)) return;
    final topics = isOn
        ? state.topics.union(changing)
        : state.topics.difference(changing);

    final service = ref.read(pushDeviceServiceProvider);
    if (topics.isEmpty) {
      await service.unregister();
    } else {
      await service.register(
        userId: userId,
        language: _serverLanguage(ref.read(settingsProvider).appLanguage),
        topics: topics,
      );
    }
    if (_isCurrent(userId)) {
      state = PushSettings(topics: topics, changing: changing);
    }
  }

  /// The user may sign out while Firebase takes its time.
  bool _isCurrent(String userId) =>
      ref.mounted && ref.read(authProvider).value?.id == userId;

  /// The server writes its messages in English and Italian.
  static String _serverLanguage(String appLanguage) =>
      appLanguage == 'it' ? 'it' : 'en';
}
