import 'package:cinemuse_app/core/error/supabase_failure.dart';
import 'package:cinemuse_app/core/services/system/supabase_service.dart';
import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:cinemuse_app/features/notifications/domain/push_registration.dart';
import 'package:cinemuse_app/features/notifications/domain/push_topic.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final pushDevicesRepositoryProvider = Provider(
  (ref) => PushDevicesRepository(ref.watch(supabaseClientProvider)),
);

/// The devices the server sends notifications to (`push_devices`).
class PushDevicesRepository {
  final SupabaseClient _client;

  PushDevicesRepository(this._client);

  /// Adds or updates this device for the signed-in user. The other columns
  /// (the user, what was already sent) are the server's: writing them is
  /// refused.
  Future<void> save(PushRegistration registration) async {
    await _client
        .from('push_devices')
        .upsert(rowOf(registration))
        .withAppFailure();
  }

  static Map<String, dynamic> rowOf(PushRegistration registration) => {
    'token': registration.token,
    'platform': PlatformInfo.isWeb ? 'web' : 'android',
    'language': registration.language,
    'agenda_on': registration.topics.contains(PushTopic.newReleases),
    'updates_on': registration.topics.contains(PushTopic.appUpdates),
  };

  Future<void> delete(String token) async {
    await _client
        .from('push_devices')
        .delete()
        .eq('token', token)
        .withAppFailure();
  }
}
