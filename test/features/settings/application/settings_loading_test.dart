import 'dart:async';

import 'package:cinemuse_app/core/application/locale_service.dart';
import 'package:cinemuse_app/core/services/system/supabase_service.dart';
import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/features/profile/data/profile_repository.dart';
import 'package:cinemuse_app/features/profile/domain/profile.dart';
import 'package:cinemuse_app/features/settings/application/settings_service.dart';
import 'package:cinemuse_app/features/settings/data/user_secrets_repository.dart';
import 'package:cinemuse_app/features/settings/domain/user_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:cinemuse_app/core/application/provider_retry.dart';

class MockProfileRepository extends Mock implements ProfileRepository {}

class MockUserSecretsRepository extends Mock implements UserSecretsRepository {}

class MockSupabaseClient extends Mock implements SupabaseClient {}

class MockGoTrueClient extends Mock implements GoTrueClient {}

User _user(String id) =>
    User(id: id, appMetadata: {}, userMetadata: {}, aud: '', createdAt: '');

Session _session(String userId) =>
    Session(accessToken: 'token', tokenType: 'bearer', user: _user(userId));

Profile _profile(String id, Map<String, dynamic> preferences) => Profile(
  id: id,
  preferences: preferences,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

// DATA-02: settings must never be saved before the user's stored settings
// are loaded, or the defaults overwrite their keys and addons.
void main() {
  late MockProfileRepository profileRepo;
  late MockUserSecretsRepository secretsRepo;
  late StreamController<AuthState> authEvents;
  late ProviderContainer container;
  late MockSupabaseClient client;

  setUp(() {
    // The app language is also saved on the device.
    SharedPreferences.setMockInitialValues({});
    profileRepo = MockProfileRepository();
    authEvents = StreamController<AuthState>.broadcast();
    when(
      () => profileRepo.patchPreferences(any(), any()),
    ).thenAnswer((_) async {});
    when(
      () => profileRepo.updateUsername(any(), any()),
    ).thenAnswer((_) async {});
    secretsRepo = MockUserSecretsRepository();
    when(() => secretsRepo.getSecrets(any())).thenAnswer((_) async => {});
    when(() => secretsRepo.patchSecrets(any())).thenAnswer((_) async {});

    final auth = MockGoTrueClient();
    when(() => auth.currentSession).thenReturn(_session('user-a'));
    when(() => auth.onAuthStateChange).thenAnswer((_) => authEvents.stream);
    client = MockSupabaseClient();
    when(() => client.auth).thenReturn(auth);

    container = ProviderContainer(
      retry: noProviderRetry,
      overrides: [
        supabaseClientProvider.overrideWithValue(client),
        profileRepositoryProvider.overrideWithValue(profileRepo),
        userSecretsRepositoryProvider.overrideWithValue(secretsRepo),
        deviceLanguageProvider.overrideWithValue('en'),
      ],
    );
  });

  tearDown(() {
    container.dispose();
    authEvents.close();
  });

  test('the next start opens in the language the settings loaded', () async {
    when(
      () => profileRepo.getProfile('user-a'),
    ).thenAnswer((_) async => _profile('user-a', {'appLanguage': 'it'}));
    expect(await LocaleNotifier.readSavedLanguage(), isNull);
    expect(container.read(localeProvider).languageCode, 'en');

    await container.read(settingsProvider.notifier).initSettings();
    await pumpEventQueue();

    final saved = await LocaleNotifier.readSavedLanguage();
    expect(saved, 'it');
    final nextStart = ProviderContainer(
      retry: noProviderRetry,
      overrides: [
        localeProvider.overrideWith(() => LocaleNotifier(startsWith: saved!)),
      ],
    );
    addTearDown(nextStart.dispose);
    expect(nextStart.read(localeProvider).languageCode, 'it');
  });

  test('says whether the settings have loaded', () async {
    final slow = Completer<Profile?>();
    when(() => profileRepo.getProfile('user-a')).thenAnswer((_) => slow.future);
    bool? isLoaded;
    unawaited(
      container
          .read(settingsProvider.notifier)
          .whenLoaded()
          .then((value) => isLoaded = value),
    );
    await pumpEventQueue();
    expect(isLoaded, isNull);

    slow.complete(_profile('user-a', {'appLanguage': 'it'}));
    await pumpEventQueue();
    expect(isLoaded, isTrue);
  });

  test('offline, the settings count as not loaded', () async {
    when(
      () => profileRepo.getProfile('user-a'),
    ).thenThrow(const NetworkFailure('offline'));

    expect(
      await container.read(settingsProvider.notifier).whenLoaded(),
      isFalse,
    );
  });

  group('a new account', () {
    const italian = {
      'appLanguage': 'it',
      'playerLanguage': 'it',
      'subtitleLanguage': 'it',
      'animeAudioLanguage': 'it',
      'animeSubtitleLanguage': 'it',
    };

    /// An account with [preferences], on a device in [language].
    Future<UserSettings> load(
      Map<String, dynamic> preferences, {
      required String language,
      bool? hasTitles = false,
    }) async {
      container.updateOverrides([
        supabaseClientProvider.overrideWithValue(client),
        profileRepositoryProvider.overrideWithValue(profileRepo),
        userSecretsRepositoryProvider.overrideWithValue(secretsRepo),
        deviceLanguageProvider.overrideWithValue(language),
      ]);
      when(
        () => profileRepo.getProfile('user-a'),
      ).thenAnswer((_) async => _profile('user-a', preferences));
      when(() => profileRepo.hasTitles('user-a')).thenAnswer(
        (_) async => hasTitles ?? (throw const NetworkFailure('offline')),
      );
      await container.read(settingsProvider.notifier).initSettings();
      await pumpEventQueue();
      return container.read(settingsProvider);
    }

    test('starts in the device language, with the intro', () async {
      final settings = await load({}, language: 'it');

      expect(settings.introPending, isTrue);
      expect(container.read(localeProvider).languageCode, 'it');
      verify(
        () => profileRepo.patchPreferences('user-a', {
          ...italian,
          'introPending': true,
        }),
      ).called(greaterThan(0));
    });

    test('on an English device only the intro is saved', () async {
      final settings = await load({}, language: 'en');

      expect(settings.introPending, isTrue);
      expect(settings.appLanguage, 'en');
      verify(
        () => profileRepo.patchPreferences('user-a', {'introPending': true}),
      ).called(greaterThan(0));
    });

    test('an intro left halfway comes back with its choices', () async {
      final settings = await load({
        ...italian,
        'playerLanguage': 'en',
        'introPending': true,
      }, language: 'en');

      expect(settings.introPending, isTrue);
      expect(settings.appLanguage, 'it');
      expect(settings.playerLanguage, 'en');
      verifyNever(() => profileRepo.patchPreferences(any(), any()));
    });

    test('offline, the intro waits for the next start', () async {
      when(
        () => secretsRepo.getSecrets(any()),
      ).thenThrow(const NetworkFailure('offline'));

      final settings = await load({'introPending': true}, language: 'it');

      expect(settings.introPending, isFalse);
    });

    // Accounts already in use keep what they have: no intro, no new language.
    for (final (name, preferences, hasTitles) in [
      ('saved settings', <String, dynamic>{'showSubtitles': false}, false),
      ('titles but no saved settings', <String, dynamic>{}, true),
      ('titles that can\'t be read', <String, dynamic>{}, null),
    ]) {
      test('is not one with $name', () async {
        final settings = await load(
          preferences,
          language: 'it',
          hasTitles: hasTitles,
        );

        expect(settings.introPending, isFalse);
        expect(settings.appLanguage, 'en');
        expect(settings.playerLanguage, 'en');
        verifyNever(() => profileRepo.patchPreferences(any(), any()));
      });
    }
  });

  test('does not save when loading the settings failed', () async {
    when(() => profileRepo.getProfile('user-a')).thenAnswer((_) async => null);

    final notifier = container.read(settingsProvider.notifier);

    await expectLater(
      notifier.updateSettings((s) => s.copyWith(showSubtitles: false)),
      throwsException,
    );
    verifyNever(() => profileRepo.patchPreferences(any(), any()));
  });

  test('a change made while loading waits for the stored settings', () async {
    final load = Completer<Profile?>();
    when(() => profileRepo.getProfile('user-a')).thenAnswer((_) => load.future);
    when(
      () => secretsRepo.getSecrets('user-a'),
    ).thenAnswer((_) async => {'realDebridKey': 'stored-key'});

    final notifier = container.read(settingsProvider.notifier);
    final update = notifier.updateSettings(
      (s) => s.copyWith(showSubtitles: false),
    );

    load.complete(_profile('user-a', {}));
    await update;

    expect(container.read(settingsProvider).realDebridKey, 'stored-key');
    verify(
      () => profileRepo.patchPreferences('user-a', {'showSubtitles': false}),
    ).called(1);
  });

  // DATA-02b: a save writes only what changed, so values another device
  // saved meanwhile (or this one never loaded right) stay as stored.
  test('a save sends only the changed keys', () async {
    when(
      () => profileRepo.getProfile('user-a'),
    ).thenAnswer((_) async => _profile('user-a', {'showSubtitles': true}));
    when(() => secretsRepo.getSecrets('user-a')).thenAnswer(
      (_) async => {
        'realDebridKey': 'stored-key',
        'installedAddons': [
          {'id': 'a', 'name': 'A', 'transportUrl': 'https://a', 'version': '1'},
        ],
      },
    );

    final notifier = container.read(settingsProvider.notifier);
    await notifier.initSettings();
    await notifier.updateSettings((s) => s.copyWith(showSubtitles: false));

    // Exactly this map: the stored key and the addon list are not sent.
    verify(
      () => profileRepo.patchPreferences('user-a', {'showSubtitles': false}),
    ).called(1);
    verifyNever(() => profileRepo.updateUsername(any(), any()));
    verifyNever(() => secretsRepo.patchSecrets(any()));
  });

  // SEC-04: keys go only to the owner-only secrets row.
  test('a new key is saved to the secrets row only', () async {
    when(
      () => profileRepo.getProfile('user-a'),
    ).thenAnswer((_) async => _profile('user-a', {}));
    when(() => secretsRepo.getSecrets('user-a')).thenAnswer(
      (_) async => {'realDebridKey': 'old-key', 'torBoxKey': 'tb-key'},
    );

    final notifier = container.read(settingsProvider.notifier);
    await notifier.initSettings();
    await notifier.updateSettings((s) => s.copyWith(realDebridKey: 'new-key'));

    verify(
      () => secretsRepo.patchSecrets({'realDebridKey': 'new-key'}),
    ).called(1);
    verifyNever(() => profileRepo.patchPreferences(any(), any()));
  });

  test(
    'when the keys fail to load, the rest loads but nothing saves',
    () async {
      when(
        () => profileRepo.getProfile('user-a'),
      ).thenAnswer((_) async => _profile('user-a', {'showSubtitles': false}));
      when(
        () => secretsRepo.getSecrets('user-a'),
      ).thenThrow(const NetworkFailure('offline'));

      final notifier = container.read(settingsProvider.notifier);
      await notifier.initSettings();
      expect(container.read(settingsProvider).showSubtitles, isFalse);

      await expectLater(
        notifier.updateSettings(
          (s) => s.toggleRemoteSource('src_movie', false),
        ),
        throwsA(isA<NetworkFailure>()),
      );
      verifyNever(() => profileRepo.patchPreferences(any(), any()));
      verifyNever(() => secretsRepo.patchSecrets(any()));
    },
  );

  test('switching account drops the previous user\'s settings', () async {
    when(
      () => profileRepo.getProfile('user-a'),
    ).thenAnswer((_) async => _profile('user-a', {}));
    when(
      () => secretsRepo.getSecrets('user-a'),
    ).thenAnswer((_) async => {'realDebridKey': 'key-of-a'});
    when(() => profileRepo.getProfile('user-b')).thenAnswer((_) async => null);

    final notifier = container.read(settingsProvider.notifier);
    await notifier.initSettings();
    expect(container.read(settingsProvider).realDebridKey, 'key-of-a');

    authEvents.add(AuthState(AuthChangeEvent.signedIn, _session('user-b')));
    await pumpEventQueue();

    expect(container.read(settingsProvider).realDebridKey, '');
    await expectLater(
      notifier.updateSettings((s) => s.copyWith(showSubtitles: false)),
      throwsException,
    );
    verifyNever(() => profileRepo.patchPreferences('user-b', any()));
  });

  test('a failed save puts the old value back and rethrows (REV-78)', () async {
    when(
      () => profileRepo.getProfile('user-a'),
    ).thenAnswer((_) async => _profile('user-a', {'showSubtitles': true}));
    when(
      () => profileRepo.patchPreferences(any(), any()),
    ).thenThrow(const NetworkFailure('offline'));

    final notifier = container.read(settingsProvider.notifier);
    await notifier.initSettings();

    await expectLater(
      notifier.updateSettings((s) => s.copyWith(showSubtitles: false)),
      throwsA(isA<NetworkFailure>()),
    );
    expect(container.read(settingsProvider).showSubtitles, true);
  });

  test(
    'a stored value of the wrong type still lets the user save (REV-82)',
    () async {
      when(
        () => profileRepo.getProfile('user-a'),
      ).thenAnswer((_) async => _profile('user-a', {'showSubtitles': 'true'}));

      final notifier = container.read(settingsProvider.notifier);
      await notifier.initSettings();
      await notifier.updateSettings(
        (s) => s.toggleRemoteSource('src_movie', false),
      );

      verify(
        () => profileRepo.patchPreferences('user-a', {
          'disabledRemoteSources': ['src_movie'],
        }),
      ).called(1);
    },
  );

  test(
    'migrates legacy movie and anime toggles into disabledRemoteSources',
    () async {
      when(() => profileRepo.getProfile('user-a')).thenAnswer(
        (_) async => _profile('user-a', {
          'enableMovieSite': false,
          'enableAnimeSite': true,
        }),
      );

      final notifier = container.read(settingsProvider.notifier);
      await notifier.initSettings();
      final loaded = container.read(settingsProvider);

      expect(loaded.isRemoteSourceEnabled('kzt5q9nii880'), isFalse);
      expect(loaded.isRemoteSourceEnabled('6bmwcfdwmcna'), isTrue);
    },
  );

  test('a new display name is saved as the username', () async {
    when(
      () => profileRepo.getProfile('user-a'),
    ).thenAnswer((_) async => _profile('user-a', {}));

    final notifier = container.read(settingsProvider.notifier);
    await notifier.initSettings();
    await notifier.updateSettings((s) => s.copyWith(displayName: 'Ste'));

    verify(() => profileRepo.updateUsername('user-a', 'Ste')).called(1);
    verifyNever(() => profileRepo.patchPreferences(any(), any()));
  });
}
