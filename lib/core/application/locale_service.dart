import 'dart:async';

import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Kept alive: the app language holds for the whole session.
final localeProvider = NotifierProvider<LocaleNotifier, Locale>(
  LocaleNotifier.new,
);

/// The language the device is set to, among those the app speaks.
final deviceLanguageProvider = Provider<String>(
  (ref) => LocaleNotifier.deviceLanguage(),
);

class LocaleNotifier extends Notifier<Locale> {
  static const _keyLanguage = 'app_language';

  /// The language last used on this device: the account's settings arrive
  /// only after the first page is already on screen.
  final String startsWith;

  LocaleNotifier({this.startsWith = 'en'});

  @override
  Locale build() => Locale(startsWith);

  void setLocale(String languageCode) {
    state = Locale(languageCode);
    unawaited(_save(languageCode));
  }

  /// The first of the device's languages the app speaks, else English.
  static String deviceLanguage() {
    final spoken = {
      for (final locale in AppLocalizations.supportedLocales)
        locale.languageCode,
    };
    return WidgetsBinding.instance.platformDispatcher.locales
            .map((locale) => locale.languageCode)
            .where(spoken.contains)
            .firstOrNull ??
        'en';
  }

  static Future<void> _save(String languageCode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLanguage, languageCode);
  }

  /// Read once at start, before the first page shows.
  static Future<String?> readSavedLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyLanguage);
  }
}
