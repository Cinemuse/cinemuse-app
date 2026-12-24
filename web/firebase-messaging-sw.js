// Shows the web app's notifications, also with the app closed. Firebase looks
// for this file by this name.

// The tap. Added before Firebase's own handler, which would only bring an
// open app to the front without showing the notification's page.
self.addEventListener('notificationclick', (event) => {
  const message = event.notification.data && event.notification.data.FCM_MSG;
  const path = message && message.data && message.data.path;
  if (!path) return;
  event.stopImmediatePropagation();
  event.notification.close();
  event.waitUntil(openApp(path));
});

async function openApp(path) {
  const pages = await self.clients.matchAll({
    type: 'window',
    includeUncontrolled: true,
  });
  // The sign-up and download pages share the address but are not the app.
  const app = pages.find(
    (page) => !/^\/(signup|download)(\/|$)/.test(new URL(page.url).pathname),
  );
  if (!app) return self.clients.openWindow(path);
  await app.focus();
  app.postMessage({ cinemusePath: path });
}

// The same version as the app's Firebase package loads
// (`supportedFirebaseJsSdkVersion` in firebase_core_web).
importScripts('https://www.gstatic.com/firebasejs/13.1.0/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/13.1.0/firebase-messaging-compat.js');

// Public values, the same as in `push_messaging.dart`.
firebase.initializeApp({
  apiKey: 'AIzaSyAZB4YAH-2vCtLsaNnVmc0tvoNTFPM2Cvw',
  authDomain: 'cinemuse-2d2e7.firebaseapp.com',
  projectId: 'cinemuse-2d2e7',
  storageBucket: 'cinemuse-2d2e7.firebasestorage.app',
  messagingSenderId: '246326558694',
  appId: '1:246326558694:web:4b30d5f2044250abd16027',
});
firebase.messaging();
