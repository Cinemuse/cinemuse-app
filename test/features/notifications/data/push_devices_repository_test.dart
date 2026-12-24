import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:cinemuse_app/features/notifications/data/push_devices_repository.dart';
import 'package:cinemuse_app/features/notifications/domain/push_registration.dart';
import 'package:cinemuse_app/features/notifications/domain/push_topic.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => PlatformInfo.setWebForTesting(null));

  for (final (isWeb, platform) in [(false, 'android'), (true, 'web')]) {
    test('the row has only the columns the app may write ($platform)', () {
      PlatformInfo.setWebForTesting(isWeb);

      final row = PushDevicesRepository.rowOf(
        const PushRegistration(
          userId: 'user-a',
          token: 'token',
          language: 'it',
          topics: {PushTopic.appUpdates},
        ),
      );

      // Any other column makes the database refuse the whole row.
      expect(row, {
        'token': 'token',
        'platform': platform,
        'language': 'it',
        'agenda_on': false,
        'updates_on': true,
      });
    });
  }
}
