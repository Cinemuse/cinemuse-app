import 'dart:ui';

import 'package:cinemuse_app/core/application/locale_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(binding.platformDispatcher.clearLocalesTestValue);

  for (final (device, language) in [
    ([const Locale('it', 'IT'), const Locale('en')], 'it'),
    ([const Locale('en', 'GB'), const Locale('it')], 'en'),
    // A language the app doesn't speak: the next one the user reads.
    ([const Locale('de'), const Locale('it')], 'it'),
    ([const Locale('de')], 'en'),
  ]) {
    test('a device in $device starts in $language', () {
      binding.platformDispatcher.localesTestValue = device;

      expect(LocaleNotifier.deviceLanguage(), language);
    });
  }
}
