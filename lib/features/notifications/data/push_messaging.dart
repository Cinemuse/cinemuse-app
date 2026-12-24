import 'dart:async';

import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/core/utils/app_logger.dart';
import 'package:cinemuse_app/features/notifications/data/web_push.dart';
import 'package:cinemuse_app/features/notifications/domain/push_message.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Kept alive: Firebase starts once and its messages come in until the app
/// closes.
final pushMessagingProvider = Provider((ref) => PushMessaging());

/// This device's side of Firebase Cloud Messaging. Firebase starts at the
/// first call that needs it, so a device without notifications never talks
/// to it.
class PushMessaging {
  static const _tag = 'PushMessaging';

  // Public values: they only name the project. Sending needs the private key,
  // which only the server has. `web/firebase-messaging-sw.js` repeats them.
  static const _options = FirebaseOptions(
    apiKey: 'AIzaSyAZB4YAH-2vCtLsaNnVmc0tvoNTFPM2Cvw',
    authDomain: 'cinemuse-2d2e7.firebaseapp.com',
    projectId: 'cinemuse-2d2e7',
    storageBucket: 'cinemuse-2d2e7.firebasestorage.app',
    messagingSenderId: '246326558694',
    appId: kIsWeb
        ? '1:246326558694:web:4b30d5f2044250abd16027'
        : '1:246326558694:android:2cfb6f9090bdec73d16027',
  );
  static const _webPushKey =
      'BMbNmXxx2vcAW5hUqzsr42b5jOdyvC938qIPI2t1tOg5XyMjmv50qqo0vHeuiNMqWnifF2kuUgzhe0Uy5NLiKlo';

  /// The first time in a browser takes about 25 seconds.
  static const _tokenTimeout = Duration(seconds: 90);

  final _openedPaths = StreamController<String>.broadcast();
  final _arrived = StreamController<PushMessage>.broadcast();
  Future<void>? _starting;

  PushMessaging() {
    if (kIsWeb) listenWebPushTaps(_openedPaths.add);
  }

  /// The app page of each notification the user taps, the one that opened
  /// the app included.
  Stream<String> get openedPaths => _openedPaths.stream;

  /// The notifications that arrive while the app is open: the system shows
  /// only the others.
  Stream<PushMessage> get arrived => _arrived.stream;

  /// Asks the user, if the system still lets the app ask. False: blocked.
  Future<bool> askPermission() => _withFailure(() async {
    // On the web nothing may be awaited before the question.
    if (kIsWeb) return askWebPushPermission();
    await _start();
    return _isAllowed(await FirebaseMessaging.instance.requestPermission());
  });

  Future<bool> hasPermission() => _withFailure(() async {
    if (kIsWeb) return hasWebPushPermission();
    await _start();
    return _isAllowed(
      await FirebaseMessaging.instance.getNotificationSettings(),
    );
  });

  /// The device's address, the same at every call until Firebase renews it.
  Future<String> getToken() => _withFailure(() async {
    await _start();
    final token = await FirebaseMessaging.instance
        // The server sends to tokens; the newer `register()` gives another
        // kind of address.
        // ignore: deprecated_member_use
        .getToken(vapidKey: kIsWeb ? _webPushKey : null);
    if (token == null) throw const UnknownFailure('Firebase gave no token');
    return token;
  }, timeout: _tokenTimeout);

  /// The address stops working at once, for whoever still has it.
  Future<void> deleteToken() => _withFailure(() async {
    await _start();
    // ignore: deprecated_member_use
    await FirebaseMessaging.instance.deleteToken();
  }, timeout: _tokenTimeout);

  Future<void> _start() async {
    try {
      await (_starting ??= _startOnce());
    } catch (_) {
      _starting = null; // the next call tries again
      rethrow;
    }
  }

  Future<void> _startOnce() async {
    await Firebase.initializeApp(options: _options);
    // Listened to until the app closes, like Firebase itself.
    FirebaseMessaging.onMessage.listen((message) {
      final notification = message.notification;
      if (notification == null) return;
      _arrived.add(
        PushMessage(
          title: notification.title ?? '',
          body: notification.body ?? '',
          path: _pathOf(message) ?? '/',
        ),
      );
    });
    if (kIsWeb) return; // taps come from the service worker
    FirebaseMessaging.onMessageOpenedApp.listen(_addOpened);
    try {
      _addOpened(await FirebaseMessaging.instance.getInitialMessage());
    } catch (e, st) {
      // Safe to continue: the app opens on Home instead of the page.
      AppLogger.warn(_tag, 'Opening tap not read', error: e, stackTrace: st);
    }
  }

  void _addOpened(RemoteMessage? message) {
    final path = message == null ? null : _pathOf(message);
    if (path != null) _openedPaths.add(path);
  }

  static String? _pathOf(RemoteMessage message) {
    final path = message.data['path'];
    return path is String ? path : null;
  }

  static bool _isAllowed(NotificationSettings settings) =>
      settings.authorizationStatus == AuthorizationStatus.authorized;

  static Future<T> _withFailure<T>(
    Future<T> Function() action, {
    Duration? timeout,
  }) async {
    try {
      final result = action();
      return await (timeout == null ? result : result.timeout(timeout));
    } on AppFailure {
      rethrow;
    } catch (e, st) {
      Error.throwWithStackTrace(_toFailure(e, st), st);
    }
  }

  static AppFailure _toFailure(Object error, StackTrace st) {
    // Android's word for "Google's service can't be reached".
    final isOffline =
        error is TimeoutException || '$error'.contains('SERVICE_NOT_AVAILABLE');
    return isOffline
        ? NetworkFailure('$error', cause: error, stackTrace: st)
        : UnknownFailure('$error', cause: error, stackTrace: st);
  }
}
