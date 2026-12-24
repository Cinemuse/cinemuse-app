import 'dart:convert';

import 'package:cinemuse_app/features/notifications/domain/push_registration.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final pushRegistrationStorageProvider = Provider(
  (ref) => PushRegistrationStorage(),
);

/// Keeps this device's [PushRegistration]; nothing stored means every
/// notification is off.
class PushRegistrationStorage {
  static const _key = 'push_registration';

  Future<PushRegistration?> read() async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(_key);
    if (text == null) return null;
    return PushRegistration.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  Future<void> write(PushRegistration registration) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(registration.toJson()));
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
