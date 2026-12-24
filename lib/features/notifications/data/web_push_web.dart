import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

/// The browser's own question, without Firebase: iPhones allow it only right
/// inside the tap, and Firebase takes a while to load.
Future<bool> askWebPushPermission() async =>
    (await web.Notification.requestPermission().toDart).toDart == 'granted';

bool hasWebPushPermission() => web.Notification.permission == 'granted';

extension type _TapMessage(JSObject _) implements JSObject {
  external String? get cinemusePath;
}

/// A tap on a notification while the app is open: `firebase-messaging-sw.js`
/// brings the app to the front and sends it the page to show. With the app
/// closed, it opens the page's address instead.
void listenWebPushTaps(void Function(String path) onPath) {
  final navigator = web.window.navigator;
  // Some private windows have none, and no notifications either.
  if (!navigator.has('serviceWorker')) return;
  navigator.serviceWorker.addEventListener(
    'message',
    ((web.MessageEvent event) {
      final data = event.data;
      if (data == null || !data.isA<JSObject>()) return;
      final path = _TapMessage(data as JSObject).cinemusePath;
      if (path != null) onPath(path);
    }).toJS,
  );
}
