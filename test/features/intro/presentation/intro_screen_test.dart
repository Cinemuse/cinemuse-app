import 'dart:async';

import 'package:cinemuse_app/core/application/locale_service.dart';
import 'package:cinemuse_app/core/application/provider_retry.dart';
import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/core/services/system/app_full_screen.dart';
import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:cinemuse_app/features/auth/application/auth_service.dart';
import 'package:cinemuse_app/features/auth/presentation/auth_screen.dart';
import 'package:cinemuse_app/features/intro/presentation/intro_screen.dart';
import 'package:cinemuse_app/features/intro/presentation/notifications_offer_screen.dart';
import 'package:cinemuse_app/features/intro/presentation/widgets/intro_poster.dart';
import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/notifications/data/push_devices_repository.dart';
import 'package:cinemuse_app/features/notifications/data/push_messaging.dart';
import 'package:cinemuse_app/features/notifications/domain/push_topic.dart';
import 'package:cinemuse_app/features/profile/application/lists_providers.dart';
import 'package:cinemuse_app/features/profile/data/lists_repository.dart';
import 'package:cinemuse_app/features/profile/domain/user_list.dart';
import 'package:cinemuse_app/features/search/application/search_provider.dart';
import 'package:cinemuse_app/features/search/application/search_state.dart';
import 'package:cinemuse_app/features/settings/application/settings_service.dart';
import 'package:cinemuse_app/features/settings/domain/user_settings.dart';
import 'package:cinemuse_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/app_font.dart';
import '../../../helpers/fake_app_window.dart';
import '../../../helpers/focus_helpers.dart';
import '../../../helpers/override_helpers.dart';
import '../../../screen_sizes/made_up_account.dart';
import '../../../screen_sizes/made_up_tmdb.dart';
import '../../notifications/fake_push.dart';

class _MockListsRepository extends Mock implements ListsRepository {}

/// Settings kept in memory, starting from [_start].
class _Settings extends SettingsNotifier {
  final UserSettings _start;
  bool failsToSave = false;
  bool loads = true;

  _Settings(this._start);

  @override
  Future<bool> whenLoaded() async => loads;

  @override
  UserSettings build() => _start;

  @override
  Future<void> updateSettings(
    UserSettings Function(UserSettings current) change,
  ) async {
    if (failsToSave) throw const NetworkFailure('offline');
    final before = state;
    state = change(before);
    if (state.appLanguage != before.appLanguage) {
      ref.read(localeProvider.notifier).setLocale(state.appLanguage);
    }
  }
}

/// The account's Favorites, kept in memory.
class _Favorites {
  final repository = _MockListsRepository();
  final _changes = StreamController<List<UserList>>.broadcast();
  List<UserListItem> items = const [];

  _Favorites() {
    registerFallbackValue(MediaKind.movie);
    when(() => repository.syncUserLists(any())).thenAnswer((_) async {});
    when(() => repository.watchUserLists(any())).thenAnswer((_) async* {
      yield _lists;
      yield* _changes.stream;
    });
    when(
      () => repository.addItemToList(
        listId: 'favorites',
        tmdbId: any(named: 'tmdbId'),
        mediaType: any(named: 'mediaType'),
      ),
    ).thenAnswer((call) async {
      items = [
        ...items,
        UserListItem(
          listId: 'favorites',
          tmdbId: call.namedArguments[#tmdbId] as int,
          mediaType: call.namedArguments[#mediaType] as MediaKind,
          addedAt: DateTime.utc(2026),
        ),
      ];
      _changes.add(_lists);
    });
    when(
      () => repository.removeItemFromList(
        listId: 'favorites',
        tmdbId: any(named: 'tmdbId'),
        mediaType: any(named: 'mediaType'),
      ),
    ).thenAnswer((call) async {
      items = [
        for (final item in items)
          if (item.tmdbId != call.namedArguments[#tmdbId] ||
              item.mediaType != call.namedArguments[#mediaType])
            item,
      ];
      _changes.add(_lists);
    });
  }

  List<UserList> get _lists => [
    UserList(
      id: 'favorites',
      userId: 'user-a',
      name: 'Favorites',
      type: ListType.favorites,
      createdAt: DateTime.utc(2026),
      items: items,
    ),
  ];
}

void main() {
  late _Favorites favorites;
  late _Settings settings;
  late FakePushMessaging messaging;
  late FakePushDevices devices;

  setUpAll(loadAppFont);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// The whole app, signed in, on a phone or a TV. [isSameDevice]: opened
  /// again on the device of the last start.
  Future<void> start(
    WidgetTester tester, {
    UserSettings account = const UserSettings(introPending: true),
    bool isTv = false,
    bool isSameDevice = false,
    bool loads = true,
  }) async {
    if (!isSameDevice) {
      SharedPreferences.setMockInitialValues({});
      messaging = FakePushMessaging();
      devices = FakePushDevices();
    }
    tester.view.physicalSize = isTv
        ? const Size(1920, 1080)
        : const Size(400, 850);
    tester.view.devicePixelRatio = isTv ? 2 : 1;
    PlatformInfo.setTvForTesting(isTv);
    addTearDown(() {
      PlatformInfo.setTvForTesting(null);
      tester.view.reset();
    });
    favorites = _Favorites();
    settings = _Settings(account)..loads = loads;
    await tester.pumpWidget(
      ProviderScope(
        retry: noProviderRetry,
        overrides: withOwnOverrides(madeUpAccountOverrides(), [
          settingsProvider.overrideWith(() => settings),
          listsRepositoryProvider.overrideWithValue(favorites.repository),
          pushMessagingProvider.overrideWithValue(messaging),
          pushDevicesRepositoryProvider.overrideWithValue(devices),
          appWindowProvider.overrideWithValue(FakeAppWindow()),
          appFullScreenProvider.overrideWith(
            () => AppFullScreenNotifier(startsOn: false),
          ),
        ]),
        child: const CinemuseApp(),
      ),
    );
    await settle(tester);
    // Stops the app's timers before the test ends.
    addTearDown(() => tester.pumpWidget(const SizedBox()));
  }

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

  Future<void> press(WidgetTester tester, String button) async {
    await tester.tap(find.text(button));
    await settle(tester);
  }

  Future<void> key(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await settle(tester);
  }

  final heart = find.descendant(
    of: find.byType(IntroPoster),
    matching: find.byIcon(Icons.favorite),
  );

  testWidgets('an account already in use never sees it', (tester) async {
    await start(tester, account: const UserSettings());

    expect(find.byType(IntroScreen), findsNothing);
    expect(settings.state.introPending, isFalse);
  });

  testWidgets('a new account goes through it once', (tester) async {
    await start(tester);
    expect(find.text('Welcome to Cinemuse'), findsOneWidget);

    await press(tester, 'Continue');
    expect(find.text('How do you like to watch?'), findsOneWidget);
    await press(tester, 'Continue');
    expect(find.text('Pick a few you love'), findsOneWidget);
    await press(tester, 'Continue');
    expect(find.text('Never miss a new episode'), findsOneWidget);
    await press(tester, 'Continue');
    expect(find.text('The basics'), findsOneWidget);
    expect(find.textContaining('Press and hold on a poster'), findsOneWidget);
    // The remote's line is for the TV only.
    expect(find.textContaining('On the remote'), findsNothing);
    await press(tester, 'Start');

    expect(find.byType(IntroScreen), findsNothing);
    expect(settings.state.introPending, isFalse);
    // The notifications page went by: nothing asked, nothing on.
    expect(messaging.asked, 0);
    expect(devices.rows, isEmpty);
  });

  testWidgets('it can be skipped from the first page', (tester) async {
    await start(tester);

    await press(tester, 'Skip intro');

    expect(find.byType(IntroScreen), findsNothing);
    expect(settings.state.introPending, isFalse);
  });

  testWidgets('when the end can\'t be saved it says so', (tester) async {
    await start(tester);
    settings.failsToSave = true;

    await press(tester, 'Skip intro');

    expect(find.byType(IntroScreen), findsNothing);
    expect(find.textContaining('Error saving'), findsOneWidget);
  });

  testWidgets('the audio and subtitles follow the language', (tester) async {
    await start(tester);

    await press(tester, 'Italiano');
    expect(find.text('Ti diamo il benvenuto su Cinemuse'), findsOneWidget);
    expect(settings.state.playerLanguage, 'it');
    expect(settings.state.subtitleLanguage, 'it');

    await press(tester, 'Continua');
    // The first English is the audio's, the second the subtitles'.
    await tester.tap(find.text('Inglese').first);
    await settle(tester);
    expect(settings.state.playerLanguage, 'en');
    expect(settings.state.appLanguage, 'it');

    await press(tester, 'No');
    expect(settings.state.showSubtitles, isFalse);
    await tester.tap(find.text('Inglese').last);
    await settle(tester);
    expect(settings.state.showSubtitles, isTrue);
    expect(settings.state.subtitleLanguage, 'en');
  });

  testWidgets('a poster goes in and out of the Favorites', (tester) async {
    await start(tester);
    await press(tester, 'Continue');
    await press(tester, 'Continue');
    // 12 films and 12 series, one of each in turn.
    final posters = find.byType(IntroPoster);
    expect(heart, findsNothing);

    await tester.tap(posters.at(1));
    await settle(tester);
    expect(favorites.items.single.tmdbId, seriesId);
    expect(favorites.items.single.mediaType, MediaKind.tv);
    expect(heart, findsOneWidget);

    await tester.tap(posters.at(1));
    await settle(tester);
    expect(favorites.items, isEmpty);
    expect(heart, findsNothing);
  });

  testWidgets('a title found with the search stays on the page', (
    tester,
  ) async {
    await start(tester);
    await press(tester, 'Continue');
    await press(tester, 'Continue');

    await tester.enterText(find.byType(TextField), 'amélie');
    await settle(tester);
    // The person in the results is left out.
    expect(find.byType(IntroPoster), findsWidgets);
    expect(find.text(personName), findsNothing);
    await tester.tap(find.byType(IntroPoster).first);
    await settle(tester);
    expect(favorites.items.single.tmdbId, filmId);

    await tester.tap(find.byTooltip('Clear search'));
    await settle(tester);
    expect(heart, findsOneWidget);

    // The app's own search must not open on the intro's.
    await tester.enterText(find.byType(TextField), 'amélie');
    await settle(tester);
    await press(tester, 'Continue');
    expect(
      containerOf(tester).read(searchProvider).status,
      SearchStatus.initial,
    );
  });

  testWidgets('Escape goes back a page and never closes it', (tester) async {
    await start(tester);
    await press(tester, 'Continue');

    await key(tester, LogicalKeyboardKey.escape);
    expect(find.text('Welcome to Cinemuse'), findsOneWidget);
    await key(tester, LogicalKeyboardKey.escape);
    expect(find.text('Welcome to Cinemuse'), findsOneWidget);
  });

  testWidgets('Back closes the search, then goes back a page', (tester) async {
    await start(tester);
    await press(tester, 'Continue');
    await press(tester, 'Continue');
    await tester.enterText(find.byType(TextField), 'amélie');
    await settle(tester);
    expect(find.byTooltip('Clear search'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('Pick a few you love'), findsOneWidget);
    expect(find.byTooltip('Clear search'), findsNothing);
    expect(find.byType(IntroPoster), findsWidgets);

    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('How do you like to watch?'), findsOneWidget);
  });

  testWidgets('signing out closes it over the sign-in page', (tester) async {
    await start(tester);

    containerOf(tester).read(authProvider.notifier).state = const AsyncData(
      null,
    );
    await settle(tester);

    expect(find.byType(IntroScreen), findsNothing);
    expect(find.byType(AuthScreen), findsOneWidget);
  });

  testWidgets('the whole intro works with the remote', (tester) async {
    await start(tester, isTv: true);
    const down = LogicalKeyboardKey.arrowDown;
    const up = LogicalKeyboardKey.arrowUp;
    const right = LogicalKeyboardKey.arrowRight;
    const ok = LogicalKeyboardKey.select;

    // Page 1: on the chosen language.
    expect(isFocused(find.text('English')), isTrue);
    await key(tester, right);
    expect(isFocused(find.text('Italiano')), isTrue);
    await key(tester, down);
    expect(isFocused(find.text('Continue')), isTrue);
    await key(tester, ok);

    // Page 2: on the chosen audio; the subtitles, then the buttons.
    expect(isFocused(find.text('English')), isTrue);
    await key(tester, down);
    await key(tester, down);
    expect(
      isFocused(find.text('Continue')) || isFocused(find.text('Back')),
      isTrue,
    );
    if (isFocused(find.text('Back'))) await key(tester, right);
    await key(tester, ok);

    // Page 3: on the first poster, not on the search.
    final posters = find.byType(IntroPoster);
    bool isOnPoster() =>
        isFocused(find.byIcon(Icons.favorite)) ||
        FocusManager.instance.primaryFocus!.context!
                .findAncestorWidgetOfExactType<IntroPoster>() !=
            null;
    expect(posters, findsWidgets);
    expect(isOnPoster(), isTrue);
    await key(tester, ok);
    expect(favorites.items.single.tmdbId, filmId);
    // Up is the search box; the keyboard stays closed until OK.
    await key(tester, up);
    expect(isOnPoster(), isFalse);
    expect(tester.testTextInput.isVisible, isFalse);
    await key(tester, ok);
    expect(tester.testTextInput.isVisible, isTrue);
    // Down goes through the three rows of eight, then to the buttons.
    for (var row = 0; row < 3; row++) {
      await key(tester, down);
      expect(isOnPoster(), isTrue, reason: 'row $row');
    }
    await key(tester, down);
    expect(isOnPoster(), isFalse);
    await tester.tap(find.text('Continue'));
    await settle(tester);

    // Page 4: on Start.
    expect(find.textContaining('Hold OK on a poster'), findsOneWidget);
    expect(find.textContaining('On the remote'), findsOneWidget);
    expect(isFocused(find.text('Start')), isTrue);
    await key(tester, ok);
    expect(find.byType(IntroScreen), findsNothing);
  });

  group('the notifications page in the intro', () {
    Future<void> openPage(WidgetTester tester) async {
      await start(tester);
      for (var i = 0; i < 3; i++) {
        await press(tester, 'Continue');
      }
      expect(find.text('Never miss a new episode'), findsOneWidget);
    }

    testWidgets('one question turns on both', (tester) async {
      await openPage(tester);

      await press(tester, 'Turn on notifications');

      expect(messaging.asked, 1);
      expect(devices.rows.values.single.topics, PushTopic.values.toSet());
      expect(find.text('Notifications are on'), findsOneWidget);
      expect(find.text('Turn on notifications'), findsNothing);
      // The keys still reach the buttons.
      await tabTo(tester, find.text('Continue'));
    });

    testWidgets('Continue works while they turn on', (tester) async {
      await openPage(tester);
      messaging.tokenGate = Completer();

      await press(tester, 'Turn on notifications');
      expect(find.textContaining('half a minute'), findsOneWidget);
      // Taps while it works do nothing.
      await press(tester, 'Turn on notifications');
      expect(messaging.asked, 1);

      await press(tester, 'Continue');
      expect(find.text('The basics'), findsOneWidget);
      messaging.tokenGate!.complete();
      await settle(tester);
      expect(devices.rows.values.single.topics, PushTopic.values.toSet());
      await press(tester, 'Back');
      expect(find.text('Notifications are on'), findsOneWidget);
    });

    testWidgets('No leaves both off and says they are blocked', (tester) async {
      await openPage(tester);
      messaging.isAllowed = false;

      await press(tester, 'Turn on notifications');

      expect(find.textContaining('Notifications are blocked'), findsWidgets);
      expect(devices.rows, isEmpty);
      expect(find.text('Notifications are on'), findsNothing);
      expect(find.text('Turn on notifications'), findsOneWidget);
    });

    testWidgets('an error is shown, and another tap works', (tester) async {
      await openPage(tester);
      devices.isOffline = true;
      await press(tester, 'Turn on notifications');
      expect(find.textContaining('Error saving'), findsWidgets);

      devices.isOffline = false;
      await press(tester, 'Turn on notifications');
      expect(find.text('Notifications are on'), findsOneWidget);
    });

    testWidgets('an error after Continue is still shown', (tester) async {
      await openPage(tester);
      messaging.tokenGate = Completer();
      await press(tester, 'Turn on notifications');
      await press(tester, 'Continue');

      messaging.isOffline = true;
      messaging.tokenGate!.complete();
      await settle(tester);

      expect(find.textContaining('Error saving'), findsWidgets);
    });
  });

  group('the notifications page alone over Home', () {
    const inUse = UserSettings();
    final page = find.byType(NotificationsOfferScreen);

    testWidgets('shows once on a device', (tester) async {
      await start(tester, account: inUse);
      expect(page, findsOneWidget);
      expect(find.text('Never miss a new episode'), findsOneWidget);

      await press(tester, 'Not now');
      expect(page, findsNothing);
      expect(messaging.asked, 0);

      await tester.pumpWidget(const SizedBox());
      await start(tester, account: inUse, isSameDevice: true);
      expect(page, findsNothing);
    });

    testWidgets('turns both on, then Continue closes it', (tester) async {
      await start(tester, account: inUse);
      messaging.tokenGate = Completer();

      await press(tester, 'Turn on notifications');
      expect(find.text('Not now'), findsNothing);
      expect(find.text('Continue'), findsOneWidget);
      messaging.tokenGate!.complete();
      await settle(tester);
      expect(find.text('Notifications are on'), findsOneWidget);
      expect(devices.rows.values.single.topics, PushTopic.values.toSet());

      await press(tester, 'Continue');
      expect(page, findsNothing);
    });

    testWidgets('Back and Escape close it', (tester) async {
      await start(tester, account: inUse);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(page, findsNothing);

      await tester.pumpWidget(const SizedBox());
      await start(tester, account: inUse);
      await key(tester, LogicalKeyboardKey.escape);
      expect(page, findsNothing);
    });

    testWidgets('not after passing it in the intro', (tester) async {
      await start(tester);
      for (var i = 0; i < 4; i++) {
        await press(tester, 'Continue');
      }
      await press(tester, 'Start');
      expect(page, findsNothing);

      await tester.pumpWidget(const SizedBox());
      await start(tester, account: inUse, isSameDevice: true);
      expect(page, findsNothing);
    });

    testWidgets('at the next start when the intro was skipped before it', (
      tester,
    ) async {
      await start(tester);
      await press(tester, 'Skip intro');
      expect(page, findsNothing);

      await tester.pumpWidget(const SizedBox());
      await start(tester, account: inUse, isSameDevice: true);
      expect(page, findsOneWidget);
    });

    testWidgets('waits for a start when the settings load', (tester) async {
      await start(tester, account: inUse, loads: false);
      expect(page, findsNothing);

      await tester.pumpWidget(const SizedBox());
      await start(tester, account: inUse, isSameDevice: true);
      expect(page, findsOneWidget);
    });

    testWidgets('never on a TV', (tester) async {
      await start(tester, account: inUse, isTv: true);
      expect(page, findsNothing);
    });

    testWidgets('signing out closes it', (tester) async {
      await start(tester, account: inUse);

      containerOf(tester).read(authProvider.notifier).state = const AsyncData(
        null,
      );
      await settle(tester);

      expect(page, findsNothing);
      expect(find.byType(AuthScreen), findsOneWidget);
    });
  });
}
